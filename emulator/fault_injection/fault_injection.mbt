///|
/// Store-integration helpers for evaluating fault rules against Firestore requests.

///|
fn peek_seeded_document_id(state : BranchDocuments) -> String {
  let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789".to_array()
  let chars : Array[Char] = []
  let mut rng_state = state.rng_state
  for _ in 0..<20 {
    rng_state = (rng_state * 1103515245L + 12345L) % 2147483648L
    let index = (rng_state / 32768L % alphabet.length().to_int64()).to_int()
    chars.push(alphabet[index])
  }
  String::from_array(chars)
}

///|
/// Decode just enough of a request to evaluate fault-rule selectors. Malformed
/// requests raise the same protobuf decoding errors that normal dispatch would
/// raise; stores without rules skip this work entirely.
pub fn decode_fault_request_context(
  store : DocumentStore,
  branch : String,
  path : String,
  payload : Bytes,
) -> FaultRequestContext raise {
  if path == get_document_path {
    let request = decode_get_document_request(payload)
    fault_context(path, [], [request.name])
  } else if path == create_document_path {
    let request = decode_create_document_request(payload)
    let document_id = if request.document_id == "" {
      peek_seeded_document_id(store.branch(branch))
    } else {
      request.document_id
    }
    fault_context(path, [request.collection_id], [
      request.parent + "/" + request.collection_id + "/" + document_id,
    ])
  } else if path == update_document_path {
    let request = decode_update_document_request(payload)
    match request.document {
      Some(document) => fault_context(path, [], [document.name])
      None => fault_context(path, [], [])
    }
  } else if path == delete_document_path {
    let request = decode_delete_document_request(payload)
    fault_context(path, [], [request.name])
  } else if path == batch_get_documents_path {
    let request = decode_batch_get_documents_request(payload)
    fault_context(path, [], request.documents)
  } else if path == commit_path {
    let request = decode_commit_request(payload)
    let names : Array[String] = []
    for write in request.writes {
      push_unique(names, write_fault_document_name(write))
    }
    fault_context(path, [], names)
  } else if path == list_documents_path {
    let request = decode_list_documents_request(payload)
    fault_context(path, [request.collection_id], [])
  } else if path == run_query_path {
    let request = decode_run_query_request(payload)
    let collections : Array[String] = []
    match request.query_type {
      @firestore.RunQueryRequest_QueryType::StructuredQuery(query) =>
        for selector in query.from {
          push_unique(collections, selector.collection_id)
        }
      @firestore.RunQueryRequest_QueryType::NotSet => ()
    }
    fault_context(path, collections, [])
  } else {
    fault_context(path, [], [])
  }
}

///|
fn next_fault_random(state : BranchDocuments) -> Int32 {
  state.fault_rng_state = (state.fault_rng_state * 1103515245L + 12345L) %
    2147483648L
  (state.fault_rng_state / 32768L % 65536L).to_int()
}

///|
fn fault_condition_matches(
  rule : FaultRule,
  state : BranchDocuments,
  rule_index : Int32,
) -> Bool {
  let hits = state.fault_hits[rule_index] + 1L
  state.fault_hits[rule_index] = hits
  if rule.first > 0 && hits > rule.first.to_int64() {
    return false
  }
  if rule.every > 0 && hits % rule.every.to_int64() != 0L {
    return false
  }
  if rule.probability < 1.0 {
    let sample = next_fault_random(state)
    if sample.to_double() >= rule.probability * 65536.0 {
      return false
    }
  }
  true
}

///|
/// Return the first triggered rule in scenario-file order followed by
/// branch-scoped CreateBranch order. Every evaluated matching rule consumes one
/// hit even when its condition rejects this invocation, making first/every/
/// probability behavior deterministic under replay.
pub fn triggered_fault_rule(
  self : DocumentStore,
  branch : String,
  context : FaultRequestContext,
) -> (Int32, FaultRule)? {
  let state = self.branch(branch)
  for index, rule in self.fault_rules {
    if fault_target_matches(rule, branch, context) &&
      fault_condition_matches(rule, state, index) {
      return Some((index, rule))
    }
  }
  let scenario_rule_count = self.fault_rules.length()
  for branch_index, rule in state.fault_rules {
    let index = scenario_rule_count + branch_index
    if fault_target_matches(rule, branch, context) &&
      fault_condition_matches(rule, state, index) {
      return Some((index, rule))
    }
  }
  None
}
