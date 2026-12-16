pub(all) struct GetDocumentRequest {
  mut name : String
  mut mask : DocumentMask?
  mut request_options : RequestOptions?
  mut consistency_selector : GetDocumentRequest_ConsistencySelector
} derive(Eq, Debug)
pub(all) enum GetDocumentRequest_ConsistencySelector {
  Transaction(Bytes)
  ReadTime(@protobuf.Timestamp)
  NotSet
} derive(Eq, Debug)
pub impl Default for GetDocumentRequest_ConsistencySelector with fn default() -> GetDocumentRequest_ConsistencySelector {
  NotSet
}
pub impl @json.FromJson for GetDocumentRequest_ConsistencySelector with fn from_json(json: Json, path: @json.JsonPath) -> GetDocumentRequest_ConsistencySelector raise {
  try { GetDocumentRequest_ConsistencySelector::Transaction(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { GetDocumentRequest_ConsistencySelector::ReadTime(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
GetDocumentRequest_ConsistencySelector::NotSet
}
pub impl ToJson for GetDocumentRequest_ConsistencySelector with fn to_json(self : GetDocumentRequest_ConsistencySelector) -> Json {
  match self {
    GetDocumentRequest_ConsistencySelector::Transaction(v) => ToJson::to_json(v)
    GetDocumentRequest_ConsistencySelector::ReadTime(v) => ToJson::to_json(v)
    GetDocumentRequest_ConsistencySelector::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend GetDocumentRequest_ConsistencySelector with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend GetDocumentRequest_ConsistencySelector with Eq::{not_equal}
pub extend GetDocumentRequest_ConsistencySelector with Debug::{to_repr}
pub extend GetDocumentRequest_ConsistencySelector with Default::{default}
pub extend GetDocumentRequest_ConsistencySelector with ToJson::{to_json}
pub extend GetDocumentRequest_ConsistencySelector with @json.FromJson::{from_json}
pub impl @lib.Sized for GetDocumentRequest with fn size_of(self) {
  let mut size = 0U
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.name))
  }
  if self.mask is Some(v) {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(10U, @lib.size_of(v))
  }
  match self.consistency_selector {
    Transaction(v) => { size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v)) }
    ReadTime(v) => { size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for GetDocumentRequest with fn default() -> GetDocumentRequest {
  GetDocumentRequest::{
    name : Default::default(),
    mask : None,
    request_options : None,
    consistency_selector : GetDocumentRequest_ConsistencySelector::NotSet,
  }
}
#alias(new, deprecated)
pub fn GetDocumentRequest::GetDocumentRequest(name : String, mask? : DocumentMask, request_options? : RequestOptions, consistency_selector?: GetDocumentRequest_ConsistencySelector = GetDocumentRequest_ConsistencySelector::NotSet) -> GetDocumentRequest {
  GetDocumentRequest::{
    name,
    mask,
    request_options,
    consistency_selector,
  }
}
pub impl @lib.Read for GetDocumentRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> GetDocumentRequest raise {
  let msg : GetDocumentRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mask = (reader |> @lib.read_message() : DocumentMask) |> Some
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      (3, _) => msg.consistency_selector = reader |> @lib.read_bytes() |> GetDocumentRequest_ConsistencySelector::Transaction
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.read_message() : @protobuf.Timestamp) |> GetDocumentRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for GetDocumentRequest with fn write(self: GetDocumentRequest, writer : &@lib.Writer) -> Unit raise {
  if self.name != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.name)
  }
  if self.mask is Some(v) {
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(82UL);
    writer |> @lib.write_message(v)
  }
  match self.consistency_selector {
    GetDocumentRequest_ConsistencySelector::Transaction(v) => {
      writer |> @lib.write_varint(26UL)
      writer |> @lib.write_bytes(v)
     }
    GetDocumentRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.write_varint(42UL)
      writer |> @lib.write_message(v)
     }
    GetDocumentRequest_ConsistencySelector::NotSet => ()
  }
}
pub impl ToJson for GetDocumentRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.name != Default::default() {
  json["name"] = ToJson::to_json(self.name)
  }
  match self.mask {
      Some(v) => json["mask"] = ToJson::to_json(v)
      _ => ()
    }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  match self.consistency_selector {
    NotSet => ()
    Transaction(v) => json["transaction"] = ToJson::to_json(v)
    ReadTime(v) => json["readTime"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for GetDocumentRequest with fn from_json(json: Json, path: @json.JsonPath) -> GetDocumentRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for GetDocumentRequest"))
  }
  let message : GetDocumentRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("name", value) => message.name = @json.from_json(value, path~)
      ("mask", value) => message.mask = Some(@json.from_json(value, path~))
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      ("transaction", value) => message.consistency_selector = @json.from_json(value, path~)
      ("readTime", value) => message.consistency_selector = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for GetDocumentRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> GetDocumentRequest raise {
  let msg : GetDocumentRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mask = (reader |> @lib.async_read_message() : DocumentMask) |> Some
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      (3, _) => msg.consistency_selector = reader |> @lib.async_read_bytes() |> GetDocumentRequest_ConsistencySelector::Transaction
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> GetDocumentRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for GetDocumentRequest with fn write(self: GetDocumentRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.name != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.name)
  }
  if self.mask is Some(v) {
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(82UL);
    writer |> @lib.async_write_message(v)
  }
  match self.consistency_selector {
    GetDocumentRequest_ConsistencySelector::Transaction(v) => {
      writer |> @lib.async_write_varint(26UL)
      writer |> @lib.async_write_bytes(v)
     }
    GetDocumentRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.async_write_varint(42UL)
      writer |> @lib.async_write_message(v)
     }
    GetDocumentRequest_ConsistencySelector::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend GetDocumentRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend GetDocumentRequest with Eq::{not_equal}
pub extend GetDocumentRequest with Debug::{to_repr}
pub extend GetDocumentRequest with Default::{default}
pub extend GetDocumentRequest with @lib.Sized::{size_of}
pub extend GetDocumentRequest with @lib.Read::{read, read_with_limit}
pub extend GetDocumentRequest with @lib.Write::{write}
pub extend GetDocumentRequest with ToJson::{to_json}
pub extend GetDocumentRequest with @json.FromJson::{from_json}
pub(all) struct ListDocumentsRequest {
  mut parent : String
  mut collection_id : String
  mut page_size : Int
  mut page_token : String
  mut order_by : String
  mut mask : DocumentMask?
  mut show_missing : Bool
  mut request_options : RequestOptions?
  mut consistency_selector : ListDocumentsRequest_ConsistencySelector
} derive(Eq, Debug)
pub(all) enum ListDocumentsRequest_ConsistencySelector {
  Transaction(Bytes)
  ReadTime(@protobuf.Timestamp)
  NotSet
} derive(Eq, Debug)
pub impl Default for ListDocumentsRequest_ConsistencySelector with fn default() -> ListDocumentsRequest_ConsistencySelector {
  NotSet
}
pub impl @json.FromJson for ListDocumentsRequest_ConsistencySelector with fn from_json(json: Json, path: @json.JsonPath) -> ListDocumentsRequest_ConsistencySelector raise {
  try { ListDocumentsRequest_ConsistencySelector::Transaction(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { ListDocumentsRequest_ConsistencySelector::ReadTime(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
ListDocumentsRequest_ConsistencySelector::NotSet
}
pub impl ToJson for ListDocumentsRequest_ConsistencySelector with fn to_json(self : ListDocumentsRequest_ConsistencySelector) -> Json {
  match self {
    ListDocumentsRequest_ConsistencySelector::Transaction(v) => ToJson::to_json(v)
    ListDocumentsRequest_ConsistencySelector::ReadTime(v) => ToJson::to_json(v)
    ListDocumentsRequest_ConsistencySelector::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend ListDocumentsRequest_ConsistencySelector with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ListDocumentsRequest_ConsistencySelector with Eq::{not_equal}
pub extend ListDocumentsRequest_ConsistencySelector with Debug::{to_repr}
pub extend ListDocumentsRequest_ConsistencySelector with Default::{default}
pub extend ListDocumentsRequest_ConsistencySelector with ToJson::{to_json}
pub extend ListDocumentsRequest_ConsistencySelector with @json.FromJson::{from_json}
pub impl @lib.Sized for ListDocumentsRequest with fn size_of(self) {
  let mut size = 0U
  if self.parent != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.parent))
  }
  if self.collection_id != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.collection_id))
  }
  if self.page_size != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.page_size))
  }
  if self.page_token != Default::default() {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(self.page_token))
  }
  if self.order_by != Default::default() {
    size += @lib.size_of_length_delimited_field(6U, @lib.size_of(self.order_by))
  }
  if self.mask is Some(v) {
    size += @lib.size_of_length_delimited_field(7U, @lib.size_of(v))
  }
  if self.show_missing != Default::default() {
    size += @lib.size_of_field(12U, @lib.size_of(self.show_missing))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(13U, @lib.size_of(v))
  }
  match self.consistency_selector {
    Transaction(v) => { size += @lib.size_of_length_delimited_field(8U, @lib.size_of(v)) }
    ReadTime(v) => { size += @lib.size_of_length_delimited_field(10U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for ListDocumentsRequest with fn default() -> ListDocumentsRequest {
  ListDocumentsRequest::{
    parent : Default::default(),
    collection_id : Default::default(),
    page_size : Default::default(),
    page_token : Default::default(),
    order_by : Default::default(),
    mask : None,
    show_missing : Default::default(),
    request_options : None,
    consistency_selector : ListDocumentsRequest_ConsistencySelector::NotSet,
  }
}
#alias(new, deprecated)
pub fn ListDocumentsRequest::ListDocumentsRequest(parent : String, collection_id : String, page_size : Int, page_token : String, order_by : String, mask? : DocumentMask, show_missing : Bool, request_options? : RequestOptions, consistency_selector?: ListDocumentsRequest_ConsistencySelector = ListDocumentsRequest_ConsistencySelector::NotSet) -> ListDocumentsRequest {
  ListDocumentsRequest::{
    parent,
    collection_id,
    page_size,
    page_token,
    order_by,
    mask,
    show_missing,
    request_options,
    consistency_selector,
  }
}
pub impl @lib.Read for ListDocumentsRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ListDocumentsRequest raise {
  let msg : ListDocumentsRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.read_string()
      (2, _) => msg.collection_id = reader |> @lib.read_string()
      (3, _) => msg.page_size = reader |> @lib.read_int32()
      (4, _) => msg.page_token = reader |> @lib.read_string()
      (6, _) => msg.order_by = reader |> @lib.read_string()
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mask = (reader |> @lib.read_message() : DocumentMask) |> Some
      (12, _) => msg.show_missing = reader |> @lib.read_bool()
      (13, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      (8, _) => msg.consistency_selector = reader |> @lib.read_bytes() |> ListDocumentsRequest_ConsistencySelector::Transaction
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.read_message() : @protobuf.Timestamp) |> ListDocumentsRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ListDocumentsRequest with fn write(self: ListDocumentsRequest, writer : &@lib.Writer) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.parent)
  }
  if self.collection_id != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.collection_id)
  }
  if self.page_size != Default::default() {
  writer |> @lib.write_varint(24UL);
  writer |> @lib.write_int32(self.page_size)
  }
  if self.page_token != Default::default() {
  writer |> @lib.write_varint(34UL);
  writer |> @lib.write_string(self.page_token)
  }
  if self.order_by != Default::default() {
  writer |> @lib.write_varint(50UL);
  writer |> @lib.write_string(self.order_by)
  }
  if self.mask is Some(v) {
    writer |> @lib.write_varint(58UL);
    writer |> @lib.write_message(v)
  }
  if self.show_missing != Default::default() {
  writer |> @lib.write_varint(96UL);
  writer |> @lib.write_bool(self.show_missing)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(106UL);
    writer |> @lib.write_message(v)
  }
  match self.consistency_selector {
    ListDocumentsRequest_ConsistencySelector::Transaction(v) => {
      writer |> @lib.write_varint(66UL)
      writer |> @lib.write_bytes(v)
     }
    ListDocumentsRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.write_varint(82UL)
      writer |> @lib.write_message(v)
     }
    ListDocumentsRequest_ConsistencySelector::NotSet => ()
  }
}
pub impl ToJson for ListDocumentsRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.parent != Default::default() {
  json["parent"] = ToJson::to_json(self.parent)
  }
  if self.collection_id != Default::default() {
  json["collectionId"] = ToJson::to_json(self.collection_id)
  }
  if self.page_size != Default::default() {
  json["pageSize"] = ToJson::to_json(self.page_size)
  }
  if self.page_token != Default::default() {
  json["pageToken"] = ToJson::to_json(self.page_token)
  }
  if self.order_by != Default::default() {
  json["orderBy"] = ToJson::to_json(self.order_by)
  }
  match self.mask {
      Some(v) => json["mask"] = ToJson::to_json(v)
      _ => ()
    }
  if self.show_missing != Default::default() {
  json["showMissing"] = ToJson::to_json(self.show_missing)
  }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  match self.consistency_selector {
    NotSet => ()
    Transaction(v) => json["transaction"] = ToJson::to_json(v)
    ReadTime(v) => json["readTime"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for ListDocumentsRequest with fn from_json(json: Json, path: @json.JsonPath) -> ListDocumentsRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ListDocumentsRequest"))
  }
  let message : ListDocumentsRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("parent", value) => message.parent = @json.from_json(value, path~)
      ("collectionId", value) => message.collection_id = @json.from_json(value, path~)
      ("pageSize", value) => message.page_size = @json.from_json(value, path~)
      ("pageToken", value) => message.page_token = @json.from_json(value, path~)
      ("orderBy", value) => message.order_by = @json.from_json(value, path~)
      ("mask", value) => message.mask = Some(@json.from_json(value, path~))
      ("showMissing", value) => message.show_missing = @json.from_json(value, path~)
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      ("transaction", value) => message.consistency_selector = @json.from_json(value, path~)
      ("readTime", value) => message.consistency_selector = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ListDocumentsRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ListDocumentsRequest raise {
  let msg : ListDocumentsRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.async_read_string()
      (2, _) => msg.collection_id = reader |> @lib.async_read_string()
      (3, _) => msg.page_size = reader |> @lib.async_read_int32()
      (4, _) => msg.page_token = reader |> @lib.async_read_string()
      (6, _) => msg.order_by = reader |> @lib.async_read_string()
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mask = (reader |> @lib.async_read_message() : DocumentMask) |> Some
      (12, _) => msg.show_missing = reader |> @lib.async_read_bool()
      (13, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      (8, _) => msg.consistency_selector = reader |> @lib.async_read_bytes() |> ListDocumentsRequest_ConsistencySelector::Transaction
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> ListDocumentsRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ListDocumentsRequest with fn write(self: ListDocumentsRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.parent)
  }
  if self.collection_id != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.collection_id)
  }
  if self.page_size != Default::default() {
  writer |> @lib.async_write_varint(24UL);
  writer |> @lib.async_write_int32(self.page_size)
  }
  if self.page_token != Default::default() {
  writer |> @lib.async_write_varint(34UL);
  writer |> @lib.async_write_string(self.page_token)
  }
  if self.order_by != Default::default() {
  writer |> @lib.async_write_varint(50UL);
  writer |> @lib.async_write_string(self.order_by)
  }
  if self.mask is Some(v) {
    writer |> @lib.async_write_varint(58UL);
    writer |> @lib.async_write_message(v)
  }
  if self.show_missing != Default::default() {
  writer |> @lib.async_write_varint(96UL);
  writer |> @lib.async_write_bool(self.show_missing)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(106UL);
    writer |> @lib.async_write_message(v)
  }
  match self.consistency_selector {
    ListDocumentsRequest_ConsistencySelector::Transaction(v) => {
      writer |> @lib.async_write_varint(66UL)
      writer |> @lib.async_write_bytes(v)
     }
    ListDocumentsRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.async_write_varint(82UL)
      writer |> @lib.async_write_message(v)
     }
    ListDocumentsRequest_ConsistencySelector::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend ListDocumentsRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ListDocumentsRequest with Eq::{not_equal}
pub extend ListDocumentsRequest with Debug::{to_repr}
pub extend ListDocumentsRequest with Default::{default}
pub extend ListDocumentsRequest with @lib.Sized::{size_of}
pub extend ListDocumentsRequest with @lib.Read::{read, read_with_limit}
pub extend ListDocumentsRequest with @lib.Write::{write}
pub extend ListDocumentsRequest with ToJson::{to_json}
pub extend ListDocumentsRequest with @json.FromJson::{from_json}
pub(all) struct ListDocumentsResponse {
  mut documents : Array[Document]
  mut next_page_token : String
} derive(Eq, Debug)
pub impl @lib.Sized for ListDocumentsResponse with fn size_of(self) {
  let mut size = 0U
  for s in self.documents {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  if self.next_page_token != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.next_page_token))
  }
  size
}
pub impl Default for ListDocumentsResponse with fn default() -> ListDocumentsResponse {
  ListDocumentsResponse::{
    documents : [],
    next_page_token : Default::default(),
  }
}
#alias(new, deprecated)
pub fn ListDocumentsResponse::ListDocumentsResponse(documents : Array[Document], next_page_token : String) -> ListDocumentsResponse {
  ListDocumentsResponse::{
    documents,
    next_page_token,
  }
}
pub impl @lib.Read for ListDocumentsResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ListDocumentsResponse raise {
  let msg : ListDocumentsResponse = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.documents.push((reader |> @lib.read_message() : Document))
      (2, _) => msg.next_page_token = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ListDocumentsResponse with fn write(self: ListDocumentsResponse, writer : &@lib.Writer) -> Unit raise {
  for item in self.documents {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
  if self.next_page_token != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.next_page_token)
  }
}
pub impl ToJson for ListDocumentsResponse with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.documents != Default::default() {
  json["documents"] = ToJson::to_json(self.documents)
  }
  if self.next_page_token != Default::default() {
  json["nextPageToken"] = ToJson::to_json(self.next_page_token)
  }
  Json::object(json)
}
pub impl @json.FromJson for ListDocumentsResponse with fn from_json(json: Json, path: @json.JsonPath) -> ListDocumentsResponse raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ListDocumentsResponse"))
  }
  let message : ListDocumentsResponse = Default::default()
  for key, value in obj {
    match (key, value) {
      ("documents", Array(value)) => message.documents = value.map(v => 
@json.from_json(v, path~))
      ("nextPageToken", value) => message.next_page_token = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ListDocumentsResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ListDocumentsResponse raise {
  let msg : ListDocumentsResponse = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.documents.push((reader |> @lib.async_read_message() : Document))
      (2, _) => msg.next_page_token = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ListDocumentsResponse with fn write(self: ListDocumentsResponse, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.documents {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
  if self.next_page_token != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.next_page_token)
  }
}
#deprecated("Use `==` instead")
pub extend ListDocumentsResponse with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ListDocumentsResponse with Eq::{not_equal}
pub extend ListDocumentsResponse with Debug::{to_repr}
pub extend ListDocumentsResponse with Default::{default}
pub extend ListDocumentsResponse with @lib.Sized::{size_of}
pub extend ListDocumentsResponse with @lib.Read::{read, read_with_limit}
pub extend ListDocumentsResponse with @lib.Write::{write}
pub extend ListDocumentsResponse with ToJson::{to_json}
pub extend ListDocumentsResponse with @json.FromJson::{from_json}
pub(all) struct CreateDocumentRequest {
  mut parent : String
  mut collection_id : String
  mut document_id : String
  mut document : Document?
  mut mask : DocumentMask?
  mut request_options : RequestOptions?
} derive(Eq, Debug)
pub impl @lib.Sized for CreateDocumentRequest with fn size_of(self) {
  let mut size = 0U
  if self.parent != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.parent))
  }
  if self.collection_id != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.collection_id))
  }
  if self.document_id != Default::default() {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(self.document_id))
  }
  if self.document is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  if self.mask is Some(v) {
    size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v))
  }
  size
}
pub impl Default for CreateDocumentRequest with fn default() -> CreateDocumentRequest {
  CreateDocumentRequest::{
    parent : Default::default(),
    collection_id : Default::default(),
    document_id : Default::default(),
    document : None,
    mask : None,
    request_options : None,
  }
}
#alias(new, deprecated)
pub fn CreateDocumentRequest::CreateDocumentRequest(parent : String, collection_id : String, document_id : String, document? : Document, mask? : DocumentMask, request_options? : RequestOptions) -> CreateDocumentRequest {
  CreateDocumentRequest::{
    parent,
    collection_id,
    document_id,
    document,
    mask,
    request_options,
  }
}
pub impl @lib.Read for CreateDocumentRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> CreateDocumentRequest raise {
  let msg : CreateDocumentRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.read_string()
      (2, _) => msg.collection_id = reader |> @lib.read_string()
      (3, _) => msg.document_id = reader |> @lib.read_string()
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.document = (reader |> @lib.read_message() : Document) |> Some
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mask = (reader |> @lib.read_message() : DocumentMask) |> Some
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for CreateDocumentRequest with fn write(self: CreateDocumentRequest, writer : &@lib.Writer) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.parent)
  }
  if self.collection_id != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.collection_id)
  }
  if self.document_id != Default::default() {
  writer |> @lib.write_varint(26UL);
  writer |> @lib.write_string(self.document_id)
  }
  if self.document is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
  if self.mask is Some(v) {
    writer |> @lib.write_varint(42UL);
    writer |> @lib.write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(50UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for CreateDocumentRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.parent != Default::default() {
  json["parent"] = ToJson::to_json(self.parent)
  }
  if self.collection_id != Default::default() {
  json["collectionId"] = ToJson::to_json(self.collection_id)
  }
  if self.document_id != Default::default() {
  json["documentId"] = ToJson::to_json(self.document_id)
  }
  match self.document {
      Some(v) => json["document"] = ToJson::to_json(v)
      _ => ()
    }
  match self.mask {
      Some(v) => json["mask"] = ToJson::to_json(v)
      _ => ()
    }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for CreateDocumentRequest with fn from_json(json: Json, path: @json.JsonPath) -> CreateDocumentRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for CreateDocumentRequest"))
  }
  let message : CreateDocumentRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("parent", value) => message.parent = @json.from_json(value, path~)
      ("collectionId", value) => message.collection_id = @json.from_json(value, path~)
      ("documentId", value) => message.document_id = @json.from_json(value, path~)
      ("document", value) => message.document = Some(@json.from_json(value, path~))
      ("mask", value) => message.mask = Some(@json.from_json(value, path~))
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for CreateDocumentRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> CreateDocumentRequest raise {
  let msg : CreateDocumentRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.async_read_string()
      (2, _) => msg.collection_id = reader |> @lib.async_read_string()
      (3, _) => msg.document_id = reader |> @lib.async_read_string()
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.document = (reader |> @lib.async_read_message() : Document) |> Some
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mask = (reader |> @lib.async_read_message() : DocumentMask) |> Some
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for CreateDocumentRequest with fn write(self: CreateDocumentRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.parent)
  }
  if self.collection_id != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.collection_id)
  }
  if self.document_id != Default::default() {
  writer |> @lib.async_write_varint(26UL);
  writer |> @lib.async_write_string(self.document_id)
  }
  if self.document is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
  if self.mask is Some(v) {
    writer |> @lib.async_write_varint(42UL);
    writer |> @lib.async_write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(50UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend CreateDocumentRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend CreateDocumentRequest with Eq::{not_equal}
pub extend CreateDocumentRequest with Debug::{to_repr}
pub extend CreateDocumentRequest with Default::{default}
pub extend CreateDocumentRequest with @lib.Sized::{size_of}
pub extend CreateDocumentRequest with @lib.Read::{read, read_with_limit}
pub extend CreateDocumentRequest with @lib.Write::{write}
pub extend CreateDocumentRequest with ToJson::{to_json}
pub extend CreateDocumentRequest with @json.FromJson::{from_json}
pub(all) struct UpdateDocumentRequest {
  mut document : Document?
  mut update_mask : DocumentMask?
  mut mask : DocumentMask?
  mut current_document : Precondition?
  mut request_options : RequestOptions?
} derive(Eq, Debug)
pub impl @lib.Sized for UpdateDocumentRequest with fn size_of(self) {
  let mut size = 0U
  if self.document is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.update_mask is Some(v) {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
  }
  if self.mask is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  if self.current_document is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v))
  }
  size
}
pub impl Default for UpdateDocumentRequest with fn default() -> UpdateDocumentRequest {
  UpdateDocumentRequest::{
    document : None,
    update_mask : None,
    mask : None,
    current_document : None,
    request_options : None,
  }
}
#alias(new, deprecated)
pub fn UpdateDocumentRequest::UpdateDocumentRequest(document? : Document, update_mask? : DocumentMask, mask? : DocumentMask, current_document? : Precondition, request_options? : RequestOptions) -> UpdateDocumentRequest {
  UpdateDocumentRequest::{
    document,
    update_mask,
    mask,
    current_document,
    request_options,
  }
}
pub impl @lib.Read for UpdateDocumentRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> UpdateDocumentRequest raise {
  let msg : UpdateDocumentRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.document = (reader |> @lib.read_message() : Document) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.update_mask = (reader |> @lib.read_message() : DocumentMask) |> Some
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mask = (reader |> @lib.read_message() : DocumentMask) |> Some
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.current_document = (reader |> @lib.read_message() : Precondition) |> Some
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for UpdateDocumentRequest with fn write(self: UpdateDocumentRequest, writer : &@lib.Writer) -> Unit raise {
  if self.document is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  if self.update_mask is Some(v) {
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
  if self.mask is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
  if self.current_document is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(42UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for UpdateDocumentRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.document {
      Some(v) => json["document"] = ToJson::to_json(v)
      _ => ()
    }
  match self.update_mask {
      Some(v) => json["updateMask"] = ToJson::to_json(v)
      _ => ()
    }
  match self.mask {
      Some(v) => json["mask"] = ToJson::to_json(v)
      _ => ()
    }
  match self.current_document {
      Some(v) => json["currentDocument"] = ToJson::to_json(v)
      _ => ()
    }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for UpdateDocumentRequest with fn from_json(json: Json, path: @json.JsonPath) -> UpdateDocumentRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for UpdateDocumentRequest"))
  }
  let message : UpdateDocumentRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("document", value) => message.document = Some(@json.from_json(value, path~))
      ("updateMask", value) => message.update_mask = Some(@json.from_json(value, path~))
      ("mask", value) => message.mask = Some(@json.from_json(value, path~))
      ("currentDocument", value) => message.current_document = Some(@json.from_json(value, path~))
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for UpdateDocumentRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> UpdateDocumentRequest raise {
  let msg : UpdateDocumentRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.document = (reader |> @lib.async_read_message() : Document) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.update_mask = (reader |> @lib.async_read_message() : DocumentMask) |> Some
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mask = (reader |> @lib.async_read_message() : DocumentMask) |> Some
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.current_document = (reader |> @lib.async_read_message() : Precondition) |> Some
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for UpdateDocumentRequest with fn write(self: UpdateDocumentRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.document is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  if self.update_mask is Some(v) {
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
  if self.mask is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
  if self.current_document is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(42UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend UpdateDocumentRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend UpdateDocumentRequest with Eq::{not_equal}
pub extend UpdateDocumentRequest with Debug::{to_repr}
pub extend UpdateDocumentRequest with Default::{default}
pub extend UpdateDocumentRequest with @lib.Sized::{size_of}
pub extend UpdateDocumentRequest with @lib.Read::{read, read_with_limit}
pub extend UpdateDocumentRequest with @lib.Write::{write}
pub extend UpdateDocumentRequest with ToJson::{to_json}
pub extend UpdateDocumentRequest with @json.FromJson::{from_json}
pub(all) struct DeleteDocumentRequest {
  mut name : String
  mut current_document : Precondition?
  mut request_options : RequestOptions?
} derive(Eq, Debug)
pub impl @lib.Sized for DeleteDocumentRequest with fn size_of(self) {
  let mut size = 0U
  if self.name != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.name))
  }
  if self.current_document is Some(v) {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  size
}
pub impl Default for DeleteDocumentRequest with fn default() -> DeleteDocumentRequest {
  DeleteDocumentRequest::{
    name : Default::default(),
    current_document : None,
    request_options : None,
  }
}
#alias(new, deprecated)
pub fn DeleteDocumentRequest::DeleteDocumentRequest(name : String, current_document? : Precondition, request_options? : RequestOptions) -> DeleteDocumentRequest {
  DeleteDocumentRequest::{
    name,
    current_document,
    request_options,
  }
}
pub impl @lib.Read for DeleteDocumentRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> DeleteDocumentRequest raise {
  let msg : DeleteDocumentRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.current_document = (reader |> @lib.read_message() : Precondition) |> Some
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for DeleteDocumentRequest with fn write(self: DeleteDocumentRequest, writer : &@lib.Writer) -> Unit raise {
  if self.name != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.name)
  }
  if self.current_document is Some(v) {
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for DeleteDocumentRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.name != Default::default() {
  json["name"] = ToJson::to_json(self.name)
  }
  match self.current_document {
      Some(v) => json["currentDocument"] = ToJson::to_json(v)
      _ => ()
    }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for DeleteDocumentRequest with fn from_json(json: Json, path: @json.JsonPath) -> DeleteDocumentRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for DeleteDocumentRequest"))
  }
  let message : DeleteDocumentRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("name", value) => message.name = @json.from_json(value, path~)
      ("currentDocument", value) => message.current_document = Some(@json.from_json(value, path~))
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for DeleteDocumentRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> DeleteDocumentRequest raise {
  let msg : DeleteDocumentRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.name = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.current_document = (reader |> @lib.async_read_message() : Precondition) |> Some
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for DeleteDocumentRequest with fn write(self: DeleteDocumentRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.name != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.name)
  }
  if self.current_document is Some(v) {
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend DeleteDocumentRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend DeleteDocumentRequest with Eq::{not_equal}
pub extend DeleteDocumentRequest with Debug::{to_repr}
pub extend DeleteDocumentRequest with Default::{default}
pub extend DeleteDocumentRequest with @lib.Sized::{size_of}
pub extend DeleteDocumentRequest with @lib.Read::{read, read_with_limit}
pub extend DeleteDocumentRequest with @lib.Write::{write}
pub extend DeleteDocumentRequest with ToJson::{to_json}
pub extend DeleteDocumentRequest with @json.FromJson::{from_json}
pub(all) struct BatchGetDocumentsRequest {
  mut database : String
  mut documents : Array[String]
  mut mask : DocumentMask?
  mut request_options : RequestOptions?
  mut consistency_selector : BatchGetDocumentsRequest_ConsistencySelector
} derive(Eq, Debug)
pub(all) enum BatchGetDocumentsRequest_ConsistencySelector {
  Transaction(Bytes)
  NewTransaction(TransactionOptions)
  ReadTime(@protobuf.Timestamp)
  NotSet
} derive(Eq, Debug)
pub impl Default for BatchGetDocumentsRequest_ConsistencySelector with fn default() -> BatchGetDocumentsRequest_ConsistencySelector {
  NotSet
}
pub impl @json.FromJson for BatchGetDocumentsRequest_ConsistencySelector with fn from_json(json: Json, path: @json.JsonPath) -> BatchGetDocumentsRequest_ConsistencySelector raise {
  try { BatchGetDocumentsRequest_ConsistencySelector::Transaction(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { BatchGetDocumentsRequest_ConsistencySelector::NewTransaction(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { BatchGetDocumentsRequest_ConsistencySelector::ReadTime(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
BatchGetDocumentsRequest_ConsistencySelector::NotSet
}
pub impl ToJson for BatchGetDocumentsRequest_ConsistencySelector with fn to_json(self : BatchGetDocumentsRequest_ConsistencySelector) -> Json {
  match self {
    BatchGetDocumentsRequest_ConsistencySelector::Transaction(v) => ToJson::to_json(v)
    BatchGetDocumentsRequest_ConsistencySelector::NewTransaction(v) => ToJson::to_json(v)
    BatchGetDocumentsRequest_ConsistencySelector::ReadTime(v) => ToJson::to_json(v)
    BatchGetDocumentsRequest_ConsistencySelector::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend BatchGetDocumentsRequest_ConsistencySelector with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BatchGetDocumentsRequest_ConsistencySelector with Eq::{not_equal}
pub extend BatchGetDocumentsRequest_ConsistencySelector with Debug::{to_repr}
pub extend BatchGetDocumentsRequest_ConsistencySelector with Default::{default}
pub extend BatchGetDocumentsRequest_ConsistencySelector with ToJson::{to_json}
pub extend BatchGetDocumentsRequest_ConsistencySelector with @json.FromJson::{from_json}
pub impl @lib.Sized for BatchGetDocumentsRequest with fn size_of(self) {
  let mut size = 0U
  if self.database != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.database))
  }
  for s in self.documents {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  if self.mask is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(8U, @lib.size_of(v))
  }
  match self.consistency_selector {
    Transaction(v) => { size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v)) }
    NewTransaction(v) => { size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v)) }
    ReadTime(v) => { size += @lib.size_of_length_delimited_field(7U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for BatchGetDocumentsRequest with fn default() -> BatchGetDocumentsRequest {
  BatchGetDocumentsRequest::{
    database : Default::default(),
    documents : [],
    mask : None,
    request_options : None,
    consistency_selector : BatchGetDocumentsRequest_ConsistencySelector::NotSet,
  }
}
#alias(new, deprecated)
pub fn BatchGetDocumentsRequest::BatchGetDocumentsRequest(database : String, documents : Array[String], mask? : DocumentMask, request_options? : RequestOptions, consistency_selector?: BatchGetDocumentsRequest_ConsistencySelector = BatchGetDocumentsRequest_ConsistencySelector::NotSet) -> BatchGetDocumentsRequest {
  BatchGetDocumentsRequest::{
    database,
    documents,
    mask,
    request_options,
    consistency_selector,
  }
}
pub impl @lib.Read for BatchGetDocumentsRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> BatchGetDocumentsRequest raise {
  let msg : BatchGetDocumentsRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.read_string()
      (2, _) => msg.documents.push(reader |> @lib.read_string())
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mask = (reader |> @lib.read_message() : DocumentMask) |> Some
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      (4, _) => msg.consistency_selector = reader |> @lib.read_bytes() |> BatchGetDocumentsRequest_ConsistencySelector::Transaction
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.read_message() : TransactionOptions) |> BatchGetDocumentsRequest_ConsistencySelector::NewTransaction
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.read_message() : @protobuf.Timestamp) |> BatchGetDocumentsRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for BatchGetDocumentsRequest with fn write(self: BatchGetDocumentsRequest, writer : &@lib.Writer) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.database)
  }
  for item in self.documents {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(item)
  }
  if self.mask is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(66UL);
    writer |> @lib.write_message(v)
  }
  match self.consistency_selector {
    BatchGetDocumentsRequest_ConsistencySelector::Transaction(v) => {
      writer |> @lib.write_varint(34UL)
      writer |> @lib.write_bytes(v)
     }
    BatchGetDocumentsRequest_ConsistencySelector::NewTransaction(v) => {
      writer |> @lib.write_varint(42UL)
      writer |> @lib.write_message(v)
     }
    BatchGetDocumentsRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.write_varint(58UL)
      writer |> @lib.write_message(v)
     }
    BatchGetDocumentsRequest_ConsistencySelector::NotSet => ()
  }
}
pub impl ToJson for BatchGetDocumentsRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.database != Default::default() {
  json["database"] = ToJson::to_json(self.database)
  }
  if self.documents != Default::default() {
  json["documents"] = ToJson::to_json(self.documents)
  }
  match self.mask {
      Some(v) => json["mask"] = ToJson::to_json(v)
      _ => ()
    }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  match self.consistency_selector {
    NotSet => ()
    Transaction(v) => json["transaction"] = ToJson::to_json(v)
    NewTransaction(v) => json["newTransaction"] = ToJson::to_json(v)
    ReadTime(v) => json["readTime"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for BatchGetDocumentsRequest with fn from_json(json: Json, path: @json.JsonPath) -> BatchGetDocumentsRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for BatchGetDocumentsRequest"))
  }
  let message : BatchGetDocumentsRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("database", value) => message.database = @json.from_json(value, path~)
      ("documents", Array(value)) => message.documents = value.map(v => 
@json.from_json(v, path~))
      ("mask", value) => message.mask = Some(@json.from_json(value, path~))
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      ("transaction", value) => message.consistency_selector = @json.from_json(value, path~)
      ("newTransaction", value) => message.consistency_selector = @json.from_json(value, path~)
      ("readTime", value) => message.consistency_selector = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for BatchGetDocumentsRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> BatchGetDocumentsRequest raise {
  let msg : BatchGetDocumentsRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.async_read_string()
      (2, _) => msg.documents.push(reader |> @lib.async_read_string())
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.mask = (reader |> @lib.async_read_message() : DocumentMask) |> Some
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      (4, _) => msg.consistency_selector = reader |> @lib.async_read_bytes() |> BatchGetDocumentsRequest_ConsistencySelector::Transaction
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.async_read_message() : TransactionOptions) |> BatchGetDocumentsRequest_ConsistencySelector::NewTransaction
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> BatchGetDocumentsRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for BatchGetDocumentsRequest with fn write(self: BatchGetDocumentsRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.database)
  }
  for item in self.documents {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(item)
  }
  if self.mask is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(66UL);
    writer |> @lib.async_write_message(v)
  }
  match self.consistency_selector {
    BatchGetDocumentsRequest_ConsistencySelector::Transaction(v) => {
      writer |> @lib.async_write_varint(34UL)
      writer |> @lib.async_write_bytes(v)
     }
    BatchGetDocumentsRequest_ConsistencySelector::NewTransaction(v) => {
      writer |> @lib.async_write_varint(42UL)
      writer |> @lib.async_write_message(v)
     }
    BatchGetDocumentsRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.async_write_varint(58UL)
      writer |> @lib.async_write_message(v)
     }
    BatchGetDocumentsRequest_ConsistencySelector::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend BatchGetDocumentsRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BatchGetDocumentsRequest with Eq::{not_equal}
pub extend BatchGetDocumentsRequest with Debug::{to_repr}
pub extend BatchGetDocumentsRequest with Default::{default}
pub extend BatchGetDocumentsRequest with @lib.Sized::{size_of}
pub extend BatchGetDocumentsRequest with @lib.Read::{read, read_with_limit}
pub extend BatchGetDocumentsRequest with @lib.Write::{write}
pub extend BatchGetDocumentsRequest with ToJson::{to_json}
pub extend BatchGetDocumentsRequest with @json.FromJson::{from_json}
pub(all) struct BatchGetDocumentsResponse {
  mut transaction : Bytes
  mut read_time : @protobuf.Timestamp?
  mut result : BatchGetDocumentsResponse_Result
} derive(Eq, Debug)
pub(all) enum BatchGetDocumentsResponse_Result {
  Found(Document)
  Missing(String)
  NotSet
} derive(Eq, Debug)
pub impl Default for BatchGetDocumentsResponse_Result with fn default() -> BatchGetDocumentsResponse_Result {
  NotSet
}
pub impl @json.FromJson for BatchGetDocumentsResponse_Result with fn from_json(json: Json, path: @json.JsonPath) -> BatchGetDocumentsResponse_Result raise {
  try { BatchGetDocumentsResponse_Result::Found(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { BatchGetDocumentsResponse_Result::Missing(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
BatchGetDocumentsResponse_Result::NotSet
}
pub impl ToJson for BatchGetDocumentsResponse_Result with fn to_json(self : BatchGetDocumentsResponse_Result) -> Json {
  match self {
    BatchGetDocumentsResponse_Result::Found(v) => ToJson::to_json(v)
    BatchGetDocumentsResponse_Result::Missing(v) => ToJson::to_json(v)
    BatchGetDocumentsResponse_Result::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend BatchGetDocumentsResponse_Result with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BatchGetDocumentsResponse_Result with Eq::{not_equal}
pub extend BatchGetDocumentsResponse_Result with Debug::{to_repr}
pub extend BatchGetDocumentsResponse_Result with Default::{default}
pub extend BatchGetDocumentsResponse_Result with ToJson::{to_json}
pub extend BatchGetDocumentsResponse_Result with @json.FromJson::{from_json}
pub impl @lib.Sized for BatchGetDocumentsResponse with fn size_of(self) {
  let mut size = 0U
  if self.transaction != Default::default() {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(self.transaction))
  }
  if self.read_time is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  match self.result {
    Found(v) => { size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v)) }
    Missing(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for BatchGetDocumentsResponse with fn default() -> BatchGetDocumentsResponse {
  BatchGetDocumentsResponse::{
    transaction : Default::default(),
    read_time : None,
    result : BatchGetDocumentsResponse_Result::NotSet,
  }
}
#alias(new, deprecated)
pub fn BatchGetDocumentsResponse::BatchGetDocumentsResponse(transaction : Bytes, read_time? : @protobuf.Timestamp, result?: BatchGetDocumentsResponse_Result = BatchGetDocumentsResponse_Result::NotSet) -> BatchGetDocumentsResponse {
  BatchGetDocumentsResponse::{
    transaction,
    read_time,
    result,
  }
}
pub impl @lib.Read for BatchGetDocumentsResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> BatchGetDocumentsResponse raise {
  let msg : BatchGetDocumentsResponse = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (3, _) => msg.transaction = reader |> @lib.read_bytes()
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.read_time = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Some
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.result = (reader |> @lib.read_message() : Document) |> BatchGetDocumentsResponse_Result::Found
      (2, _) => msg.result = reader |> @lib.read_string() |> BatchGetDocumentsResponse_Result::Missing
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for BatchGetDocumentsResponse with fn write(self: BatchGetDocumentsResponse, writer : &@lib.Writer) -> Unit raise {
  if self.transaction != Default::default() {
  writer |> @lib.write_varint(26UL);
  writer |> @lib.write_bytes(self.transaction)
  }
  if self.read_time is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
  match self.result {
    BatchGetDocumentsResponse_Result::Found(v) => {
      writer |> @lib.write_varint(10UL)
      writer |> @lib.write_message(v)
     }
    BatchGetDocumentsResponse_Result::Missing(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_string(v)
     }
    BatchGetDocumentsResponse_Result::NotSet => ()
  }
}
pub impl ToJson for BatchGetDocumentsResponse with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.transaction != Default::default() {
  json["transaction"] = Json(@lib.base64_encode(self.transaction))
  }
  match self.read_time {
      Some(v) => json["readTime"] = ToJson::to_json(v)
      _ => ()
    }
  match self.result {
    NotSet => ()
    Found(v) => json["found"] = ToJson::to_json(v)
    Missing(v) => json["missing"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for BatchGetDocumentsResponse with fn from_json(json: Json, path: @json.JsonPath) -> BatchGetDocumentsResponse raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for BatchGetDocumentsResponse"))
  }
  let message : BatchGetDocumentsResponse = Default::default()
  for key, value in obj {
    match (key, value) {
      ("transaction", String(value)) => message.transaction = try @lib.base64_decode(value) catch { _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding")) }
      ("readTime", value) => message.read_time = Some(@json.from_json(value, path~))
      ("found", value) => message.result = @json.from_json(value, path~)
      ("missing", value) => message.result = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for BatchGetDocumentsResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> BatchGetDocumentsResponse raise {
  let msg : BatchGetDocumentsResponse = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (3, _) => msg.transaction = reader |> @lib.async_read_bytes()
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.read_time = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Some
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.result = (reader |> @lib.async_read_message() : Document) |> BatchGetDocumentsResponse_Result::Found
      (2, _) => msg.result = reader |> @lib.async_read_string() |> BatchGetDocumentsResponse_Result::Missing
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for BatchGetDocumentsResponse with fn write(self: BatchGetDocumentsResponse, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.transaction != Default::default() {
  writer |> @lib.async_write_varint(26UL);
  writer |> @lib.async_write_bytes(self.transaction)
  }
  if self.read_time is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
  match self.result {
    BatchGetDocumentsResponse_Result::Found(v) => {
      writer |> @lib.async_write_varint(10UL)
      writer |> @lib.async_write_message(v)
     }
    BatchGetDocumentsResponse_Result::Missing(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_string(v)
     }
    BatchGetDocumentsResponse_Result::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend BatchGetDocumentsResponse with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BatchGetDocumentsResponse with Eq::{not_equal}
pub extend BatchGetDocumentsResponse with Debug::{to_repr}
pub extend BatchGetDocumentsResponse with Default::{default}
pub extend BatchGetDocumentsResponse with @lib.Sized::{size_of}
pub extend BatchGetDocumentsResponse with @lib.Read::{read, read_with_limit}
pub extend BatchGetDocumentsResponse with @lib.Write::{write}
pub extend BatchGetDocumentsResponse with ToJson::{to_json}
pub extend BatchGetDocumentsResponse with @json.FromJson::{from_json}
pub(all) struct BeginTransactionRequest {
  mut database : String
  mut options : TransactionOptions?
  mut request_options : RequestOptions?
} derive(Eq, Debug)
pub impl @lib.Sized for BeginTransactionRequest with fn size_of(self) {
  let mut size = 0U
  if self.database != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.database))
  }
  if self.options is Some(v) {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  size
}
pub impl Default for BeginTransactionRequest with fn default() -> BeginTransactionRequest {
  BeginTransactionRequest::{
    database : Default::default(),
    options : None,
    request_options : None,
  }
}
#alias(new, deprecated)
pub fn BeginTransactionRequest::BeginTransactionRequest(database : String, options? : TransactionOptions, request_options? : RequestOptions) -> BeginTransactionRequest {
  BeginTransactionRequest::{
    database,
    options,
    request_options,
  }
}
pub impl @lib.Read for BeginTransactionRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> BeginTransactionRequest raise {
  let msg : BeginTransactionRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.options = (reader |> @lib.read_message() : TransactionOptions) |> Some
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for BeginTransactionRequest with fn write(self: BeginTransactionRequest, writer : &@lib.Writer) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.database)
  }
  if self.options is Some(v) {
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for BeginTransactionRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.database != Default::default() {
  json["database"] = ToJson::to_json(self.database)
  }
  match self.options {
      Some(v) => json["options"] = ToJson::to_json(v)
      _ => ()
    }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for BeginTransactionRequest with fn from_json(json: Json, path: @json.JsonPath) -> BeginTransactionRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for BeginTransactionRequest"))
  }
  let message : BeginTransactionRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("database", value) => message.database = @json.from_json(value, path~)
      ("options", value) => message.options = Some(@json.from_json(value, path~))
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for BeginTransactionRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> BeginTransactionRequest raise {
  let msg : BeginTransactionRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.options = (reader |> @lib.async_read_message() : TransactionOptions) |> Some
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for BeginTransactionRequest with fn write(self: BeginTransactionRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.database)
  }
  if self.options is Some(v) {
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend BeginTransactionRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BeginTransactionRequest with Eq::{not_equal}
pub extend BeginTransactionRequest with Debug::{to_repr}
pub extend BeginTransactionRequest with Default::{default}
pub extend BeginTransactionRequest with @lib.Sized::{size_of}
pub extend BeginTransactionRequest with @lib.Read::{read, read_with_limit}
pub extend BeginTransactionRequest with @lib.Write::{write}
pub extend BeginTransactionRequest with ToJson::{to_json}
pub extend BeginTransactionRequest with @json.FromJson::{from_json}
pub(all) struct BeginTransactionResponse {
  mut transaction : Bytes
} derive(Eq, Debug)
pub impl @lib.Sized for BeginTransactionResponse with fn size_of(self) {
  let mut size = 0U
  if self.transaction != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.transaction))
  }
  size
}
pub impl Default for BeginTransactionResponse with fn default() -> BeginTransactionResponse {
  BeginTransactionResponse::{
    transaction : Default::default(),
  }
}
#alias(new, deprecated)
pub fn BeginTransactionResponse::BeginTransactionResponse(transaction : Bytes) -> BeginTransactionResponse {
  BeginTransactionResponse::{
    transaction,
  }
}
pub impl @lib.Read for BeginTransactionResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> BeginTransactionResponse raise {
  let msg : BeginTransactionResponse = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.transaction = reader |> @lib.read_bytes()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for BeginTransactionResponse with fn write(self: BeginTransactionResponse, writer : &@lib.Writer) -> Unit raise {
  if self.transaction != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_bytes(self.transaction)
  }
}
pub impl ToJson for BeginTransactionResponse with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.transaction != Default::default() {
  json["transaction"] = Json(@lib.base64_encode(self.transaction))
  }
  Json::object(json)
}
pub impl @json.FromJson for BeginTransactionResponse with fn from_json(json: Json, path: @json.JsonPath) -> BeginTransactionResponse raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for BeginTransactionResponse"))
  }
  let message : BeginTransactionResponse = Default::default()
  for key, value in obj {
    match (key, value) {
      ("transaction", String(value)) => message.transaction = try @lib.base64_decode(value) catch { _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding")) }
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for BeginTransactionResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> BeginTransactionResponse raise {
  let msg : BeginTransactionResponse = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.transaction = reader |> @lib.async_read_bytes()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for BeginTransactionResponse with fn write(self: BeginTransactionResponse, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.transaction != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_bytes(self.transaction)
  }
}
#deprecated("Use `==` instead")
pub extend BeginTransactionResponse with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BeginTransactionResponse with Eq::{not_equal}
pub extend BeginTransactionResponse with Debug::{to_repr}
pub extend BeginTransactionResponse with Default::{default}
pub extend BeginTransactionResponse with @lib.Sized::{size_of}
pub extend BeginTransactionResponse with @lib.Read::{read, read_with_limit}
pub extend BeginTransactionResponse with @lib.Write::{write}
pub extend BeginTransactionResponse with ToJson::{to_json}
pub extend BeginTransactionResponse with @json.FromJson::{from_json}
pub(all) struct CommitRequest {
  mut database : String
  mut writes : Array[Write]
  mut transaction : Bytes
  mut request_options : RequestOptions?
} derive(Eq, Debug)
pub impl @lib.Sized for CommitRequest with fn size_of(self) {
  let mut size = 0U
  if self.database != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.database))
  }
  for s in self.writes {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  if self.transaction != Default::default() {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(self.transaction))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  size
}
pub impl Default for CommitRequest with fn default() -> CommitRequest {
  CommitRequest::{
    database : Default::default(),
    writes : [],
    transaction : Default::default(),
    request_options : None,
  }
}
#alias(new, deprecated)
pub fn CommitRequest::CommitRequest(database : String, writes : Array[Write], transaction : Bytes, request_options? : RequestOptions) -> CommitRequest {
  CommitRequest::{
    database,
    writes,
    transaction,
    request_options,
  }
}
pub impl @lib.Read for CommitRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> CommitRequest raise {
  let msg : CommitRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.writes.push((reader |> @lib.read_message() : Write))
      (3, _) => msg.transaction = reader |> @lib.read_bytes()
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for CommitRequest with fn write(self: CommitRequest, writer : &@lib.Writer) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.database)
  }
  for item in self.writes {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
  if self.transaction != Default::default() {
  writer |> @lib.write_varint(26UL);
  writer |> @lib.write_bytes(self.transaction)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for CommitRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.database != Default::default() {
  json["database"] = ToJson::to_json(self.database)
  }
  if self.writes != Default::default() {
  json["writes"] = ToJson::to_json(self.writes)
  }
  if self.transaction != Default::default() {
  json["transaction"] = Json(@lib.base64_encode(self.transaction))
  }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for CommitRequest with fn from_json(json: Json, path: @json.JsonPath) -> CommitRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for CommitRequest"))
  }
  let message : CommitRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("database", value) => message.database = @json.from_json(value, path~)
      ("writes", Array(value)) => message.writes = value.map(v => 
@json.from_json(v, path~))
      ("transaction", String(value)) => message.transaction = try @lib.base64_decode(value) catch { _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding")) }
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for CommitRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> CommitRequest raise {
  let msg : CommitRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.writes.push((reader |> @lib.async_read_message() : Write))
      (3, _) => msg.transaction = reader |> @lib.async_read_bytes()
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for CommitRequest with fn write(self: CommitRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.database)
  }
  for item in self.writes {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
  if self.transaction != Default::default() {
  writer |> @lib.async_write_varint(26UL);
  writer |> @lib.async_write_bytes(self.transaction)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend CommitRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend CommitRequest with Eq::{not_equal}
pub extend CommitRequest with Debug::{to_repr}
pub extend CommitRequest with Default::{default}
pub extend CommitRequest with @lib.Sized::{size_of}
pub extend CommitRequest with @lib.Read::{read, read_with_limit}
pub extend CommitRequest with @lib.Write::{write}
pub extend CommitRequest with ToJson::{to_json}
pub extend CommitRequest with @json.FromJson::{from_json}
pub(all) struct CommitResponse {
  mut write_results : Array[WriteResult]
  mut commit_time : @protobuf.Timestamp?
} derive(Eq, Debug)
pub impl @lib.Sized for CommitResponse with fn size_of(self) {
  let mut size = 0U
  for s in self.write_results {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  if self.commit_time is Some(v) {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
  }
  size
}
pub impl Default for CommitResponse with fn default() -> CommitResponse {
  CommitResponse::{
    write_results : [],
    commit_time : None,
  }
}
#alias(new, deprecated)
pub fn CommitResponse::CommitResponse(write_results : Array[WriteResult], commit_time? : @protobuf.Timestamp) -> CommitResponse {
  CommitResponse::{
    write_results,
    commit_time,
  }
}
pub impl @lib.Read for CommitResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> CommitResponse raise {
  let msg : CommitResponse = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.write_results.push((reader |> @lib.read_message() : WriteResult))
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.commit_time = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for CommitResponse with fn write(self: CommitResponse, writer : &@lib.Writer) -> Unit raise {
  for item in self.write_results {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
  if self.commit_time is Some(v) {
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for CommitResponse with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.write_results != Default::default() {
  json["writeResults"] = ToJson::to_json(self.write_results)
  }
  match self.commit_time {
      Some(v) => json["commitTime"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for CommitResponse with fn from_json(json: Json, path: @json.JsonPath) -> CommitResponse raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for CommitResponse"))
  }
  let message : CommitResponse = Default::default()
  for key, value in obj {
    match (key, value) {
      ("writeResults", Array(value)) => message.write_results = value.map(v => 
@json.from_json(v, path~))
      ("commitTime", value) => message.commit_time = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for CommitResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> CommitResponse raise {
  let msg : CommitResponse = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.write_results.push((reader |> @lib.async_read_message() : WriteResult))
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.commit_time = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for CommitResponse with fn write(self: CommitResponse, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.write_results {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
  if self.commit_time is Some(v) {
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend CommitResponse with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend CommitResponse with Eq::{not_equal}
pub extend CommitResponse with Debug::{to_repr}
pub extend CommitResponse with Default::{default}
pub extend CommitResponse with @lib.Sized::{size_of}
pub extend CommitResponse with @lib.Read::{read, read_with_limit}
pub extend CommitResponse with @lib.Write::{write}
pub extend CommitResponse with ToJson::{to_json}
pub extend CommitResponse with @json.FromJson::{from_json}
pub(all) struct RollbackRequest {
  mut database : String
  mut transaction : Bytes
  mut request_options : RequestOptions?
} derive(Eq, Debug)
pub impl @lib.Sized for RollbackRequest with fn size_of(self) {
  let mut size = 0U
  if self.database != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.database))
  }
  if self.transaction != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.transaction))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  size
}
pub impl Default for RollbackRequest with fn default() -> RollbackRequest {
  RollbackRequest::{
    database : Default::default(),
    transaction : Default::default(),
    request_options : None,
  }
}
#alias(new, deprecated)
pub fn RollbackRequest::RollbackRequest(database : String, transaction : Bytes, request_options? : RequestOptions) -> RollbackRequest {
  RollbackRequest::{
    database,
    transaction,
    request_options,
  }
}
pub impl @lib.Read for RollbackRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> RollbackRequest raise {
  let msg : RollbackRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.read_string()
      (2, _) => msg.transaction = reader |> @lib.read_bytes()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for RollbackRequest with fn write(self: RollbackRequest, writer : &@lib.Writer) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.database)
  }
  if self.transaction != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_bytes(self.transaction)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for RollbackRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.database != Default::default() {
  json["database"] = ToJson::to_json(self.database)
  }
  if self.transaction != Default::default() {
  json["transaction"] = Json(@lib.base64_encode(self.transaction))
  }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for RollbackRequest with fn from_json(json: Json, path: @json.JsonPath) -> RollbackRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for RollbackRequest"))
  }
  let message : RollbackRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("database", value) => message.database = @json.from_json(value, path~)
      ("transaction", String(value)) => message.transaction = try @lib.base64_decode(value) catch { _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding")) }
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for RollbackRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> RollbackRequest raise {
  let msg : RollbackRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.async_read_string()
      (2, _) => msg.transaction = reader |> @lib.async_read_bytes()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for RollbackRequest with fn write(self: RollbackRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.database)
  }
  if self.transaction != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_bytes(self.transaction)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend RollbackRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RollbackRequest with Eq::{not_equal}
pub extend RollbackRequest with Debug::{to_repr}
pub extend RollbackRequest with Default::{default}
pub extend RollbackRequest with @lib.Sized::{size_of}
pub extend RollbackRequest with @lib.Read::{read, read_with_limit}
pub extend RollbackRequest with @lib.Write::{write}
pub extend RollbackRequest with ToJson::{to_json}
pub extend RollbackRequest with @json.FromJson::{from_json}
pub(all) struct RunQueryRequest {
  mut parent : String
  mut explain_options : ExplainOptions?
  mut request_options : RequestOptions?
  mut query_type : RunQueryRequest_QueryType
  mut consistency_selector : RunQueryRequest_ConsistencySelector
} derive(Eq, Debug)
pub(all) enum RunQueryRequest_QueryType {
  StructuredQuery(StructuredQuery)
  NotSet
} derive(Eq, Debug)
pub impl Default for RunQueryRequest_QueryType with fn default() -> RunQueryRequest_QueryType {
  NotSet
}
pub impl @json.FromJson for RunQueryRequest_QueryType with fn from_json(json: Json, path: @json.JsonPath) -> RunQueryRequest_QueryType raise {
  try { RunQueryRequest_QueryType::StructuredQuery(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
RunQueryRequest_QueryType::NotSet
}
pub impl ToJson for RunQueryRequest_QueryType with fn to_json(self : RunQueryRequest_QueryType) -> Json {
  match self {
    RunQueryRequest_QueryType::StructuredQuery(v) => ToJson::to_json(v)
    RunQueryRequest_QueryType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend RunQueryRequest_QueryType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RunQueryRequest_QueryType with Eq::{not_equal}
pub extend RunQueryRequest_QueryType with Debug::{to_repr}
pub extend RunQueryRequest_QueryType with Default::{default}
pub extend RunQueryRequest_QueryType with ToJson::{to_json}
pub extend RunQueryRequest_QueryType with @json.FromJson::{from_json}
pub(all) enum RunQueryRequest_ConsistencySelector {
  Transaction(Bytes)
  NewTransaction(TransactionOptions)
  ReadTime(@protobuf.Timestamp)
  NotSet
} derive(Eq, Debug)
pub impl Default for RunQueryRequest_ConsistencySelector with fn default() -> RunQueryRequest_ConsistencySelector {
  NotSet
}
pub impl @json.FromJson for RunQueryRequest_ConsistencySelector with fn from_json(json: Json, path: @json.JsonPath) -> RunQueryRequest_ConsistencySelector raise {
  try { RunQueryRequest_ConsistencySelector::Transaction(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { RunQueryRequest_ConsistencySelector::NewTransaction(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { RunQueryRequest_ConsistencySelector::ReadTime(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
RunQueryRequest_ConsistencySelector::NotSet
}
pub impl ToJson for RunQueryRequest_ConsistencySelector with fn to_json(self : RunQueryRequest_ConsistencySelector) -> Json {
  match self {
    RunQueryRequest_ConsistencySelector::Transaction(v) => ToJson::to_json(v)
    RunQueryRequest_ConsistencySelector::NewTransaction(v) => ToJson::to_json(v)
    RunQueryRequest_ConsistencySelector::ReadTime(v) => ToJson::to_json(v)
    RunQueryRequest_ConsistencySelector::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend RunQueryRequest_ConsistencySelector with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RunQueryRequest_ConsistencySelector with Eq::{not_equal}
pub extend RunQueryRequest_ConsistencySelector with Debug::{to_repr}
pub extend RunQueryRequest_ConsistencySelector with Default::{default}
pub extend RunQueryRequest_ConsistencySelector with ToJson::{to_json}
pub extend RunQueryRequest_ConsistencySelector with @json.FromJson::{from_json}
pub impl @lib.Sized for RunQueryRequest with fn size_of(self) {
  let mut size = 0U
  if self.parent != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.parent))
  }
  if self.explain_options is Some(v) {
    size += @lib.size_of_length_delimited_field(10U, @lib.size_of(v))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(11U, @lib.size_of(v))
  }
  match self.query_type {
    StructuredQuery(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    NotSet => ()
  }
  match self.consistency_selector {
    Transaction(v) => { size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v)) }
    NewTransaction(v) => { size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v)) }
    ReadTime(v) => { size += @lib.size_of_length_delimited_field(7U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for RunQueryRequest with fn default() -> RunQueryRequest {
  RunQueryRequest::{
    parent : Default::default(),
    explain_options : None,
    request_options : None,
    query_type : RunQueryRequest_QueryType::NotSet,
    consistency_selector : RunQueryRequest_ConsistencySelector::NotSet,
  }
}
#alias(new, deprecated)
pub fn RunQueryRequest::RunQueryRequest(parent : String, explain_options? : ExplainOptions, request_options? : RequestOptions, query_type?: RunQueryRequest_QueryType = RunQueryRequest_QueryType::NotSet, consistency_selector?: RunQueryRequest_ConsistencySelector = RunQueryRequest_ConsistencySelector::NotSet) -> RunQueryRequest {
  RunQueryRequest::{
    parent,
    explain_options,
    request_options,
    query_type,
    consistency_selector,
  }
}
pub impl @lib.Read for RunQueryRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> RunQueryRequest raise {
  let msg : RunQueryRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.read_string()
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.explain_options = (reader |> @lib.read_message() : ExplainOptions) |> Some
      (11, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.query_type = (reader |> @lib.read_message() : StructuredQuery) |> RunQueryRequest_QueryType::StructuredQuery
      (5, _) => msg.consistency_selector = reader |> @lib.read_bytes() |> RunQueryRequest_ConsistencySelector::Transaction
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.read_message() : TransactionOptions) |> RunQueryRequest_ConsistencySelector::NewTransaction
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.read_message() : @protobuf.Timestamp) |> RunQueryRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for RunQueryRequest with fn write(self: RunQueryRequest, writer : &@lib.Writer) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.parent)
  }
  if self.explain_options is Some(v) {
    writer |> @lib.write_varint(82UL);
    writer |> @lib.write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(90UL);
    writer |> @lib.write_message(v)
  }
  match self.query_type {
    RunQueryRequest_QueryType::StructuredQuery(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    RunQueryRequest_QueryType::NotSet => ()
  }
  match self.consistency_selector {
    RunQueryRequest_ConsistencySelector::Transaction(v) => {
      writer |> @lib.write_varint(42UL)
      writer |> @lib.write_bytes(v)
     }
    RunQueryRequest_ConsistencySelector::NewTransaction(v) => {
      writer |> @lib.write_varint(50UL)
      writer |> @lib.write_message(v)
     }
    RunQueryRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.write_varint(58UL)
      writer |> @lib.write_message(v)
     }
    RunQueryRequest_ConsistencySelector::NotSet => ()
  }
}
pub impl ToJson for RunQueryRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.parent != Default::default() {
  json["parent"] = ToJson::to_json(self.parent)
  }
  match self.explain_options {
      Some(v) => json["explainOptions"] = ToJson::to_json(v)
      _ => ()
    }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  match self.query_type {
    NotSet => ()
    StructuredQuery(v) => json["structuredQuery"] = ToJson::to_json(v)
  }
  match self.consistency_selector {
    NotSet => ()
    Transaction(v) => json["transaction"] = ToJson::to_json(v)
    NewTransaction(v) => json["newTransaction"] = ToJson::to_json(v)
    ReadTime(v) => json["readTime"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for RunQueryRequest with fn from_json(json: Json, path: @json.JsonPath) -> RunQueryRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for RunQueryRequest"))
  }
  let message : RunQueryRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("parent", value) => message.parent = @json.from_json(value, path~)
      ("explainOptions", value) => message.explain_options = Some(@json.from_json(value, path~))
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      ("structuredQuery", value) => message.query_type = @json.from_json(value, path~)
      ("transaction", value) => message.consistency_selector = @json.from_json(value, path~)
      ("newTransaction", value) => message.consistency_selector = @json.from_json(value, path~)
      ("readTime", value) => message.consistency_selector = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for RunQueryRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> RunQueryRequest raise {
  let msg : RunQueryRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.async_read_string()
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.explain_options = (reader |> @lib.async_read_message() : ExplainOptions) |> Some
      (11, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.query_type = (reader |> @lib.async_read_message() : StructuredQuery) |> RunQueryRequest_QueryType::StructuredQuery
      (5, _) => msg.consistency_selector = reader |> @lib.async_read_bytes() |> RunQueryRequest_ConsistencySelector::Transaction
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.async_read_message() : TransactionOptions) |> RunQueryRequest_ConsistencySelector::NewTransaction
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> RunQueryRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for RunQueryRequest with fn write(self: RunQueryRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.parent)
  }
  if self.explain_options is Some(v) {
    writer |> @lib.async_write_varint(82UL);
    writer |> @lib.async_write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(90UL);
    writer |> @lib.async_write_message(v)
  }
  match self.query_type {
    RunQueryRequest_QueryType::StructuredQuery(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    RunQueryRequest_QueryType::NotSet => ()
  }
  match self.consistency_selector {
    RunQueryRequest_ConsistencySelector::Transaction(v) => {
      writer |> @lib.async_write_varint(42UL)
      writer |> @lib.async_write_bytes(v)
     }
    RunQueryRequest_ConsistencySelector::NewTransaction(v) => {
      writer |> @lib.async_write_varint(50UL)
      writer |> @lib.async_write_message(v)
     }
    RunQueryRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.async_write_varint(58UL)
      writer |> @lib.async_write_message(v)
     }
    RunQueryRequest_ConsistencySelector::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend RunQueryRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RunQueryRequest with Eq::{not_equal}
pub extend RunQueryRequest with Debug::{to_repr}
pub extend RunQueryRequest with Default::{default}
pub extend RunQueryRequest with @lib.Sized::{size_of}
pub extend RunQueryRequest with @lib.Read::{read, read_with_limit}
pub extend RunQueryRequest with @lib.Write::{write}
pub extend RunQueryRequest with ToJson::{to_json}
pub extend RunQueryRequest with @json.FromJson::{from_json}
pub(all) struct RunQueryResponse {
  mut transaction : Bytes
  mut document : Document?
  mut read_time : @protobuf.Timestamp?
  mut skipped_results : Int
  mut explain_metrics : ExplainMetrics?
  mut continuation_selector : RunQueryResponse_ContinuationSelector
} derive(Eq, Debug)
pub(all) enum RunQueryResponse_ContinuationSelector {
  Done(Bool)
  NotSet
} derive(Eq, Debug)
pub impl Default for RunQueryResponse_ContinuationSelector with fn default() -> RunQueryResponse_ContinuationSelector {
  NotSet
}
pub impl @json.FromJson for RunQueryResponse_ContinuationSelector with fn from_json(json: Json, path: @json.JsonPath) -> RunQueryResponse_ContinuationSelector raise {
  try { RunQueryResponse_ContinuationSelector::Done(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
RunQueryResponse_ContinuationSelector::NotSet
}
pub impl ToJson for RunQueryResponse_ContinuationSelector with fn to_json(self : RunQueryResponse_ContinuationSelector) -> Json {
  match self {
    RunQueryResponse_ContinuationSelector::Done(v) => ToJson::to_json(v)
    RunQueryResponse_ContinuationSelector::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend RunQueryResponse_ContinuationSelector with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RunQueryResponse_ContinuationSelector with Eq::{not_equal}
pub extend RunQueryResponse_ContinuationSelector with Debug::{to_repr}
pub extend RunQueryResponse_ContinuationSelector with Default::{default}
pub extend RunQueryResponse_ContinuationSelector with ToJson::{to_json}
pub extend RunQueryResponse_ContinuationSelector with @json.FromJson::{from_json}
pub impl @lib.Sized for RunQueryResponse with fn size_of(self) {
  let mut size = 0U
  if self.transaction != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.transaction))
  }
  if self.document is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.read_time is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  if self.skipped_results != Default::default() {
    size += @lib.size_of_field(4U, @lib.size_of(self.skipped_results))
  }
  if self.explain_metrics is Some(v) {
    size += @lib.size_of_length_delimited_field(11U, @lib.size_of(v))
  }
  match self.continuation_selector {
    Done(v) => { size += @lib.size_of_field(6U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for RunQueryResponse with fn default() -> RunQueryResponse {
  RunQueryResponse::{
    transaction : Default::default(),
    document : None,
    read_time : None,
    skipped_results : Default::default(),
    explain_metrics : None,
    continuation_selector : RunQueryResponse_ContinuationSelector::NotSet,
  }
}
#alias(new, deprecated)
pub fn RunQueryResponse::RunQueryResponse(transaction : Bytes, document? : Document, read_time? : @protobuf.Timestamp, skipped_results : Int, explain_metrics? : ExplainMetrics, continuation_selector?: RunQueryResponse_ContinuationSelector = RunQueryResponse_ContinuationSelector::NotSet) -> RunQueryResponse {
  RunQueryResponse::{
    transaction,
    document,
    read_time,
    skipped_results,
    explain_metrics,
    continuation_selector,
  }
}
pub impl @lib.Read for RunQueryResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> RunQueryResponse raise {
  let msg : RunQueryResponse = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, _) => msg.transaction = reader |> @lib.read_bytes()
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.document = (reader |> @lib.read_message() : Document) |> Some
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.read_time = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Some
      (4, _) => msg.skipped_results = reader |> @lib.read_int32()
      (11, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.explain_metrics = (reader |> @lib.read_message() : ExplainMetrics) |> Some
      (6, _) => msg.continuation_selector = reader |> @lib.read_bool() |> RunQueryResponse_ContinuationSelector::Done
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for RunQueryResponse with fn write(self: RunQueryResponse, writer : &@lib.Writer) -> Unit raise {
  if self.transaction != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_bytes(self.transaction)
  }
  if self.document is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  if self.read_time is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
  if self.skipped_results != Default::default() {
  writer |> @lib.write_varint(32UL);
  writer |> @lib.write_int32(self.skipped_results)
  }
  if self.explain_metrics is Some(v) {
    writer |> @lib.write_varint(90UL);
    writer |> @lib.write_message(v)
  }
  match self.continuation_selector {
    RunQueryResponse_ContinuationSelector::Done(v) => {
      writer |> @lib.write_varint(48UL)
      writer |> @lib.write_bool(v)
     }
    RunQueryResponse_ContinuationSelector::NotSet => ()
  }
}
pub impl ToJson for RunQueryResponse with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.transaction != Default::default() {
  json["transaction"] = Json(@lib.base64_encode(self.transaction))
  }
  match self.document {
      Some(v) => json["document"] = ToJson::to_json(v)
      _ => ()
    }
  match self.read_time {
      Some(v) => json["readTime"] = ToJson::to_json(v)
      _ => ()
    }
  if self.skipped_results != Default::default() {
  json["skippedResults"] = ToJson::to_json(self.skipped_results)
  }
  match self.explain_metrics {
      Some(v) => json["explainMetrics"] = ToJson::to_json(v)
      _ => ()
    }
  match self.continuation_selector {
    NotSet => ()
    Done(v) => json["done"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for RunQueryResponse with fn from_json(json: Json, path: @json.JsonPath) -> RunQueryResponse raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for RunQueryResponse"))
  }
  let message : RunQueryResponse = Default::default()
  for key, value in obj {
    match (key, value) {
      ("transaction", String(value)) => message.transaction = try @lib.base64_decode(value) catch { _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding")) }
      ("document", value) => message.document = Some(@json.from_json(value, path~))
      ("readTime", value) => message.read_time = Some(@json.from_json(value, path~))
      ("skippedResults", value) => message.skipped_results = @json.from_json(value, path~)
      ("explainMetrics", value) => message.explain_metrics = Some(@json.from_json(value, path~))
      ("done", value) => message.continuation_selector = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for RunQueryResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> RunQueryResponse raise {
  let msg : RunQueryResponse = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, _) => msg.transaction = reader |> @lib.async_read_bytes()
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.document = (reader |> @lib.async_read_message() : Document) |> Some
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.read_time = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Some
      (4, _) => msg.skipped_results = reader |> @lib.async_read_int32()
      (11, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.explain_metrics = (reader |> @lib.async_read_message() : ExplainMetrics) |> Some
      (6, _) => msg.continuation_selector = reader |> @lib.async_read_bool() |> RunQueryResponse_ContinuationSelector::Done
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for RunQueryResponse with fn write(self: RunQueryResponse, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.transaction != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_bytes(self.transaction)
  }
  if self.document is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  if self.read_time is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
  if self.skipped_results != Default::default() {
  writer |> @lib.async_write_varint(32UL);
  writer |> @lib.async_write_int32(self.skipped_results)
  }
  if self.explain_metrics is Some(v) {
    writer |> @lib.async_write_varint(90UL);
    writer |> @lib.async_write_message(v)
  }
  match self.continuation_selector {
    RunQueryResponse_ContinuationSelector::Done(v) => {
      writer |> @lib.async_write_varint(48UL)
      writer |> @lib.async_write_bool(v)
     }
    RunQueryResponse_ContinuationSelector::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend RunQueryResponse with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RunQueryResponse with Eq::{not_equal}
pub extend RunQueryResponse with Debug::{to_repr}
pub extend RunQueryResponse with Default::{default}
pub extend RunQueryResponse with @lib.Sized::{size_of}
pub extend RunQueryResponse with @lib.Read::{read, read_with_limit}
pub extend RunQueryResponse with @lib.Write::{write}
pub extend RunQueryResponse with ToJson::{to_json}
pub extend RunQueryResponse with @json.FromJson::{from_json}
pub(all) struct ExecutePipelineRequest {
  mut database : String
  mut auto_commit_transaction : Bool
  mut request_options : RequestOptions?
  mut pipeline_type : ExecutePipelineRequest_PipelineType
  mut consistency_selector : ExecutePipelineRequest_ConsistencySelector
} derive(Eq, Debug)
pub(all) enum ExecutePipelineRequest_PipelineType {
  StructuredPipeline(StructuredPipeline)
  NotSet
} derive(Eq, Debug)
pub impl Default for ExecutePipelineRequest_PipelineType with fn default() -> ExecutePipelineRequest_PipelineType {
  NotSet
}
pub impl @json.FromJson for ExecutePipelineRequest_PipelineType with fn from_json(json: Json, path: @json.JsonPath) -> ExecutePipelineRequest_PipelineType raise {
  try { ExecutePipelineRequest_PipelineType::StructuredPipeline(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
ExecutePipelineRequest_PipelineType::NotSet
}
pub impl ToJson for ExecutePipelineRequest_PipelineType with fn to_json(self : ExecutePipelineRequest_PipelineType) -> Json {
  match self {
    ExecutePipelineRequest_PipelineType::StructuredPipeline(v) => ToJson::to_json(v)
    ExecutePipelineRequest_PipelineType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend ExecutePipelineRequest_PipelineType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ExecutePipelineRequest_PipelineType with Eq::{not_equal}
pub extend ExecutePipelineRequest_PipelineType with Debug::{to_repr}
pub extend ExecutePipelineRequest_PipelineType with Default::{default}
pub extend ExecutePipelineRequest_PipelineType with ToJson::{to_json}
pub extend ExecutePipelineRequest_PipelineType with @json.FromJson::{from_json}
pub(all) enum ExecutePipelineRequest_ConsistencySelector {
  Transaction(Bytes)
  NewTransaction(TransactionOptions)
  ReadTime(@protobuf.Timestamp)
  NotSet
} derive(Eq, Debug)
pub impl Default for ExecutePipelineRequest_ConsistencySelector with fn default() -> ExecutePipelineRequest_ConsistencySelector {
  NotSet
}
pub impl @json.FromJson for ExecutePipelineRequest_ConsistencySelector with fn from_json(json: Json, path: @json.JsonPath) -> ExecutePipelineRequest_ConsistencySelector raise {
  try { ExecutePipelineRequest_ConsistencySelector::Transaction(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { ExecutePipelineRequest_ConsistencySelector::NewTransaction(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { ExecutePipelineRequest_ConsistencySelector::ReadTime(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
ExecutePipelineRequest_ConsistencySelector::NotSet
}
pub impl ToJson for ExecutePipelineRequest_ConsistencySelector with fn to_json(self : ExecutePipelineRequest_ConsistencySelector) -> Json {
  match self {
    ExecutePipelineRequest_ConsistencySelector::Transaction(v) => ToJson::to_json(v)
    ExecutePipelineRequest_ConsistencySelector::NewTransaction(v) => ToJson::to_json(v)
    ExecutePipelineRequest_ConsistencySelector::ReadTime(v) => ToJson::to_json(v)
    ExecutePipelineRequest_ConsistencySelector::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend ExecutePipelineRequest_ConsistencySelector with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ExecutePipelineRequest_ConsistencySelector with Eq::{not_equal}
pub extend ExecutePipelineRequest_ConsistencySelector with Debug::{to_repr}
pub extend ExecutePipelineRequest_ConsistencySelector with Default::{default}
pub extend ExecutePipelineRequest_ConsistencySelector with ToJson::{to_json}
pub extend ExecutePipelineRequest_ConsistencySelector with @json.FromJson::{from_json}
pub impl @lib.Sized for ExecutePipelineRequest with fn size_of(self) {
  let mut size = 0U
  if self.database != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.database))
  }
  if self.auto_commit_transaction != Default::default() {
    size += @lib.size_of_field(9U, @lib.size_of(self.auto_commit_transaction))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(10U, @lib.size_of(v))
  }
  match self.pipeline_type {
    StructuredPipeline(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    NotSet => ()
  }
  match self.consistency_selector {
    Transaction(v) => { size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v)) }
    NewTransaction(v) => { size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v)) }
    ReadTime(v) => { size += @lib.size_of_length_delimited_field(7U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for ExecutePipelineRequest with fn default() -> ExecutePipelineRequest {
  ExecutePipelineRequest::{
    database : Default::default(),
    auto_commit_transaction : Default::default(),
    request_options : None,
    pipeline_type : ExecutePipelineRequest_PipelineType::NotSet,
    consistency_selector : ExecutePipelineRequest_ConsistencySelector::NotSet,
  }
}
#alias(new, deprecated)
pub fn ExecutePipelineRequest::ExecutePipelineRequest(database : String, auto_commit_transaction : Bool, request_options? : RequestOptions, pipeline_type?: ExecutePipelineRequest_PipelineType = ExecutePipelineRequest_PipelineType::NotSet, consistency_selector?: ExecutePipelineRequest_ConsistencySelector = ExecutePipelineRequest_ConsistencySelector::NotSet) -> ExecutePipelineRequest {
  ExecutePipelineRequest::{
    database,
    auto_commit_transaction,
    request_options,
    pipeline_type,
    consistency_selector,
  }
}
pub impl @lib.Read for ExecutePipelineRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ExecutePipelineRequest raise {
  let msg : ExecutePipelineRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.read_string()
      (9, _) => msg.auto_commit_transaction = reader |> @lib.read_bool()
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.pipeline_type = (reader |> @lib.read_message() : StructuredPipeline) |> ExecutePipelineRequest_PipelineType::StructuredPipeline
      (5, _) => msg.consistency_selector = reader |> @lib.read_bytes() |> ExecutePipelineRequest_ConsistencySelector::Transaction
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.read_message() : TransactionOptions) |> ExecutePipelineRequest_ConsistencySelector::NewTransaction
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.read_message() : @protobuf.Timestamp) |> ExecutePipelineRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ExecutePipelineRequest with fn write(self: ExecutePipelineRequest, writer : &@lib.Writer) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.database)
  }
  if self.auto_commit_transaction != Default::default() {
  writer |> @lib.write_varint(72UL);
  writer |> @lib.write_bool(self.auto_commit_transaction)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(82UL);
    writer |> @lib.write_message(v)
  }
  match self.pipeline_type {
    ExecutePipelineRequest_PipelineType::StructuredPipeline(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    ExecutePipelineRequest_PipelineType::NotSet => ()
  }
  match self.consistency_selector {
    ExecutePipelineRequest_ConsistencySelector::Transaction(v) => {
      writer |> @lib.write_varint(42UL)
      writer |> @lib.write_bytes(v)
     }
    ExecutePipelineRequest_ConsistencySelector::NewTransaction(v) => {
      writer |> @lib.write_varint(50UL)
      writer |> @lib.write_message(v)
     }
    ExecutePipelineRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.write_varint(58UL)
      writer |> @lib.write_message(v)
     }
    ExecutePipelineRequest_ConsistencySelector::NotSet => ()
  }
}
pub impl ToJson for ExecutePipelineRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.database != Default::default() {
  json["database"] = ToJson::to_json(self.database)
  }
  if self.auto_commit_transaction != Default::default() {
  json["autoCommitTransaction"] = ToJson::to_json(self.auto_commit_transaction)
  }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  match self.pipeline_type {
    NotSet => ()
    StructuredPipeline(v) => json["structuredPipeline"] = ToJson::to_json(v)
  }
  match self.consistency_selector {
    NotSet => ()
    Transaction(v) => json["transaction"] = ToJson::to_json(v)
    NewTransaction(v) => json["newTransaction"] = ToJson::to_json(v)
    ReadTime(v) => json["readTime"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for ExecutePipelineRequest with fn from_json(json: Json, path: @json.JsonPath) -> ExecutePipelineRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ExecutePipelineRequest"))
  }
  let message : ExecutePipelineRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("database", value) => message.database = @json.from_json(value, path~)
      ("autoCommitTransaction", value) => message.auto_commit_transaction = @json.from_json(value, path~)
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      ("structuredPipeline", value) => message.pipeline_type = @json.from_json(value, path~)
      ("transaction", value) => message.consistency_selector = @json.from_json(value, path~)
      ("newTransaction", value) => message.consistency_selector = @json.from_json(value, path~)
      ("readTime", value) => message.consistency_selector = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ExecutePipelineRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ExecutePipelineRequest raise {
  let msg : ExecutePipelineRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.async_read_string()
      (9, _) => msg.auto_commit_transaction = reader |> @lib.async_read_bool()
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.pipeline_type = (reader |> @lib.async_read_message() : StructuredPipeline) |> ExecutePipelineRequest_PipelineType::StructuredPipeline
      (5, _) => msg.consistency_selector = reader |> @lib.async_read_bytes() |> ExecutePipelineRequest_ConsistencySelector::Transaction
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.async_read_message() : TransactionOptions) |> ExecutePipelineRequest_ConsistencySelector::NewTransaction
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> ExecutePipelineRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ExecutePipelineRequest with fn write(self: ExecutePipelineRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.database)
  }
  if self.auto_commit_transaction != Default::default() {
  writer |> @lib.async_write_varint(72UL);
  writer |> @lib.async_write_bool(self.auto_commit_transaction)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(82UL);
    writer |> @lib.async_write_message(v)
  }
  match self.pipeline_type {
    ExecutePipelineRequest_PipelineType::StructuredPipeline(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    ExecutePipelineRequest_PipelineType::NotSet => ()
  }
  match self.consistency_selector {
    ExecutePipelineRequest_ConsistencySelector::Transaction(v) => {
      writer |> @lib.async_write_varint(42UL)
      writer |> @lib.async_write_bytes(v)
     }
    ExecutePipelineRequest_ConsistencySelector::NewTransaction(v) => {
      writer |> @lib.async_write_varint(50UL)
      writer |> @lib.async_write_message(v)
     }
    ExecutePipelineRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.async_write_varint(58UL)
      writer |> @lib.async_write_message(v)
     }
    ExecutePipelineRequest_ConsistencySelector::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend ExecutePipelineRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ExecutePipelineRequest with Eq::{not_equal}
pub extend ExecutePipelineRequest with Debug::{to_repr}
pub extend ExecutePipelineRequest with Default::{default}
pub extend ExecutePipelineRequest with @lib.Sized::{size_of}
pub extend ExecutePipelineRequest with @lib.Read::{read, read_with_limit}
pub extend ExecutePipelineRequest with @lib.Write::{write}
pub extend ExecutePipelineRequest with ToJson::{to_json}
pub extend ExecutePipelineRequest with @json.FromJson::{from_json}
pub(all) struct ExecutePipelineResponse {
  mut transaction : Bytes
  mut results : Array[Document]
  mut execution_time : @protobuf.Timestamp?
  mut explain_stats : ExplainStats?
} derive(Eq, Debug)
pub impl @lib.Sized for ExecutePipelineResponse with fn size_of(self) {
  let mut size = 0U
  if self.transaction != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.transaction))
  }
  for s in self.results {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  if self.execution_time is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  if self.explain_stats is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  size
}
pub impl Default for ExecutePipelineResponse with fn default() -> ExecutePipelineResponse {
  ExecutePipelineResponse::{
    transaction : Default::default(),
    results : [],
    execution_time : None,
    explain_stats : None,
  }
}
#alias(new, deprecated)
pub fn ExecutePipelineResponse::ExecutePipelineResponse(transaction : Bytes, results : Array[Document], execution_time? : @protobuf.Timestamp, explain_stats? : ExplainStats) -> ExecutePipelineResponse {
  ExecutePipelineResponse::{
    transaction,
    results,
    execution_time,
    explain_stats,
  }
}
pub impl @lib.Read for ExecutePipelineResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ExecutePipelineResponse raise {
  let msg : ExecutePipelineResponse = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.transaction = reader |> @lib.read_bytes()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.results.push((reader |> @lib.read_message() : Document))
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.execution_time = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Some
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.explain_stats = (reader |> @lib.read_message() : ExplainStats) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ExecutePipelineResponse with fn write(self: ExecutePipelineResponse, writer : &@lib.Writer) -> Unit raise {
  if self.transaction != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_bytes(self.transaction)
  }
  for item in self.results {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
  if self.execution_time is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
  if self.explain_stats is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for ExecutePipelineResponse with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.transaction != Default::default() {
  json["transaction"] = Json(@lib.base64_encode(self.transaction))
  }
  if self.results != Default::default() {
  json["results"] = ToJson::to_json(self.results)
  }
  match self.execution_time {
      Some(v) => json["executionTime"] = ToJson::to_json(v)
      _ => ()
    }
  match self.explain_stats {
      Some(v) => json["explainStats"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for ExecutePipelineResponse with fn from_json(json: Json, path: @json.JsonPath) -> ExecutePipelineResponse raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ExecutePipelineResponse"))
  }
  let message : ExecutePipelineResponse = Default::default()
  for key, value in obj {
    match (key, value) {
      ("transaction", String(value)) => message.transaction = try @lib.base64_decode(value) catch { _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding")) }
      ("results", Array(value)) => message.results = value.map(v => 
@json.from_json(v, path~))
      ("executionTime", value) => message.execution_time = Some(@json.from_json(value, path~))
      ("explainStats", value) => message.explain_stats = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ExecutePipelineResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ExecutePipelineResponse raise {
  let msg : ExecutePipelineResponse = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.transaction = reader |> @lib.async_read_bytes()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.results.push((reader |> @lib.async_read_message() : Document))
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.execution_time = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Some
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.explain_stats = (reader |> @lib.async_read_message() : ExplainStats) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ExecutePipelineResponse with fn write(self: ExecutePipelineResponse, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.transaction != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_bytes(self.transaction)
  }
  for item in self.results {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
  if self.execution_time is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
  if self.explain_stats is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend ExecutePipelineResponse with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ExecutePipelineResponse with Eq::{not_equal}
pub extend ExecutePipelineResponse with Debug::{to_repr}
pub extend ExecutePipelineResponse with Default::{default}
pub extend ExecutePipelineResponse with @lib.Sized::{size_of}
pub extend ExecutePipelineResponse with @lib.Read::{read, read_with_limit}
pub extend ExecutePipelineResponse with @lib.Write::{write}
pub extend ExecutePipelineResponse with ToJson::{to_json}
pub extend ExecutePipelineResponse with @json.FromJson::{from_json}
pub(all) struct RunAggregationQueryRequest {
  mut parent : String
  mut explain_options : ExplainOptions?
  mut request_options : RequestOptions?
  mut query_type : RunAggregationQueryRequest_QueryType
  mut consistency_selector : RunAggregationQueryRequest_ConsistencySelector
} derive(Eq, Debug)
pub(all) enum RunAggregationQueryRequest_QueryType {
  StructuredAggregationQuery(StructuredAggregationQuery)
  NotSet
} derive(Eq, Debug)
pub impl Default for RunAggregationQueryRequest_QueryType with fn default() -> RunAggregationQueryRequest_QueryType {
  NotSet
}
pub impl @json.FromJson for RunAggregationQueryRequest_QueryType with fn from_json(json: Json, path: @json.JsonPath) -> RunAggregationQueryRequest_QueryType raise {
  try { RunAggregationQueryRequest_QueryType::StructuredAggregationQuery(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
RunAggregationQueryRequest_QueryType::NotSet
}
pub impl ToJson for RunAggregationQueryRequest_QueryType with fn to_json(self : RunAggregationQueryRequest_QueryType) -> Json {
  match self {
    RunAggregationQueryRequest_QueryType::StructuredAggregationQuery(v) => ToJson::to_json(v)
    RunAggregationQueryRequest_QueryType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend RunAggregationQueryRequest_QueryType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RunAggregationQueryRequest_QueryType with Eq::{not_equal}
pub extend RunAggregationQueryRequest_QueryType with Debug::{to_repr}
pub extend RunAggregationQueryRequest_QueryType with Default::{default}
pub extend RunAggregationQueryRequest_QueryType with ToJson::{to_json}
pub extend RunAggregationQueryRequest_QueryType with @json.FromJson::{from_json}
pub(all) enum RunAggregationQueryRequest_ConsistencySelector {
  Transaction(Bytes)
  NewTransaction(TransactionOptions)
  ReadTime(@protobuf.Timestamp)
  NotSet
} derive(Eq, Debug)
pub impl Default for RunAggregationQueryRequest_ConsistencySelector with fn default() -> RunAggregationQueryRequest_ConsistencySelector {
  NotSet
}
pub impl @json.FromJson for RunAggregationQueryRequest_ConsistencySelector with fn from_json(json: Json, path: @json.JsonPath) -> RunAggregationQueryRequest_ConsistencySelector raise {
  try { RunAggregationQueryRequest_ConsistencySelector::Transaction(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { RunAggregationQueryRequest_ConsistencySelector::NewTransaction(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { RunAggregationQueryRequest_ConsistencySelector::ReadTime(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
RunAggregationQueryRequest_ConsistencySelector::NotSet
}
pub impl ToJson for RunAggregationQueryRequest_ConsistencySelector with fn to_json(self : RunAggregationQueryRequest_ConsistencySelector) -> Json {
  match self {
    RunAggregationQueryRequest_ConsistencySelector::Transaction(v) => ToJson::to_json(v)
    RunAggregationQueryRequest_ConsistencySelector::NewTransaction(v) => ToJson::to_json(v)
    RunAggregationQueryRequest_ConsistencySelector::ReadTime(v) => ToJson::to_json(v)
    RunAggregationQueryRequest_ConsistencySelector::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend RunAggregationQueryRequest_ConsistencySelector with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RunAggregationQueryRequest_ConsistencySelector with Eq::{not_equal}
pub extend RunAggregationQueryRequest_ConsistencySelector with Debug::{to_repr}
pub extend RunAggregationQueryRequest_ConsistencySelector with Default::{default}
pub extend RunAggregationQueryRequest_ConsistencySelector with ToJson::{to_json}
pub extend RunAggregationQueryRequest_ConsistencySelector with @json.FromJson::{from_json}
pub impl @lib.Sized for RunAggregationQueryRequest with fn size_of(self) {
  let mut size = 0U
  if self.parent != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.parent))
  }
  if self.explain_options is Some(v) {
    size += @lib.size_of_length_delimited_field(8U, @lib.size_of(v))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(9U, @lib.size_of(v))
  }
  match self.query_type {
    StructuredAggregationQuery(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    NotSet => ()
  }
  match self.consistency_selector {
    Transaction(v) => { size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v)) }
    NewTransaction(v) => { size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v)) }
    ReadTime(v) => { size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for RunAggregationQueryRequest with fn default() -> RunAggregationQueryRequest {
  RunAggregationQueryRequest::{
    parent : Default::default(),
    explain_options : None,
    request_options : None,
    query_type : RunAggregationQueryRequest_QueryType::NotSet,
    consistency_selector : RunAggregationQueryRequest_ConsistencySelector::NotSet,
  }
}
#alias(new, deprecated)
pub fn RunAggregationQueryRequest::RunAggregationQueryRequest(parent : String, explain_options? : ExplainOptions, request_options? : RequestOptions, query_type?: RunAggregationQueryRequest_QueryType = RunAggregationQueryRequest_QueryType::NotSet, consistency_selector?: RunAggregationQueryRequest_ConsistencySelector = RunAggregationQueryRequest_ConsistencySelector::NotSet) -> RunAggregationQueryRequest {
  RunAggregationQueryRequest::{
    parent,
    explain_options,
    request_options,
    query_type,
    consistency_selector,
  }
}
pub impl @lib.Read for RunAggregationQueryRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> RunAggregationQueryRequest raise {
  let msg : RunAggregationQueryRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.read_string()
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.explain_options = (reader |> @lib.read_message() : ExplainOptions) |> Some
      (9, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.query_type = (reader |> @lib.read_message() : StructuredAggregationQuery) |> RunAggregationQueryRequest_QueryType::StructuredAggregationQuery
      (4, _) => msg.consistency_selector = reader |> @lib.read_bytes() |> RunAggregationQueryRequest_ConsistencySelector::Transaction
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.read_message() : TransactionOptions) |> RunAggregationQueryRequest_ConsistencySelector::NewTransaction
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.read_message() : @protobuf.Timestamp) |> RunAggregationQueryRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for RunAggregationQueryRequest with fn write(self: RunAggregationQueryRequest, writer : &@lib.Writer) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.parent)
  }
  if self.explain_options is Some(v) {
    writer |> @lib.write_varint(66UL);
    writer |> @lib.write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(74UL);
    writer |> @lib.write_message(v)
  }
  match self.query_type {
    RunAggregationQueryRequest_QueryType::StructuredAggregationQuery(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    RunAggregationQueryRequest_QueryType::NotSet => ()
  }
  match self.consistency_selector {
    RunAggregationQueryRequest_ConsistencySelector::Transaction(v) => {
      writer |> @lib.write_varint(34UL)
      writer |> @lib.write_bytes(v)
     }
    RunAggregationQueryRequest_ConsistencySelector::NewTransaction(v) => {
      writer |> @lib.write_varint(42UL)
      writer |> @lib.write_message(v)
     }
    RunAggregationQueryRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.write_varint(50UL)
      writer |> @lib.write_message(v)
     }
    RunAggregationQueryRequest_ConsistencySelector::NotSet => ()
  }
}
pub impl ToJson for RunAggregationQueryRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.parent != Default::default() {
  json["parent"] = ToJson::to_json(self.parent)
  }
  match self.explain_options {
      Some(v) => json["explainOptions"] = ToJson::to_json(v)
      _ => ()
    }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  match self.query_type {
    NotSet => ()
    StructuredAggregationQuery(v) => json["structuredAggregationQuery"] = ToJson::to_json(v)
  }
  match self.consistency_selector {
    NotSet => ()
    Transaction(v) => json["transaction"] = ToJson::to_json(v)
    NewTransaction(v) => json["newTransaction"] = ToJson::to_json(v)
    ReadTime(v) => json["readTime"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for RunAggregationQueryRequest with fn from_json(json: Json, path: @json.JsonPath) -> RunAggregationQueryRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for RunAggregationQueryRequest"))
  }
  let message : RunAggregationQueryRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("parent", value) => message.parent = @json.from_json(value, path~)
      ("explainOptions", value) => message.explain_options = Some(@json.from_json(value, path~))
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      ("structuredAggregationQuery", value) => message.query_type = @json.from_json(value, path~)
      ("transaction", value) => message.consistency_selector = @json.from_json(value, path~)
      ("newTransaction", value) => message.consistency_selector = @json.from_json(value, path~)
      ("readTime", value) => message.consistency_selector = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for RunAggregationQueryRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> RunAggregationQueryRequest raise {
  let msg : RunAggregationQueryRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.async_read_string()
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.explain_options = (reader |> @lib.async_read_message() : ExplainOptions) |> Some
      (9, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.query_type = (reader |> @lib.async_read_message() : StructuredAggregationQuery) |> RunAggregationQueryRequest_QueryType::StructuredAggregationQuery
      (4, _) => msg.consistency_selector = reader |> @lib.async_read_bytes() |> RunAggregationQueryRequest_ConsistencySelector::Transaction
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.async_read_message() : TransactionOptions) |> RunAggregationQueryRequest_ConsistencySelector::NewTransaction
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> RunAggregationQueryRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for RunAggregationQueryRequest with fn write(self: RunAggregationQueryRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.parent)
  }
  if self.explain_options is Some(v) {
    writer |> @lib.async_write_varint(66UL);
    writer |> @lib.async_write_message(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(74UL);
    writer |> @lib.async_write_message(v)
  }
  match self.query_type {
    RunAggregationQueryRequest_QueryType::StructuredAggregationQuery(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    RunAggregationQueryRequest_QueryType::NotSet => ()
  }
  match self.consistency_selector {
    RunAggregationQueryRequest_ConsistencySelector::Transaction(v) => {
      writer |> @lib.async_write_varint(34UL)
      writer |> @lib.async_write_bytes(v)
     }
    RunAggregationQueryRequest_ConsistencySelector::NewTransaction(v) => {
      writer |> @lib.async_write_varint(42UL)
      writer |> @lib.async_write_message(v)
     }
    RunAggregationQueryRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.async_write_varint(50UL)
      writer |> @lib.async_write_message(v)
     }
    RunAggregationQueryRequest_ConsistencySelector::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend RunAggregationQueryRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RunAggregationQueryRequest with Eq::{not_equal}
pub extend RunAggregationQueryRequest with Debug::{to_repr}
pub extend RunAggregationQueryRequest with Default::{default}
pub extend RunAggregationQueryRequest with @lib.Sized::{size_of}
pub extend RunAggregationQueryRequest with @lib.Read::{read, read_with_limit}
pub extend RunAggregationQueryRequest with @lib.Write::{write}
pub extend RunAggregationQueryRequest with ToJson::{to_json}
pub extend RunAggregationQueryRequest with @json.FromJson::{from_json}
pub(all) struct RunAggregationQueryResponse {
  mut result : AggregationResult?
  mut transaction : Bytes
  mut read_time : @protobuf.Timestamp?
  mut explain_metrics : ExplainMetrics?
} derive(Eq, Debug)
pub impl @lib.Sized for RunAggregationQueryResponse with fn size_of(self) {
  let mut size = 0U
  if self.result is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.transaction != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.transaction))
  }
  if self.read_time is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  if self.explain_metrics is Some(v) {
    size += @lib.size_of_length_delimited_field(10U, @lib.size_of(v))
  }
  size
}
pub impl Default for RunAggregationQueryResponse with fn default() -> RunAggregationQueryResponse {
  RunAggregationQueryResponse::{
    result : None,
    transaction : Default::default(),
    read_time : None,
    explain_metrics : None,
  }
}
#alias(new, deprecated)
pub fn RunAggregationQueryResponse::RunAggregationQueryResponse(result? : AggregationResult, transaction : Bytes, read_time? : @protobuf.Timestamp, explain_metrics? : ExplainMetrics) -> RunAggregationQueryResponse {
  RunAggregationQueryResponse::{
    result,
    transaction,
    read_time,
    explain_metrics,
  }
}
pub impl @lib.Read for RunAggregationQueryResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> RunAggregationQueryResponse raise {
  let msg : RunAggregationQueryResponse = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.result = (reader |> @lib.read_message() : AggregationResult) |> Some
      (2, _) => msg.transaction = reader |> @lib.read_bytes()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.read_time = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Some
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.explain_metrics = (reader |> @lib.read_message() : ExplainMetrics) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for RunAggregationQueryResponse with fn write(self: RunAggregationQueryResponse, writer : &@lib.Writer) -> Unit raise {
  if self.result is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  if self.transaction != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_bytes(self.transaction)
  }
  if self.read_time is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
  if self.explain_metrics is Some(v) {
    writer |> @lib.write_varint(82UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for RunAggregationQueryResponse with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.result {
      Some(v) => json["result"] = ToJson::to_json(v)
      _ => ()
    }
  if self.transaction != Default::default() {
  json["transaction"] = Json(@lib.base64_encode(self.transaction))
  }
  match self.read_time {
      Some(v) => json["readTime"] = ToJson::to_json(v)
      _ => ()
    }
  match self.explain_metrics {
      Some(v) => json["explainMetrics"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for RunAggregationQueryResponse with fn from_json(json: Json, path: @json.JsonPath) -> RunAggregationQueryResponse raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for RunAggregationQueryResponse"))
  }
  let message : RunAggregationQueryResponse = Default::default()
  for key, value in obj {
    match (key, value) {
      ("result", value) => message.result = Some(@json.from_json(value, path~))
      ("transaction", String(value)) => message.transaction = try @lib.base64_decode(value) catch { _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding")) }
      ("readTime", value) => message.read_time = Some(@json.from_json(value, path~))
      ("explainMetrics", value) => message.explain_metrics = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for RunAggregationQueryResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> RunAggregationQueryResponse raise {
  let msg : RunAggregationQueryResponse = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.result = (reader |> @lib.async_read_message() : AggregationResult) |> Some
      (2, _) => msg.transaction = reader |> @lib.async_read_bytes()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.read_time = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Some
      (10, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.explain_metrics = (reader |> @lib.async_read_message() : ExplainMetrics) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for RunAggregationQueryResponse with fn write(self: RunAggregationQueryResponse, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.result is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  if self.transaction != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_bytes(self.transaction)
  }
  if self.read_time is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
  if self.explain_metrics is Some(v) {
    writer |> @lib.async_write_varint(82UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend RunAggregationQueryResponse with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend RunAggregationQueryResponse with Eq::{not_equal}
pub extend RunAggregationQueryResponse with Debug::{to_repr}
pub extend RunAggregationQueryResponse with Default::{default}
pub extend RunAggregationQueryResponse with @lib.Sized::{size_of}
pub extend RunAggregationQueryResponse with @lib.Read::{read, read_with_limit}
pub extend RunAggregationQueryResponse with @lib.Write::{write}
pub extend RunAggregationQueryResponse with ToJson::{to_json}
pub extend RunAggregationQueryResponse with @json.FromJson::{from_json}
pub(all) struct PartitionQueryRequest {
  mut parent : String
  mut partition_count : Int64
  mut page_token : String
  mut page_size : Int
  mut request_options : RequestOptions?
  mut query_type : PartitionQueryRequest_QueryType
  mut consistency_selector : PartitionQueryRequest_ConsistencySelector
} derive(Eq, Debug)
pub(all) enum PartitionQueryRequest_QueryType {
  StructuredQuery(StructuredQuery)
  NotSet
} derive(Eq, Debug)
pub impl Default for PartitionQueryRequest_QueryType with fn default() -> PartitionQueryRequest_QueryType {
  NotSet
}
pub impl @json.FromJson for PartitionQueryRequest_QueryType with fn from_json(json: Json, path: @json.JsonPath) -> PartitionQueryRequest_QueryType raise {
  try { PartitionQueryRequest_QueryType::StructuredQuery(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
PartitionQueryRequest_QueryType::NotSet
}
pub impl ToJson for PartitionQueryRequest_QueryType with fn to_json(self : PartitionQueryRequest_QueryType) -> Json {
  match self {
    PartitionQueryRequest_QueryType::StructuredQuery(v) => ToJson::to_json(v)
    PartitionQueryRequest_QueryType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend PartitionQueryRequest_QueryType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend PartitionQueryRequest_QueryType with Eq::{not_equal}
pub extend PartitionQueryRequest_QueryType with Debug::{to_repr}
pub extend PartitionQueryRequest_QueryType with Default::{default}
pub extend PartitionQueryRequest_QueryType with ToJson::{to_json}
pub extend PartitionQueryRequest_QueryType with @json.FromJson::{from_json}
pub(all) enum PartitionQueryRequest_ConsistencySelector {
  ReadTime(@protobuf.Timestamp)
  NotSet
} derive(Eq, Debug)
pub impl Default for PartitionQueryRequest_ConsistencySelector with fn default() -> PartitionQueryRequest_ConsistencySelector {
  NotSet
}
pub impl @json.FromJson for PartitionQueryRequest_ConsistencySelector with fn from_json(json: Json, path: @json.JsonPath) -> PartitionQueryRequest_ConsistencySelector raise {
  try { PartitionQueryRequest_ConsistencySelector::ReadTime(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
PartitionQueryRequest_ConsistencySelector::NotSet
}
pub impl ToJson for PartitionQueryRequest_ConsistencySelector with fn to_json(self : PartitionQueryRequest_ConsistencySelector) -> Json {
  match self {
    PartitionQueryRequest_ConsistencySelector::ReadTime(v) => ToJson::to_json(v)
    PartitionQueryRequest_ConsistencySelector::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend PartitionQueryRequest_ConsistencySelector with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend PartitionQueryRequest_ConsistencySelector with Eq::{not_equal}
pub extend PartitionQueryRequest_ConsistencySelector with Debug::{to_repr}
pub extend PartitionQueryRequest_ConsistencySelector with Default::{default}
pub extend PartitionQueryRequest_ConsistencySelector with ToJson::{to_json}
pub extend PartitionQueryRequest_ConsistencySelector with @json.FromJson::{from_json}
pub impl @lib.Sized for PartitionQueryRequest with fn size_of(self) {
  let mut size = 0U
  if self.parent != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.parent))
  }
  if self.partition_count != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.partition_count))
  }
  if self.page_token != Default::default() {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(self.page_token))
  }
  if self.page_size != Default::default() {
    size += @lib.size_of_field(5U, @lib.size_of(self.page_size))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(7U, @lib.size_of(v))
  }
  match self.query_type {
    StructuredQuery(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    NotSet => ()
  }
  match self.consistency_selector {
    ReadTime(v) => { size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for PartitionQueryRequest with fn default() -> PartitionQueryRequest {
  PartitionQueryRequest::{
    parent : Default::default(),
    partition_count : Default::default(),
    page_token : Default::default(),
    page_size : Default::default(),
    request_options : None,
    query_type : PartitionQueryRequest_QueryType::NotSet,
    consistency_selector : PartitionQueryRequest_ConsistencySelector::NotSet,
  }
}
#alias(new, deprecated)
pub fn PartitionQueryRequest::PartitionQueryRequest(parent : String, partition_count : Int64, page_token : String, page_size : Int, request_options? : RequestOptions, query_type?: PartitionQueryRequest_QueryType = PartitionQueryRequest_QueryType::NotSet, consistency_selector?: PartitionQueryRequest_ConsistencySelector = PartitionQueryRequest_ConsistencySelector::NotSet) -> PartitionQueryRequest {
  PartitionQueryRequest::{
    parent,
    partition_count,
    page_token,
    page_size,
    request_options,
    query_type,
    consistency_selector,
  }
}
pub impl @lib.Read for PartitionQueryRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> PartitionQueryRequest raise {
  let msg : PartitionQueryRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.read_string()
      (3, _) => msg.partition_count = reader |> @lib.read_int64()
      (4, _) => msg.page_token = reader |> @lib.read_string()
      (5, _) => msg.page_size = reader |> @lib.read_int32()
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.query_type = (reader |> @lib.read_message() : StructuredQuery) |> PartitionQueryRequest_QueryType::StructuredQuery
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.read_message() : @protobuf.Timestamp) |> PartitionQueryRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for PartitionQueryRequest with fn write(self: PartitionQueryRequest, writer : &@lib.Writer) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.parent)
  }
  if self.partition_count != Default::default() {
  writer |> @lib.write_varint(24UL);
  writer |> @lib.write_int64(self.partition_count)
  }
  if self.page_token != Default::default() {
  writer |> @lib.write_varint(34UL);
  writer |> @lib.write_string(self.page_token)
  }
  if self.page_size != Default::default() {
  writer |> @lib.write_varint(40UL);
  writer |> @lib.write_int32(self.page_size)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(58UL);
    writer |> @lib.write_message(v)
  }
  match self.query_type {
    PartitionQueryRequest_QueryType::StructuredQuery(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    PartitionQueryRequest_QueryType::NotSet => ()
  }
  match self.consistency_selector {
    PartitionQueryRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.write_varint(50UL)
      writer |> @lib.write_message(v)
     }
    PartitionQueryRequest_ConsistencySelector::NotSet => ()
  }
}
pub impl ToJson for PartitionQueryRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.parent != Default::default() {
  json["parent"] = ToJson::to_json(self.parent)
  }
  if self.partition_count != Default::default() {
  json["partitionCount"] = ToJson::to_json(self.partition_count)
  }
  if self.page_token != Default::default() {
  json["pageToken"] = ToJson::to_json(self.page_token)
  }
  if self.page_size != Default::default() {
  json["pageSize"] = ToJson::to_json(self.page_size)
  }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  match self.query_type {
    NotSet => ()
    StructuredQuery(v) => json["structuredQuery"] = ToJson::to_json(v)
  }
  match self.consistency_selector {
    NotSet => ()
    ReadTime(v) => json["readTime"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for PartitionQueryRequest with fn from_json(json: Json, path: @json.JsonPath) -> PartitionQueryRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for PartitionQueryRequest"))
  }
  let message : PartitionQueryRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("parent", value) => message.parent = @json.from_json(value, path~)
      ("partitionCount", value) => message.partition_count = @json.from_json(value, path~)
      ("pageToken", value) => message.page_token = @json.from_json(value, path~)
      ("pageSize", value) => message.page_size = @json.from_json(value, path~)
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      ("structuredQuery", value) => message.query_type = @json.from_json(value, path~)
      ("readTime", value) => message.consistency_selector = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for PartitionQueryRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> PartitionQueryRequest raise {
  let msg : PartitionQueryRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.async_read_string()
      (3, _) => msg.partition_count = reader |> @lib.async_read_int64()
      (4, _) => msg.page_token = reader |> @lib.async_read_string()
      (5, _) => msg.page_size = reader |> @lib.async_read_int32()
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.query_type = (reader |> @lib.async_read_message() : StructuredQuery) |> PartitionQueryRequest_QueryType::StructuredQuery
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> PartitionQueryRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for PartitionQueryRequest with fn write(self: PartitionQueryRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.parent)
  }
  if self.partition_count != Default::default() {
  writer |> @lib.async_write_varint(24UL);
  writer |> @lib.async_write_int64(self.partition_count)
  }
  if self.page_token != Default::default() {
  writer |> @lib.async_write_varint(34UL);
  writer |> @lib.async_write_string(self.page_token)
  }
  if self.page_size != Default::default() {
  writer |> @lib.async_write_varint(40UL);
  writer |> @lib.async_write_int32(self.page_size)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(58UL);
    writer |> @lib.async_write_message(v)
  }
  match self.query_type {
    PartitionQueryRequest_QueryType::StructuredQuery(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    PartitionQueryRequest_QueryType::NotSet => ()
  }
  match self.consistency_selector {
    PartitionQueryRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.async_write_varint(50UL)
      writer |> @lib.async_write_message(v)
     }
    PartitionQueryRequest_ConsistencySelector::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend PartitionQueryRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend PartitionQueryRequest with Eq::{not_equal}
pub extend PartitionQueryRequest with Debug::{to_repr}
pub extend PartitionQueryRequest with Default::{default}
pub extend PartitionQueryRequest with @lib.Sized::{size_of}
pub extend PartitionQueryRequest with @lib.Read::{read, read_with_limit}
pub extend PartitionQueryRequest with @lib.Write::{write}
pub extend PartitionQueryRequest with ToJson::{to_json}
pub extend PartitionQueryRequest with @json.FromJson::{from_json}
pub(all) struct PartitionQueryResponse {
  mut partitions : Array[Cursor]
  mut next_page_token : String
} derive(Eq, Debug)
pub impl @lib.Sized for PartitionQueryResponse with fn size_of(self) {
  let mut size = 0U
  for s in self.partitions {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  if self.next_page_token != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.next_page_token))
  }
  size
}
pub impl Default for PartitionQueryResponse with fn default() -> PartitionQueryResponse {
  PartitionQueryResponse::{
    partitions : [],
    next_page_token : Default::default(),
  }
}
#alias(new, deprecated)
pub fn PartitionQueryResponse::PartitionQueryResponse(partitions : Array[Cursor], next_page_token : String) -> PartitionQueryResponse {
  PartitionQueryResponse::{
    partitions,
    next_page_token,
  }
}
pub impl @lib.Read for PartitionQueryResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> PartitionQueryResponse raise {
  let msg : PartitionQueryResponse = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.partitions.push((reader |> @lib.read_message() : Cursor))
      (2, _) => msg.next_page_token = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for PartitionQueryResponse with fn write(self: PartitionQueryResponse, writer : &@lib.Writer) -> Unit raise {
  for item in self.partitions {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
  if self.next_page_token != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.next_page_token)
  }
}
pub impl ToJson for PartitionQueryResponse with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.partitions != Default::default() {
  json["partitions"] = ToJson::to_json(self.partitions)
  }
  if self.next_page_token != Default::default() {
  json["nextPageToken"] = ToJson::to_json(self.next_page_token)
  }
  Json::object(json)
}
pub impl @json.FromJson for PartitionQueryResponse with fn from_json(json: Json, path: @json.JsonPath) -> PartitionQueryResponse raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for PartitionQueryResponse"))
  }
  let message : PartitionQueryResponse = Default::default()
  for key, value in obj {
    match (key, value) {
      ("partitions", Array(value)) => message.partitions = value.map(v => 
@json.from_json(v, path~))
      ("nextPageToken", value) => message.next_page_token = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for PartitionQueryResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> PartitionQueryResponse raise {
  let msg : PartitionQueryResponse = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.partitions.push((reader |> @lib.async_read_message() : Cursor))
      (2, _) => msg.next_page_token = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for PartitionQueryResponse with fn write(self: PartitionQueryResponse, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.partitions {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
  if self.next_page_token != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.next_page_token)
  }
}
#deprecated("Use `==` instead")
pub extend PartitionQueryResponse with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend PartitionQueryResponse with Eq::{not_equal}
pub extend PartitionQueryResponse with Debug::{to_repr}
pub extend PartitionQueryResponse with Default::{default}
pub extend PartitionQueryResponse with @lib.Sized::{size_of}
pub extend PartitionQueryResponse with @lib.Read::{read, read_with_limit}
pub extend PartitionQueryResponse with @lib.Write::{write}
pub extend PartitionQueryResponse with ToJson::{to_json}
pub extend PartitionQueryResponse with @json.FromJson::{from_json}
pub(all) struct WriteRequest_LabelsEntry {
  mut key : String
  mut value : String
} derive(Eq, Debug)
pub impl @lib.Sized for WriteRequest_LabelsEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  if self.value != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  }
  size
}
pub impl Default for WriteRequest_LabelsEntry with fn default() -> WriteRequest_LabelsEntry {
  WriteRequest_LabelsEntry::{
    key : Default::default(),
    value : Default::default(),
  }
}
#alias(new, deprecated)
pub fn WriteRequest_LabelsEntry::WriteRequest_LabelsEntry(key : String, value : String) -> WriteRequest_LabelsEntry {
  WriteRequest_LabelsEntry::{
    key,
    value,
  }
}
pub impl @lib.Read for WriteRequest_LabelsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> WriteRequest_LabelsEntry raise {
  let msg : WriteRequest_LabelsEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, _) => msg.value = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for WriteRequest_LabelsEntry with fn write(self: WriteRequest_LabelsEntry, writer : &@lib.Writer) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.value)
  }
}
pub impl ToJson for WriteRequest_LabelsEntry with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.key != Default::default() {
  json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
  json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}
pub impl @json.FromJson for WriteRequest_LabelsEntry with fn from_json(json: Json, path: @json.JsonPath) -> WriteRequest_LabelsEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for WriteRequest_LabelsEntry"))
  }
  let message : WriteRequest_LabelsEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for WriteRequest_LabelsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> WriteRequest_LabelsEntry raise {
  let msg : WriteRequest_LabelsEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, _) => msg.value = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for WriteRequest_LabelsEntry with fn write(self: WriteRequest_LabelsEntry, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.value)
  }
}
#deprecated("Use `==` instead")
pub extend WriteRequest_LabelsEntry with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend WriteRequest_LabelsEntry with Eq::{not_equal}
pub extend WriteRequest_LabelsEntry with Debug::{to_repr}
pub extend WriteRequest_LabelsEntry with Default::{default}
pub extend WriteRequest_LabelsEntry with @lib.Sized::{size_of}
pub extend WriteRequest_LabelsEntry with @lib.Read::{read, read_with_limit}
pub extend WriteRequest_LabelsEntry with @lib.Write::{write}
pub extend WriteRequest_LabelsEntry with ToJson::{to_json}
pub extend WriteRequest_LabelsEntry with @json.FromJson::{from_json}
pub(all) struct WriteRequest {
  mut database : String
  mut stream_id : String
  mut writes : Array[Write]
  mut stream_token : Bytes
  mut labels : Map[String, String]
  mut request_options : RequestOptions?
} derive(Eq, Debug)
pub impl @lib.Sized for WriteRequest with fn size_of(self) {
  let mut size = 0U
  if self.database != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.database))
  }
  if self.stream_id != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.stream_id))
  }
  for s in self.writes {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(s))
  }
  if self.stream_token != Default::default() {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(self.stream_token))
  }
  for k, v in self.labels {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(5U, key_size + value_size)
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v))
  }
  size
}
pub impl Default for WriteRequest with fn default() -> WriteRequest {
  WriteRequest::{
    database : Default::default(),
    stream_id : Default::default(),
    writes : [],
    stream_token : Default::default(),
    labels : {},
    request_options : None,
  }
}
#alias(new, deprecated)
pub fn WriteRequest::WriteRequest(database : String, stream_id : String, writes : Array[Write], stream_token : Bytes, labels : Map[String, String], request_options? : RequestOptions) -> WriteRequest {
  WriteRequest::{
    database,
    stream_id,
    writes,
    stream_token,
    labels,
    request_options,
  }
}
pub impl @lib.Read for WriteRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> WriteRequest raise {
  let msg : WriteRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.read_string()
      (2, _) => msg.stream_id = reader |> @lib.read_string()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.writes.push((reader |> @lib.read_message() : Write))
      (4, _) => msg.stream_token = reader |> @lib.read_bytes()
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.read_message() : WriteRequest_LabelsEntry); msg.labels[key] = value }
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for WriteRequest with fn write(self: WriteRequest, writer : &@lib.Writer) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.database)
  }
  if self.stream_id != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.stream_id)
  }
  for item in self.writes {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_message(item)
  }
  if self.stream_token != Default::default() {
  writer |> @lib.write_varint(34UL);
  writer |> @lib.write_bytes(self.stream_token)
  }
  let keys = self.labels.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.labels.get(k).unwrap()
    writer |> @lib.write_varint(42UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_string(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(50UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for WriteRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.database != Default::default() {
  json["database"] = ToJson::to_json(self.database)
  }
  if self.stream_id != Default::default() {
  json["streamId"] = ToJson::to_json(self.stream_id)
  }
  if self.writes != Default::default() {
  json["writes"] = ToJson::to_json(self.writes)
  }
  if self.stream_token != Default::default() {
  json["streamToken"] = Json(@lib.base64_encode(self.stream_token))
  }
  if self.labels != Default::default() {
  json["labels"] = ToJson::to_json(self.labels)
  }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for WriteRequest with fn from_json(json: Json, path: @json.JsonPath) -> WriteRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for WriteRequest"))
  }
  let message : WriteRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("database", value) => message.database = @json.from_json(value, path~)
      ("streamId", value) => message.stream_id = @json.from_json(value, path~)
      ("writes", Array(value)) => message.writes = value.map(v => 
@json.from_json(v, path~))
      ("streamToken", String(value)) => message.stream_token = try @lib.base64_decode(value) catch { _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding")) }
      ("labels", _) => message.labels = @json.from_json(value, path~)
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for WriteRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> WriteRequest raise {
  let msg : WriteRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.async_read_string()
      (2, _) => msg.stream_id = reader |> @lib.async_read_string()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.writes.push((reader |> @lib.async_read_message() : Write))
      (4, _) => msg.stream_token = reader |> @lib.async_read_bytes()
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.async_read_message() : WriteRequest_LabelsEntry); msg.labels[key] = value }
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for WriteRequest with fn write(self: WriteRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.database)
  }
  if self.stream_id != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.stream_id)
  }
  for item in self.writes {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_message(item)
  }
  if self.stream_token != Default::default() {
  writer |> @lib.async_write_varint(34UL);
  writer |> @lib.async_write_bytes(self.stream_token)
  }
  let keys = self.labels.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.labels.get(k).unwrap()
    writer |> @lib.async_write_varint(42UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_string(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(50UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend WriteRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend WriteRequest with Eq::{not_equal}
pub extend WriteRequest with Debug::{to_repr}
pub extend WriteRequest with Default::{default}
pub extend WriteRequest with @lib.Sized::{size_of}
pub extend WriteRequest with @lib.Read::{read, read_with_limit}
pub extend WriteRequest with @lib.Write::{write}
pub extend WriteRequest with ToJson::{to_json}
pub extend WriteRequest with @json.FromJson::{from_json}
pub(all) struct WriteResponse {
  mut stream_id : String
  mut stream_token : Bytes
  mut write_results : Array[WriteResult]
  mut commit_time : @protobuf.Timestamp?
} derive(Eq, Debug)
pub impl @lib.Sized for WriteResponse with fn size_of(self) {
  let mut size = 0U
  if self.stream_id != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.stream_id))
  }
  if self.stream_token != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.stream_token))
  }
  for s in self.write_results {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(s))
  }
  if self.commit_time is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  size
}
pub impl Default for WriteResponse with fn default() -> WriteResponse {
  WriteResponse::{
    stream_id : Default::default(),
    stream_token : Default::default(),
    write_results : [],
    commit_time : None,
  }
}
#alias(new, deprecated)
pub fn WriteResponse::WriteResponse(stream_id : String, stream_token : Bytes, write_results : Array[WriteResult], commit_time? : @protobuf.Timestamp) -> WriteResponse {
  WriteResponse::{
    stream_id,
    stream_token,
    write_results,
    commit_time,
  }
}
pub impl @lib.Read for WriteResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> WriteResponse raise {
  let msg : WriteResponse = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.stream_id = reader |> @lib.read_string()
      (2, _) => msg.stream_token = reader |> @lib.read_bytes()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.write_results.push((reader |> @lib.read_message() : WriteResult))
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.commit_time = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for WriteResponse with fn write(self: WriteResponse, writer : &@lib.Writer) -> Unit raise {
  if self.stream_id != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.stream_id)
  }
  if self.stream_token != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_bytes(self.stream_token)
  }
  for item in self.write_results {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_message(item)
  }
  if self.commit_time is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for WriteResponse with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.stream_id != Default::default() {
  json["streamId"] = ToJson::to_json(self.stream_id)
  }
  if self.stream_token != Default::default() {
  json["streamToken"] = Json(@lib.base64_encode(self.stream_token))
  }
  if self.write_results != Default::default() {
  json["writeResults"] = ToJson::to_json(self.write_results)
  }
  match self.commit_time {
      Some(v) => json["commitTime"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for WriteResponse with fn from_json(json: Json, path: @json.JsonPath) -> WriteResponse raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for WriteResponse"))
  }
  let message : WriteResponse = Default::default()
  for key, value in obj {
    match (key, value) {
      ("streamId", value) => message.stream_id = @json.from_json(value, path~)
      ("streamToken", String(value)) => message.stream_token = try @lib.base64_decode(value) catch { _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding")) }
      ("writeResults", Array(value)) => message.write_results = value.map(v => 
@json.from_json(v, path~))
      ("commitTime", value) => message.commit_time = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for WriteResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> WriteResponse raise {
  let msg : WriteResponse = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.stream_id = reader |> @lib.async_read_string()
      (2, _) => msg.stream_token = reader |> @lib.async_read_bytes()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.write_results.push((reader |> @lib.async_read_message() : WriteResult))
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.commit_time = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for WriteResponse with fn write(self: WriteResponse, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.stream_id != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.stream_id)
  }
  if self.stream_token != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_bytes(self.stream_token)
  }
  for item in self.write_results {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_message(item)
  }
  if self.commit_time is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend WriteResponse with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend WriteResponse with Eq::{not_equal}
pub extend WriteResponse with Debug::{to_repr}
pub extend WriteResponse with Default::{default}
pub extend WriteResponse with @lib.Sized::{size_of}
pub extend WriteResponse with @lib.Read::{read, read_with_limit}
pub extend WriteResponse with @lib.Write::{write}
pub extend WriteResponse with ToJson::{to_json}
pub extend WriteResponse with @json.FromJson::{from_json}
pub(all) struct ListenRequest_LabelsEntry {
  mut key : String
  mut value : String
} derive(Eq, Debug)
pub impl @lib.Sized for ListenRequest_LabelsEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  if self.value != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  }
  size
}
pub impl Default for ListenRequest_LabelsEntry with fn default() -> ListenRequest_LabelsEntry {
  ListenRequest_LabelsEntry::{
    key : Default::default(),
    value : Default::default(),
  }
}
#alias(new, deprecated)
pub fn ListenRequest_LabelsEntry::ListenRequest_LabelsEntry(key : String, value : String) -> ListenRequest_LabelsEntry {
  ListenRequest_LabelsEntry::{
    key,
    value,
  }
}
pub impl @lib.Read for ListenRequest_LabelsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ListenRequest_LabelsEntry raise {
  let msg : ListenRequest_LabelsEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, _) => msg.value = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ListenRequest_LabelsEntry with fn write(self: ListenRequest_LabelsEntry, writer : &@lib.Writer) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.value)
  }
}
pub impl ToJson for ListenRequest_LabelsEntry with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.key != Default::default() {
  json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
  json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}
pub impl @json.FromJson for ListenRequest_LabelsEntry with fn from_json(json: Json, path: @json.JsonPath) -> ListenRequest_LabelsEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ListenRequest_LabelsEntry"))
  }
  let message : ListenRequest_LabelsEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ListenRequest_LabelsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ListenRequest_LabelsEntry raise {
  let msg : ListenRequest_LabelsEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, _) => msg.value = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ListenRequest_LabelsEntry with fn write(self: ListenRequest_LabelsEntry, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.value)
  }
}
#deprecated("Use `==` instead")
pub extend ListenRequest_LabelsEntry with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ListenRequest_LabelsEntry with Eq::{not_equal}
pub extend ListenRequest_LabelsEntry with Debug::{to_repr}
pub extend ListenRequest_LabelsEntry with Default::{default}
pub extend ListenRequest_LabelsEntry with @lib.Sized::{size_of}
pub extend ListenRequest_LabelsEntry with @lib.Read::{read, read_with_limit}
pub extend ListenRequest_LabelsEntry with @lib.Write::{write}
pub extend ListenRequest_LabelsEntry with ToJson::{to_json}
pub extend ListenRequest_LabelsEntry with @json.FromJson::{from_json}
pub(all) struct ListenRequest {
  mut database : String
  mut labels : Map[String, String]
  mut request_options : RequestOptions?
  mut target_change : ListenRequest_TargetChange
} derive(Eq, Debug)
pub(all) enum ListenRequest_TargetChange {
  AddTarget(Target)
  RemoveTarget(Int)
  NotSet
} derive(Eq, Debug)
pub impl Default for ListenRequest_TargetChange with fn default() -> ListenRequest_TargetChange {
  NotSet
}
pub impl @json.FromJson for ListenRequest_TargetChange with fn from_json(json: Json, path: @json.JsonPath) -> ListenRequest_TargetChange raise {
  try { ListenRequest_TargetChange::AddTarget(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { ListenRequest_TargetChange::RemoveTarget(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
ListenRequest_TargetChange::NotSet
}
pub impl ToJson for ListenRequest_TargetChange with fn to_json(self : ListenRequest_TargetChange) -> Json {
  match self {
    ListenRequest_TargetChange::AddTarget(v) => ToJson::to_json(v)
    ListenRequest_TargetChange::RemoveTarget(v) => ToJson::to_json(v)
    ListenRequest_TargetChange::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend ListenRequest_TargetChange with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ListenRequest_TargetChange with Eq::{not_equal}
pub extend ListenRequest_TargetChange with Debug::{to_repr}
pub extend ListenRequest_TargetChange with Default::{default}
pub extend ListenRequest_TargetChange with ToJson::{to_json}
pub extend ListenRequest_TargetChange with @json.FromJson::{from_json}
pub impl @lib.Sized for ListenRequest with fn size_of(self) {
  let mut size = 0U
  if self.database != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.database))
  }
  for k, v in self.labels {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(4U, key_size + value_size)
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v))
  }
  match self.target_change {
    AddTarget(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    RemoveTarget(v) => { size += @lib.size_of_field(3U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for ListenRequest with fn default() -> ListenRequest {
  ListenRequest::{
    database : Default::default(),
    labels : {},
    request_options : None,
    target_change : ListenRequest_TargetChange::NotSet,
  }
}
#alias(new, deprecated)
pub fn ListenRequest::ListenRequest(database : String, labels : Map[String, String], request_options? : RequestOptions, target_change?: ListenRequest_TargetChange = ListenRequest_TargetChange::NotSet) -> ListenRequest {
  ListenRequest::{
    database,
    labels,
    request_options,
    target_change,
  }
}
pub impl @lib.Read for ListenRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ListenRequest raise {
  let msg : ListenRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.read_string()
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.read_message() : ListenRequest_LabelsEntry); msg.labels[key] = value }
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.target_change = (reader |> @lib.read_message() : Target) |> ListenRequest_TargetChange::AddTarget
      (3, _) => msg.target_change = reader |> @lib.read_int32() |> ListenRequest_TargetChange::RemoveTarget
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ListenRequest with fn write(self: ListenRequest, writer : &@lib.Writer) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.database)
  }
  let keys = self.labels.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.labels.get(k).unwrap()
    writer |> @lib.write_varint(34UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_string(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(42UL);
    writer |> @lib.write_message(v)
  }
  match self.target_change {
    ListenRequest_TargetChange::AddTarget(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    ListenRequest_TargetChange::RemoveTarget(v) => {
      writer |> @lib.write_varint(24UL)
      writer |> @lib.write_int32(v)
     }
    ListenRequest_TargetChange::NotSet => ()
  }
}
pub impl ToJson for ListenRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.database != Default::default() {
  json["database"] = ToJson::to_json(self.database)
  }
  if self.labels != Default::default() {
  json["labels"] = ToJson::to_json(self.labels)
  }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  match self.target_change {
    NotSet => ()
    AddTarget(v) => json["addTarget"] = ToJson::to_json(v)
    RemoveTarget(v) => json["removeTarget"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for ListenRequest with fn from_json(json: Json, path: @json.JsonPath) -> ListenRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ListenRequest"))
  }
  let message : ListenRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("database", value) => message.database = @json.from_json(value, path~)
      ("labels", _) => message.labels = @json.from_json(value, path~)
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      ("addTarget", value) => message.target_change = @json.from_json(value, path~)
      ("removeTarget", value) => message.target_change = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ListenRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ListenRequest raise {
  let msg : ListenRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.async_read_string()
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.async_read_message() : ListenRequest_LabelsEntry); msg.labels[key] = value }
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.target_change = (reader |> @lib.async_read_message() : Target) |> ListenRequest_TargetChange::AddTarget
      (3, _) => msg.target_change = reader |> @lib.async_read_int32() |> ListenRequest_TargetChange::RemoveTarget
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ListenRequest with fn write(self: ListenRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.database)
  }
  let keys = self.labels.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.labels.get(k).unwrap()
    writer |> @lib.async_write_varint(34UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_string(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(42UL);
    writer |> @lib.async_write_message(v)
  }
  match self.target_change {
    ListenRequest_TargetChange::AddTarget(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    ListenRequest_TargetChange::RemoveTarget(v) => {
      writer |> @lib.async_write_varint(24UL)
      writer |> @lib.async_write_int32(v)
     }
    ListenRequest_TargetChange::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend ListenRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ListenRequest with Eq::{not_equal}
pub extend ListenRequest with Debug::{to_repr}
pub extend ListenRequest with Default::{default}
pub extend ListenRequest with @lib.Sized::{size_of}
pub extend ListenRequest with @lib.Read::{read, read_with_limit}
pub extend ListenRequest with @lib.Write::{write}
pub extend ListenRequest with ToJson::{to_json}
pub extend ListenRequest with @json.FromJson::{from_json}
pub(all) struct ListenResponse {
  mut response_type : ListenResponse_ResponseType
} derive(Eq, Debug)
pub(all) enum ListenResponse_ResponseType {
  TargetChange(TargetChange)
  DocumentChange(DocumentChange)
  DocumentDelete(DocumentDelete)
  DocumentRemove(DocumentRemove)
  Filter(ExistenceFilter)
  NotSet
} derive(Eq, Debug)
pub impl Default for ListenResponse_ResponseType with fn default() -> ListenResponse_ResponseType {
  NotSet
}
pub impl @json.FromJson for ListenResponse_ResponseType with fn from_json(json: Json, path: @json.JsonPath) -> ListenResponse_ResponseType raise {
  try { ListenResponse_ResponseType::TargetChange(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { ListenResponse_ResponseType::DocumentChange(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { ListenResponse_ResponseType::DocumentDelete(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { ListenResponse_ResponseType::DocumentRemove(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { ListenResponse_ResponseType::Filter(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
ListenResponse_ResponseType::NotSet
}
pub impl ToJson for ListenResponse_ResponseType with fn to_json(self : ListenResponse_ResponseType) -> Json {
  match self {
    ListenResponse_ResponseType::TargetChange(v) => ToJson::to_json(v)
    ListenResponse_ResponseType::DocumentChange(v) => ToJson::to_json(v)
    ListenResponse_ResponseType::DocumentDelete(v) => ToJson::to_json(v)
    ListenResponse_ResponseType::DocumentRemove(v) => ToJson::to_json(v)
    ListenResponse_ResponseType::Filter(v) => ToJson::to_json(v)
    ListenResponse_ResponseType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend ListenResponse_ResponseType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ListenResponse_ResponseType with Eq::{not_equal}
pub extend ListenResponse_ResponseType with Debug::{to_repr}
pub extend ListenResponse_ResponseType with Default::{default}
pub extend ListenResponse_ResponseType with ToJson::{to_json}
pub extend ListenResponse_ResponseType with @json.FromJson::{from_json}
pub impl @lib.Sized for ListenResponse with fn size_of(self) {
  let mut size = 0U
  match self.response_type {
    TargetChange(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    DocumentChange(v) => { size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v)) }
    DocumentDelete(v) => { size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v)) }
    DocumentRemove(v) => { size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v)) }
    Filter(v) => { size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for ListenResponse with fn default() -> ListenResponse {
  ListenResponse::{
    response_type : ListenResponse_ResponseType::NotSet,
  }
}
#alias(new, deprecated)
pub fn ListenResponse::ListenResponse(response_type?: ListenResponse_ResponseType = ListenResponse_ResponseType::NotSet) -> ListenResponse {
  ListenResponse::{
    response_type,
  }
}
pub impl @lib.Read for ListenResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ListenResponse raise {
  let msg : ListenResponse = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.response_type = (reader |> @lib.read_message() : TargetChange) |> ListenResponse_ResponseType::TargetChange
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.response_type = (reader |> @lib.read_message() : DocumentChange) |> ListenResponse_ResponseType::DocumentChange
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.response_type = (reader |> @lib.read_message() : DocumentDelete) |> ListenResponse_ResponseType::DocumentDelete
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.response_type = (reader |> @lib.read_message() : DocumentRemove) |> ListenResponse_ResponseType::DocumentRemove
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.response_type = (reader |> @lib.read_message() : ExistenceFilter) |> ListenResponse_ResponseType::Filter
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ListenResponse with fn write(self: ListenResponse, writer : &@lib.Writer) -> Unit raise {
  match self.response_type {
    ListenResponse_ResponseType::TargetChange(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    ListenResponse_ResponseType::DocumentChange(v) => {
      writer |> @lib.write_varint(26UL)
      writer |> @lib.write_message(v)
     }
    ListenResponse_ResponseType::DocumentDelete(v) => {
      writer |> @lib.write_varint(34UL)
      writer |> @lib.write_message(v)
     }
    ListenResponse_ResponseType::DocumentRemove(v) => {
      writer |> @lib.write_varint(50UL)
      writer |> @lib.write_message(v)
     }
    ListenResponse_ResponseType::Filter(v) => {
      writer |> @lib.write_varint(42UL)
      writer |> @lib.write_message(v)
     }
    ListenResponse_ResponseType::NotSet => ()
  }
}
pub impl ToJson for ListenResponse with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.response_type {
    NotSet => ()
    TargetChange(v) => json["targetChange"] = ToJson::to_json(v)
    DocumentChange(v) => json["documentChange"] = ToJson::to_json(v)
    DocumentDelete(v) => json["documentDelete"] = ToJson::to_json(v)
    DocumentRemove(v) => json["documentRemove"] = ToJson::to_json(v)
    Filter(v) => json["filter"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for ListenResponse with fn from_json(json: Json, path: @json.JsonPath) -> ListenResponse raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ListenResponse"))
  }
  let message : ListenResponse = Default::default()
  for key, value in obj {
    match (key, value) {
      ("targetChange", value) => message.response_type = @json.from_json(value, path~)
      ("documentChange", value) => message.response_type = @json.from_json(value, path~)
      ("documentDelete", value) => message.response_type = @json.from_json(value, path~)
      ("documentRemove", value) => message.response_type = @json.from_json(value, path~)
      ("filter", value) => message.response_type = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ListenResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ListenResponse raise {
  let msg : ListenResponse = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.response_type = (reader |> @lib.async_read_message() : TargetChange) |> ListenResponse_ResponseType::TargetChange
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.response_type = (reader |> @lib.async_read_message() : DocumentChange) |> ListenResponse_ResponseType::DocumentChange
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.response_type = (reader |> @lib.async_read_message() : DocumentDelete) |> ListenResponse_ResponseType::DocumentDelete
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.response_type = (reader |> @lib.async_read_message() : DocumentRemove) |> ListenResponse_ResponseType::DocumentRemove
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.response_type = (reader |> @lib.async_read_message() : ExistenceFilter) |> ListenResponse_ResponseType::Filter
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ListenResponse with fn write(self: ListenResponse, writer : &@lib.AsyncWriter) -> Unit raise {
  match self.response_type {
    ListenResponse_ResponseType::TargetChange(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    ListenResponse_ResponseType::DocumentChange(v) => {
      writer |> @lib.async_write_varint(26UL)
      writer |> @lib.async_write_message(v)
     }
    ListenResponse_ResponseType::DocumentDelete(v) => {
      writer |> @lib.async_write_varint(34UL)
      writer |> @lib.async_write_message(v)
     }
    ListenResponse_ResponseType::DocumentRemove(v) => {
      writer |> @lib.async_write_varint(50UL)
      writer |> @lib.async_write_message(v)
     }
    ListenResponse_ResponseType::Filter(v) => {
      writer |> @lib.async_write_varint(42UL)
      writer |> @lib.async_write_message(v)
     }
    ListenResponse_ResponseType::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend ListenResponse with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ListenResponse with Eq::{not_equal}
pub extend ListenResponse with Debug::{to_repr}
pub extend ListenResponse with Default::{default}
pub extend ListenResponse with @lib.Sized::{size_of}
pub extend ListenResponse with @lib.Read::{read, read_with_limit}
pub extend ListenResponse with @lib.Write::{write}
pub extend ListenResponse with ToJson::{to_json}
pub extend ListenResponse with @json.FromJson::{from_json}
pub(all) struct Target_DocumentsTarget {
  mut documents : Array[String]
} derive(Eq, Debug)
pub impl @lib.Sized for Target_DocumentsTarget with fn size_of(self) {
  let mut size = 0U
  for s in self.documents {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  size
}
pub impl Default for Target_DocumentsTarget with fn default() -> Target_DocumentsTarget {
  Target_DocumentsTarget::{
    documents : [],
  }
}
#alias(new, deprecated)
pub fn Target_DocumentsTarget::Target_DocumentsTarget(documents : Array[String]) -> Target_DocumentsTarget {
  Target_DocumentsTarget::{
    documents,
  }
}
pub impl @lib.Read for Target_DocumentsTarget with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Target_DocumentsTarget raise {
  let msg : Target_DocumentsTarget = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, _) => msg.documents.push(reader |> @lib.read_string())
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Target_DocumentsTarget with fn write(self: Target_DocumentsTarget, writer : &@lib.Writer) -> Unit raise {
  for item in self.documents {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_string(item)
  }
}
pub impl ToJson for Target_DocumentsTarget with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.documents != Default::default() {
  json["documents"] = ToJson::to_json(self.documents)
  }
  Json::object(json)
}
pub impl @json.FromJson for Target_DocumentsTarget with fn from_json(json: Json, path: @json.JsonPath) -> Target_DocumentsTarget raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Target_DocumentsTarget"))
  }
  let message : Target_DocumentsTarget = Default::default()
  for key, value in obj {
    match (key, value) {
      ("documents", Array(value)) => message.documents = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Target_DocumentsTarget with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Target_DocumentsTarget raise {
  let msg : Target_DocumentsTarget = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, _) => msg.documents.push(reader |> @lib.async_read_string())
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Target_DocumentsTarget with fn write(self: Target_DocumentsTarget, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.documents {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_string(item)
  }
}
#deprecated("Use `==` instead")
pub extend Target_DocumentsTarget with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Target_DocumentsTarget with Eq::{not_equal}
pub extend Target_DocumentsTarget with Debug::{to_repr}
pub extend Target_DocumentsTarget with Default::{default}
pub extend Target_DocumentsTarget with @lib.Sized::{size_of}
pub extend Target_DocumentsTarget with @lib.Read::{read, read_with_limit}
pub extend Target_DocumentsTarget with @lib.Write::{write}
pub extend Target_DocumentsTarget with ToJson::{to_json}
pub extend Target_DocumentsTarget with @json.FromJson::{from_json}
pub(all) struct Target_QueryTarget {
  mut parent : String
  mut query_type : Target_QueryTarget_QueryType
} derive(Eq, Debug)
pub(all) enum Target_QueryTarget_QueryType {
  StructuredQuery(StructuredQuery)
  NotSet
} derive(Eq, Debug)
pub impl Default for Target_QueryTarget_QueryType with fn default() -> Target_QueryTarget_QueryType {
  NotSet
}
pub impl @json.FromJson for Target_QueryTarget_QueryType with fn from_json(json: Json, path: @json.JsonPath) -> Target_QueryTarget_QueryType raise {
  try { Target_QueryTarget_QueryType::StructuredQuery(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
Target_QueryTarget_QueryType::NotSet
}
pub impl ToJson for Target_QueryTarget_QueryType with fn to_json(self : Target_QueryTarget_QueryType) -> Json {
  match self {
    Target_QueryTarget_QueryType::StructuredQuery(v) => ToJson::to_json(v)
    Target_QueryTarget_QueryType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend Target_QueryTarget_QueryType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Target_QueryTarget_QueryType with Eq::{not_equal}
pub extend Target_QueryTarget_QueryType with Debug::{to_repr}
pub extend Target_QueryTarget_QueryType with Default::{default}
pub extend Target_QueryTarget_QueryType with ToJson::{to_json}
pub extend Target_QueryTarget_QueryType with @json.FromJson::{from_json}
pub impl @lib.Sized for Target_QueryTarget with fn size_of(self) {
  let mut size = 0U
  if self.parent != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.parent))
  }
  match self.query_type {
    StructuredQuery(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for Target_QueryTarget with fn default() -> Target_QueryTarget {
  Target_QueryTarget::{
    parent : Default::default(),
    query_type : Target_QueryTarget_QueryType::NotSet,
  }
}
#alias(new, deprecated)
pub fn Target_QueryTarget::Target_QueryTarget(parent : String, query_type?: Target_QueryTarget_QueryType = Target_QueryTarget_QueryType::NotSet) -> Target_QueryTarget {
  Target_QueryTarget::{
    parent,
    query_type,
  }
}
pub impl @lib.Read for Target_QueryTarget with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Target_QueryTarget raise {
  let msg : Target_QueryTarget = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.query_type = (reader |> @lib.read_message() : StructuredQuery) |> Target_QueryTarget_QueryType::StructuredQuery
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Target_QueryTarget with fn write(self: Target_QueryTarget, writer : &@lib.Writer) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.parent)
  }
  match self.query_type {
    Target_QueryTarget_QueryType::StructuredQuery(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    Target_QueryTarget_QueryType::NotSet => ()
  }
}
pub impl ToJson for Target_QueryTarget with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.parent != Default::default() {
  json["parent"] = ToJson::to_json(self.parent)
  }
  match self.query_type {
    NotSet => ()
    StructuredQuery(v) => json["structuredQuery"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for Target_QueryTarget with fn from_json(json: Json, path: @json.JsonPath) -> Target_QueryTarget raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Target_QueryTarget"))
  }
  let message : Target_QueryTarget = Default::default()
  for key, value in obj {
    match (key, value) {
      ("parent", value) => message.parent = @json.from_json(value, path~)
      ("structuredQuery", value) => message.query_type = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Target_QueryTarget with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Target_QueryTarget raise {
  let msg : Target_QueryTarget = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.query_type = (reader |> @lib.async_read_message() : StructuredQuery) |> Target_QueryTarget_QueryType::StructuredQuery
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Target_QueryTarget with fn write(self: Target_QueryTarget, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.parent)
  }
  match self.query_type {
    Target_QueryTarget_QueryType::StructuredQuery(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    Target_QueryTarget_QueryType::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend Target_QueryTarget with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Target_QueryTarget with Eq::{not_equal}
pub extend Target_QueryTarget with Debug::{to_repr}
pub extend Target_QueryTarget with Default::{default}
pub extend Target_QueryTarget with @lib.Sized::{size_of}
pub extend Target_QueryTarget with @lib.Read::{read, read_with_limit}
pub extend Target_QueryTarget with @lib.Write::{write}
pub extend Target_QueryTarget with ToJson::{to_json}
pub extend Target_QueryTarget with @json.FromJson::{from_json}
pub(all) struct Target {
  mut target_id : Int
  mut once : Bool
  mut expected_count : @protobuf.Int32Value?
  mut target_type : Target_TargetType
  mut resume_type : Target_ResumeType
} derive(Eq, Debug)
pub(all) enum Target_TargetType {
  Query(Target_QueryTarget)
  Documents(Target_DocumentsTarget)
  NotSet
} derive(Eq, Debug)
pub impl Default for Target_TargetType with fn default() -> Target_TargetType {
  NotSet
}
pub impl @json.FromJson for Target_TargetType with fn from_json(json: Json, path: @json.JsonPath) -> Target_TargetType raise {
  try { Target_TargetType::Query(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Target_TargetType::Documents(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
Target_TargetType::NotSet
}
pub impl ToJson for Target_TargetType with fn to_json(self : Target_TargetType) -> Json {
  match self {
    Target_TargetType::Query(v) => ToJson::to_json(v)
    Target_TargetType::Documents(v) => ToJson::to_json(v)
    Target_TargetType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend Target_TargetType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Target_TargetType with Eq::{not_equal}
pub extend Target_TargetType with Debug::{to_repr}
pub extend Target_TargetType with Default::{default}
pub extend Target_TargetType with ToJson::{to_json}
pub extend Target_TargetType with @json.FromJson::{from_json}
pub(all) enum Target_ResumeType {
  ResumeToken(Bytes)
  ReadTime(@protobuf.Timestamp)
  NotSet
} derive(Eq, Debug)
pub impl Default for Target_ResumeType with fn default() -> Target_ResumeType {
  NotSet
}
pub impl @json.FromJson for Target_ResumeType with fn from_json(json: Json, path: @json.JsonPath) -> Target_ResumeType raise {
  try { Target_ResumeType::ResumeToken(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Target_ResumeType::ReadTime(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
Target_ResumeType::NotSet
}
pub impl ToJson for Target_ResumeType with fn to_json(self : Target_ResumeType) -> Json {
  match self {
    Target_ResumeType::ResumeToken(v) => ToJson::to_json(v)
    Target_ResumeType::ReadTime(v) => ToJson::to_json(v)
    Target_ResumeType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend Target_ResumeType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Target_ResumeType with Eq::{not_equal}
pub extend Target_ResumeType with Debug::{to_repr}
pub extend Target_ResumeType with Default::{default}
pub extend Target_ResumeType with ToJson::{to_json}
pub extend Target_ResumeType with @json.FromJson::{from_json}
pub impl @lib.Sized for Target with fn size_of(self) {
  let mut size = 0U
  if self.target_id != Default::default() {
    size += @lib.size_of_field(5U, @lib.size_of(self.target_id))
  }
  if self.once != Default::default() {
    size += @lib.size_of_field(6U, @lib.size_of(self.once))
  }
  if self.expected_count is Some(v) {
    size += @lib.size_of_length_delimited_field(12U, @lib.size_of(v))
  }
  match self.target_type {
    Query(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    Documents(v) => { size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v)) }
    NotSet => ()
  }
  match self.resume_type {
    ResumeToken(v) => { size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v)) }
    ReadTime(v) => { size += @lib.size_of_length_delimited_field(11U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for Target with fn default() -> Target {
  Target::{
    target_id : Default::default(),
    once : Default::default(),
    expected_count : None,
    target_type : Target_TargetType::NotSet,
    resume_type : Target_ResumeType::NotSet,
  }
}
#alias(new, deprecated)
pub fn Target::Target(target_id : Int, once : Bool, expected_count? : @protobuf.Int32Value, target_type?: Target_TargetType = Target_TargetType::NotSet, resume_type?: Target_ResumeType = Target_ResumeType::NotSet) -> Target {
  Target::{
    target_id,
    once,
    expected_count,
    target_type,
    resume_type,
  }
}
pub impl @lib.Read for Target with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Target raise {
  let msg : Target = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (5, _) => msg.target_id = reader |> @lib.read_int32()
      (6, _) => msg.once = reader |> @lib.read_bool()
      (12, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.expected_count = (reader |> @lib.read_message() : @protobuf.Int32Value) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.target_type = (reader |> @lib.read_message() : Target_QueryTarget) |> Target_TargetType::Query
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.target_type = (reader |> @lib.read_message() : Target_DocumentsTarget) |> Target_TargetType::Documents
      (4, _) => msg.resume_type = reader |> @lib.read_bytes() |> Target_ResumeType::ResumeToken
      (11, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.resume_type = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Target_ResumeType::ReadTime
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Target with fn write(self: Target, writer : &@lib.Writer) -> Unit raise {
  if self.target_id != Default::default() {
  writer |> @lib.write_varint(40UL);
  writer |> @lib.write_int32(self.target_id)
  }
  if self.once != Default::default() {
  writer |> @lib.write_varint(48UL);
  writer |> @lib.write_bool(self.once)
  }
  if self.expected_count is Some(v) {
    writer |> @lib.write_varint(98UL);
    writer |> @lib.write_message(v)
  }
  match self.target_type {
    Target_TargetType::Query(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    Target_TargetType::Documents(v) => {
      writer |> @lib.write_varint(26UL)
      writer |> @lib.write_message(v)
     }
    Target_TargetType::NotSet => ()
  }
  match self.resume_type {
    Target_ResumeType::ResumeToken(v) => {
      writer |> @lib.write_varint(34UL)
      writer |> @lib.write_bytes(v)
     }
    Target_ResumeType::ReadTime(v) => {
      writer |> @lib.write_varint(90UL)
      writer |> @lib.write_message(v)
     }
    Target_ResumeType::NotSet => ()
  }
}
pub impl ToJson for Target with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.target_id != Default::default() {
  json["targetId"] = ToJson::to_json(self.target_id)
  }
  if self.once != Default::default() {
  json["once"] = ToJson::to_json(self.once)
  }
  match self.expected_count {
      Some(v) => json["expectedCount"] = ToJson::to_json(v)
      _ => ()
    }
  match self.target_type {
    NotSet => ()
    Query(v) => json["query"] = ToJson::to_json(v)
    Documents(v) => json["documents"] = ToJson::to_json(v)
  }
  match self.resume_type {
    NotSet => ()
    ResumeToken(v) => json["resumeToken"] = ToJson::to_json(v)
    ReadTime(v) => json["readTime"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for Target with fn from_json(json: Json, path: @json.JsonPath) -> Target raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Target"))
  }
  let message : Target = Default::default()
  for key, value in obj {
    match (key, value) {
      ("targetId", value) => message.target_id = @json.from_json(value, path~)
      ("once", value) => message.once = @json.from_json(value, path~)
      ("expectedCount", value) => message.expected_count = Some(@json.from_json(value, path~))
      ("query", value) => message.target_type = @json.from_json(value, path~)
      ("documents", value) => message.target_type = @json.from_json(value, path~)
      ("resumeToken", value) => message.resume_type = @json.from_json(value, path~)
      ("readTime", value) => message.resume_type = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Target with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Target raise {
  let msg : Target = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (5, _) => msg.target_id = reader |> @lib.async_read_int32()
      (6, _) => msg.once = reader |> @lib.async_read_bool()
      (12, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.expected_count = (reader |> @lib.async_read_message() : @protobuf.Int32Value) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.target_type = (reader |> @lib.async_read_message() : Target_QueryTarget) |> Target_TargetType::Query
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.target_type = (reader |> @lib.async_read_message() : Target_DocumentsTarget) |> Target_TargetType::Documents
      (4, _) => msg.resume_type = reader |> @lib.async_read_bytes() |> Target_ResumeType::ResumeToken
      (11, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.resume_type = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Target_ResumeType::ReadTime
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Target with fn write(self: Target, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.target_id != Default::default() {
  writer |> @lib.async_write_varint(40UL);
  writer |> @lib.async_write_int32(self.target_id)
  }
  if self.once != Default::default() {
  writer |> @lib.async_write_varint(48UL);
  writer |> @lib.async_write_bool(self.once)
  }
  if self.expected_count is Some(v) {
    writer |> @lib.async_write_varint(98UL);
    writer |> @lib.async_write_message(v)
  }
  match self.target_type {
    Target_TargetType::Query(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    Target_TargetType::Documents(v) => {
      writer |> @lib.async_write_varint(26UL)
      writer |> @lib.async_write_message(v)
     }
    Target_TargetType::NotSet => ()
  }
  match self.resume_type {
    Target_ResumeType::ResumeToken(v) => {
      writer |> @lib.async_write_varint(34UL)
      writer |> @lib.async_write_bytes(v)
     }
    Target_ResumeType::ReadTime(v) => {
      writer |> @lib.async_write_varint(90UL)
      writer |> @lib.async_write_message(v)
     }
    Target_ResumeType::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend Target with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Target with Eq::{not_equal}
pub extend Target with Debug::{to_repr}
pub extend Target with Default::{default}
pub extend Target with @lib.Sized::{size_of}
pub extend Target with @lib.Read::{read, read_with_limit}
pub extend Target with @lib.Write::{write}
pub extend Target with ToJson::{to_json}
pub extend Target with @json.FromJson::{from_json}
pub(all) enum TargetChange_TargetChangeType {
  NO_CHANGE
  ADD
  REMOVE
  CURRENT
  RESET
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn TargetChange_TargetChangeType::to_enum(self : TargetChange_TargetChangeType) -> @lib.Enum {
  match self {
    TargetChange_TargetChangeType::NO_CHANGE => 0
    TargetChange_TargetChangeType::ADD => 1
    TargetChange_TargetChangeType::REMOVE => 2
    TargetChange_TargetChangeType::CURRENT => 3
    TargetChange_TargetChangeType::RESET => 4
    TargetChange_TargetChangeType::Unknown(value) => value
  }
}
pub fn TargetChange_TargetChangeType::from_enum(i : @lib.Enum) -> TargetChange_TargetChangeType {
  match i.0 {
    0 => TargetChange_TargetChangeType::NO_CHANGE
    1 => TargetChange_TargetChangeType::ADD
    2 => TargetChange_TargetChangeType::REMOVE
    3 => TargetChange_TargetChangeType::CURRENT
    4 => TargetChange_TargetChangeType::RESET
    _ => TargetChange_TargetChangeType::Unknown(i)
  }
}
pub impl Default for TargetChange_TargetChangeType with fn default() -> TargetChange_TargetChangeType {
  TargetChange_TargetChangeType::NO_CHANGE
}
pub impl @lib.Sized for TargetChange_TargetChangeType with fn size_of(self : TargetChange_TargetChangeType) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for TargetChange_TargetChangeType with fn from_json(json: Json, path: @json.JsonPath) -> TargetChange_TargetChangeType raise {
  match json {
    String("NO_CHANGE") => TargetChange_TargetChangeType::NO_CHANGE
    String("ADD") => TargetChange_TargetChangeType::ADD
    String("REMOVE") => TargetChange_TargetChangeType::REMOVE
    String("CURRENT") => TargetChange_TargetChangeType::CURRENT
    String("RESET") => TargetChange_TargetChangeType::RESET
    Number(0, ..) => TargetChange_TargetChangeType::NO_CHANGE
    Number(1, ..) => TargetChange_TargetChangeType::ADD
    Number(2, ..) => TargetChange_TargetChangeType::REMOVE
    Number(3, ..) => TargetChange_TargetChangeType::CURRENT
    Number(4, ..) => TargetChange_TargetChangeType::RESET
    Number(value, ..) =>
      if value.trunc() == value {
        TargetChange_TargetChangeType::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for TargetChange_TargetChangeType with fn to_json(self : TargetChange_TargetChangeType) -> Json {
  match self {
    TargetChange_TargetChangeType::NO_CHANGE => "NO_CHANGE"
    TargetChange_TargetChangeType::ADD => "ADD"
    TargetChange_TargetChangeType::REMOVE => "REMOVE"
    TargetChange_TargetChangeType::CURRENT => "CURRENT"
    TargetChange_TargetChangeType::RESET => "RESET"
    TargetChange_TargetChangeType::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend TargetChange_TargetChangeType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend TargetChange_TargetChangeType with Eq::{not_equal}
pub extend TargetChange_TargetChangeType with Debug::{to_repr}
pub extend TargetChange_TargetChangeType with Default::{default}
pub extend TargetChange_TargetChangeType with @lib.Sized::{size_of}
pub extend TargetChange_TargetChangeType with ToJson::{to_json}
pub extend TargetChange_TargetChangeType with @json.FromJson::{from_json}
pub(all) struct TargetChange {
  mut target_change_type : TargetChange_TargetChangeType 
  mut target_ids : Array[Int]
  mut cause : @rpc.Status?
  mut resume_token : Bytes
  mut read_time : @protobuf.Timestamp?
} derive(Eq, Debug)
pub impl @lib.Sized for TargetChange with fn size_of(self) {
  let mut size = 0U
  if self.target_change_type != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.target_change_type))
  }
  if !self.target_ids.is_empty() {
    size += @lib.size_of_length_delimited_field(2U, self.target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add))
  }
  if self.cause is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  if self.resume_token != Default::default() {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(self.resume_token))
  }
  if self.read_time is Some(v) {
    size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v))
  }
  size
}
pub impl Default for TargetChange with fn default() -> TargetChange {
  TargetChange::{
    target_change_type : Default::default(),
    target_ids : [],
    cause : None,
    resume_token : Default::default(),
    read_time : None,
  }
}
#alias(new, deprecated)
pub fn TargetChange::TargetChange(target_change_type : TargetChange_TargetChangeType, target_ids : Array[Int], cause? : @rpc.Status, resume_token : Bytes, read_time? : @protobuf.Timestamp) -> TargetChange {
  TargetChange::{
    target_change_type,
    target_ids,
    cause,
    resume_token,
    read_time,
  }
}
pub impl @lib.Read for TargetChange with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> TargetChange raise {
  let msg : TargetChange = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.target_change_type = reader |> @lib.read_enum() |> TargetChange_TargetChangeType::from_enum
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { msg.target_ids.push_iter((reader |> @lib.read_packed(@lib.read_int32, None)).iter()) }
      (2, @lib.WIRE_TYPE_VARINT) => msg.target_ids.push(reader |> @lib.read_int32())
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.cause = (reader |> @lib.read_message() : @rpc.Status) |> Some
      (4, _) => msg.resume_token = reader |> @lib.read_bytes()
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.read_time = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for TargetChange with fn write(self: TargetChange, writer : &@lib.Writer) -> Unit raise {
  if self.target_change_type != Default::default() {
  writer |> @lib.write_varint(8UL);
  writer |> @lib.write_enum(self.target_change_type.to_enum())
  }
  if !self.target_ids.is_empty() {
    writer |> @lib.write_varint(18UL)
    let size = self.target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.write_uint32(size)
    for item in self.target_ids {
        writer |> @lib.write_int32(item)
    }
  }
  if self.cause is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
  if self.resume_token != Default::default() {
  writer |> @lib.write_varint(34UL);
  writer |> @lib.write_bytes(self.resume_token)
  }
  if self.read_time is Some(v) {
    writer |> @lib.write_varint(50UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for TargetChange with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.target_change_type != Default::default() {
  json["targetChangeType"] = ToJson::to_json(self.target_change_type)
  }
  if self.target_ids != Default::default() {
  json["targetIds"] = ToJson::to_json(self.target_ids)
  }
  match self.cause {
      Some(v) => json["cause"] = ToJson::to_json(v)
      _ => ()
    }
  if self.resume_token != Default::default() {
  json["resumeToken"] = Json(@lib.base64_encode(self.resume_token))
  }
  match self.read_time {
      Some(v) => json["readTime"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for TargetChange with fn from_json(json: Json, path: @json.JsonPath) -> TargetChange raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for TargetChange"))
  }
  let message : TargetChange = Default::default()
  for key, value in obj {
    match (key, value) {
      ("targetChangeType", value) => message.target_change_type = @json.from_json(value, path~)
      ("targetIds", Array(value)) => message.target_ids = value.map(v => 
@json.from_json(v, path~))
      ("cause", value) => message.cause = Some(@json.from_json(value, path~))
      ("resumeToken", String(value)) => message.resume_token = try @lib.base64_decode(value) catch { _ => raise @json.JsonDecodeError((path, "Invalid base64 encoding")) }
      ("readTime", value) => message.read_time = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for TargetChange with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> TargetChange raise {
  let msg : TargetChange = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.target_change_type = reader |> @lib.async_read_enum() |> TargetChange_TargetChangeType::from_enum
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { msg.target_ids.push_iter((reader |> @lib.async_read_packed(@lib.async_read_int32, None)).iter()) }
      (2, @lib.WIRE_TYPE_VARINT) => msg.target_ids.push(reader |> @lib.async_read_int32())
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.cause = (reader |> @lib.async_read_message() : @rpc.Status) |> Some
      (4, _) => msg.resume_token = reader |> @lib.async_read_bytes()
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.read_time = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for TargetChange with fn write(self: TargetChange, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.target_change_type != Default::default() {
  writer |> @lib.async_write_varint(8UL);
  writer |> @lib.async_write_enum(self.target_change_type.to_enum())
  }
  if !self.target_ids.is_empty() {
    writer |> @lib.async_write_varint(18UL)
    let size = self.target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.target_ids {
        writer |> @lib.async_write_int32(item)
    }
  }
  if self.cause is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
  if self.resume_token != Default::default() {
  writer |> @lib.async_write_varint(34UL);
  writer |> @lib.async_write_bytes(self.resume_token)
  }
  if self.read_time is Some(v) {
    writer |> @lib.async_write_varint(50UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend TargetChange with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend TargetChange with Eq::{not_equal}
pub extend TargetChange with Debug::{to_repr}
pub extend TargetChange with Default::{default}
pub extend TargetChange with @lib.Sized::{size_of}
pub extend TargetChange with @lib.Read::{read, read_with_limit}
pub extend TargetChange with @lib.Write::{write}
pub extend TargetChange with ToJson::{to_json}
pub extend TargetChange with @json.FromJson::{from_json}
pub(all) struct ListCollectionIdsRequest {
  mut parent : String
  mut page_size : Int
  mut page_token : String
  mut request_options : RequestOptions?
  mut consistency_selector : ListCollectionIdsRequest_ConsistencySelector
} derive(Eq, Debug)
pub(all) enum ListCollectionIdsRequest_ConsistencySelector {
  ReadTime(@protobuf.Timestamp)
  NotSet
} derive(Eq, Debug)
pub impl Default for ListCollectionIdsRequest_ConsistencySelector with fn default() -> ListCollectionIdsRequest_ConsistencySelector {
  NotSet
}
pub impl @json.FromJson for ListCollectionIdsRequest_ConsistencySelector with fn from_json(json: Json, path: @json.JsonPath) -> ListCollectionIdsRequest_ConsistencySelector raise {
  try { ListCollectionIdsRequest_ConsistencySelector::ReadTime(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
ListCollectionIdsRequest_ConsistencySelector::NotSet
}
pub impl ToJson for ListCollectionIdsRequest_ConsistencySelector with fn to_json(self : ListCollectionIdsRequest_ConsistencySelector) -> Json {
  match self {
    ListCollectionIdsRequest_ConsistencySelector::ReadTime(v) => ToJson::to_json(v)
    ListCollectionIdsRequest_ConsistencySelector::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend ListCollectionIdsRequest_ConsistencySelector with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ListCollectionIdsRequest_ConsistencySelector with Eq::{not_equal}
pub extend ListCollectionIdsRequest_ConsistencySelector with Debug::{to_repr}
pub extend ListCollectionIdsRequest_ConsistencySelector with Default::{default}
pub extend ListCollectionIdsRequest_ConsistencySelector with ToJson::{to_json}
pub extend ListCollectionIdsRequest_ConsistencySelector with @json.FromJson::{from_json}
pub impl @lib.Sized for ListCollectionIdsRequest with fn size_of(self) {
  let mut size = 0U
  if self.parent != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.parent))
  }
  if self.page_size != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.page_size))
  }
  if self.page_token != Default::default() {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(self.page_token))
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v))
  }
  match self.consistency_selector {
    ReadTime(v) => { size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for ListCollectionIdsRequest with fn default() -> ListCollectionIdsRequest {
  ListCollectionIdsRequest::{
    parent : Default::default(),
    page_size : Default::default(),
    page_token : Default::default(),
    request_options : None,
    consistency_selector : ListCollectionIdsRequest_ConsistencySelector::NotSet,
  }
}
#alias(new, deprecated)
pub fn ListCollectionIdsRequest::ListCollectionIdsRequest(parent : String, page_size : Int, page_token : String, request_options? : RequestOptions, consistency_selector?: ListCollectionIdsRequest_ConsistencySelector = ListCollectionIdsRequest_ConsistencySelector::NotSet) -> ListCollectionIdsRequest {
  ListCollectionIdsRequest::{
    parent,
    page_size,
    page_token,
    request_options,
    consistency_selector,
  }
}
pub impl @lib.Read for ListCollectionIdsRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ListCollectionIdsRequest raise {
  let msg : ListCollectionIdsRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.read_string()
      (2, _) => msg.page_size = reader |> @lib.read_int32()
      (3, _) => msg.page_token = reader |> @lib.read_string()
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.read_message() : @protobuf.Timestamp) |> ListCollectionIdsRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ListCollectionIdsRequest with fn write(self: ListCollectionIdsRequest, writer : &@lib.Writer) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.parent)
  }
  if self.page_size != Default::default() {
  writer |> @lib.write_varint(16UL);
  writer |> @lib.write_int32(self.page_size)
  }
  if self.page_token != Default::default() {
  writer |> @lib.write_varint(26UL);
  writer |> @lib.write_string(self.page_token)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(42UL);
    writer |> @lib.write_message(v)
  }
  match self.consistency_selector {
    ListCollectionIdsRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.write_varint(34UL)
      writer |> @lib.write_message(v)
     }
    ListCollectionIdsRequest_ConsistencySelector::NotSet => ()
  }
}
pub impl ToJson for ListCollectionIdsRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.parent != Default::default() {
  json["parent"] = ToJson::to_json(self.parent)
  }
  if self.page_size != Default::default() {
  json["pageSize"] = ToJson::to_json(self.page_size)
  }
  if self.page_token != Default::default() {
  json["pageToken"] = ToJson::to_json(self.page_token)
  }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  match self.consistency_selector {
    NotSet => ()
    ReadTime(v) => json["readTime"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for ListCollectionIdsRequest with fn from_json(json: Json, path: @json.JsonPath) -> ListCollectionIdsRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ListCollectionIdsRequest"))
  }
  let message : ListCollectionIdsRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("parent", value) => message.parent = @json.from_json(value, path~)
      ("pageSize", value) => message.page_size = @json.from_json(value, path~)
      ("pageToken", value) => message.page_token = @json.from_json(value, path~)
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      ("readTime", value) => message.consistency_selector = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ListCollectionIdsRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ListCollectionIdsRequest raise {
  let msg : ListCollectionIdsRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.parent = reader |> @lib.async_read_string()
      (2, _) => msg.page_size = reader |> @lib.async_read_int32()
      (3, _) => msg.page_token = reader |> @lib.async_read_string()
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.consistency_selector = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> ListCollectionIdsRequest_ConsistencySelector::ReadTime
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ListCollectionIdsRequest with fn write(self: ListCollectionIdsRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.parent != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.parent)
  }
  if self.page_size != Default::default() {
  writer |> @lib.async_write_varint(16UL);
  writer |> @lib.async_write_int32(self.page_size)
  }
  if self.page_token != Default::default() {
  writer |> @lib.async_write_varint(26UL);
  writer |> @lib.async_write_string(self.page_token)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(42UL);
    writer |> @lib.async_write_message(v)
  }
  match self.consistency_selector {
    ListCollectionIdsRequest_ConsistencySelector::ReadTime(v) => {
      writer |> @lib.async_write_varint(34UL)
      writer |> @lib.async_write_message(v)
     }
    ListCollectionIdsRequest_ConsistencySelector::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend ListCollectionIdsRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ListCollectionIdsRequest with Eq::{not_equal}
pub extend ListCollectionIdsRequest with Debug::{to_repr}
pub extend ListCollectionIdsRequest with Default::{default}
pub extend ListCollectionIdsRequest with @lib.Sized::{size_of}
pub extend ListCollectionIdsRequest with @lib.Read::{read, read_with_limit}
pub extend ListCollectionIdsRequest with @lib.Write::{write}
pub extend ListCollectionIdsRequest with ToJson::{to_json}
pub extend ListCollectionIdsRequest with @json.FromJson::{from_json}
pub(all) struct ListCollectionIdsResponse {
  mut collection_ids : Array[String]
  mut next_page_token : String
} derive(Eq, Debug)
pub impl @lib.Sized for ListCollectionIdsResponse with fn size_of(self) {
  let mut size = 0U
  for s in self.collection_ids {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  if self.next_page_token != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.next_page_token))
  }
  size
}
pub impl Default for ListCollectionIdsResponse with fn default() -> ListCollectionIdsResponse {
  ListCollectionIdsResponse::{
    collection_ids : [],
    next_page_token : Default::default(),
  }
}
#alias(new, deprecated)
pub fn ListCollectionIdsResponse::ListCollectionIdsResponse(collection_ids : Array[String], next_page_token : String) -> ListCollectionIdsResponse {
  ListCollectionIdsResponse::{
    collection_ids,
    next_page_token,
  }
}
pub impl @lib.Read for ListCollectionIdsResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ListCollectionIdsResponse raise {
  let msg : ListCollectionIdsResponse = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.collection_ids.push(reader |> @lib.read_string())
      (2, _) => msg.next_page_token = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ListCollectionIdsResponse with fn write(self: ListCollectionIdsResponse, writer : &@lib.Writer) -> Unit raise {
  for item in self.collection_ids {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(item)
  }
  if self.next_page_token != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.next_page_token)
  }
}
pub impl ToJson for ListCollectionIdsResponse with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.collection_ids != Default::default() {
  json["collectionIds"] = ToJson::to_json(self.collection_ids)
  }
  if self.next_page_token != Default::default() {
  json["nextPageToken"] = ToJson::to_json(self.next_page_token)
  }
  Json::object(json)
}
pub impl @json.FromJson for ListCollectionIdsResponse with fn from_json(json: Json, path: @json.JsonPath) -> ListCollectionIdsResponse raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ListCollectionIdsResponse"))
  }
  let message : ListCollectionIdsResponse = Default::default()
  for key, value in obj {
    match (key, value) {
      ("collectionIds", Array(value)) => message.collection_ids = value.map(v => 
@json.from_json(v, path~))
      ("nextPageToken", value) => message.next_page_token = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ListCollectionIdsResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ListCollectionIdsResponse raise {
  let msg : ListCollectionIdsResponse = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.collection_ids.push(reader |> @lib.async_read_string())
      (2, _) => msg.next_page_token = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ListCollectionIdsResponse with fn write(self: ListCollectionIdsResponse, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.collection_ids {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(item)
  }
  if self.next_page_token != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.next_page_token)
  }
}
#deprecated("Use `==` instead")
pub extend ListCollectionIdsResponse with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ListCollectionIdsResponse with Eq::{not_equal}
pub extend ListCollectionIdsResponse with Debug::{to_repr}
pub extend ListCollectionIdsResponse with Default::{default}
pub extend ListCollectionIdsResponse with @lib.Sized::{size_of}
pub extend ListCollectionIdsResponse with @lib.Read::{read, read_with_limit}
pub extend ListCollectionIdsResponse with @lib.Write::{write}
pub extend ListCollectionIdsResponse with ToJson::{to_json}
pub extend ListCollectionIdsResponse with @json.FromJson::{from_json}
pub(all) struct BatchWriteRequest_LabelsEntry {
  mut key : String
  mut value : String
} derive(Eq, Debug)
pub impl @lib.Sized for BatchWriteRequest_LabelsEntry with fn size_of(self) {
  let mut size = 0U
  if self.key != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.key))
  }
  if self.value != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.value))
  }
  size
}
pub impl Default for BatchWriteRequest_LabelsEntry with fn default() -> BatchWriteRequest_LabelsEntry {
  BatchWriteRequest_LabelsEntry::{
    key : Default::default(),
    value : Default::default(),
  }
}
#alias(new, deprecated)
pub fn BatchWriteRequest_LabelsEntry::BatchWriteRequest_LabelsEntry(key : String, value : String) -> BatchWriteRequest_LabelsEntry {
  BatchWriteRequest_LabelsEntry::{
    key,
    value,
  }
}
pub impl @lib.Read for BatchWriteRequest_LabelsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> BatchWriteRequest_LabelsEntry raise {
  let msg : BatchWriteRequest_LabelsEntry = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.read_string()
      (2, _) => msg.value = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for BatchWriteRequest_LabelsEntry with fn write(self: BatchWriteRequest_LabelsEntry, writer : &@lib.Writer) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.value)
  }
}
pub impl ToJson for BatchWriteRequest_LabelsEntry with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.key != Default::default() {
  json["key"] = ToJson::to_json(self.key)
  }
  if self.value != Default::default() {
  json["value"] = ToJson::to_json(self.value)
  }
  Json::object(json)
}
pub impl @json.FromJson for BatchWriteRequest_LabelsEntry with fn from_json(json: Json, path: @json.JsonPath) -> BatchWriteRequest_LabelsEntry raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for BatchWriteRequest_LabelsEntry"))
  }
  let message : BatchWriteRequest_LabelsEntry = Default::default()
  for key, value in obj {
    match (key, value) {
      ("key", value) => message.key = @json.from_json(value, path~)
      ("value", value) => message.value = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for BatchWriteRequest_LabelsEntry with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> BatchWriteRequest_LabelsEntry raise {
  let msg : BatchWriteRequest_LabelsEntry = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.key = reader |> @lib.async_read_string()
      (2, _) => msg.value = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for BatchWriteRequest_LabelsEntry with fn write(self: BatchWriteRequest_LabelsEntry, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.key != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.key)
  }
  if self.value != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.value)
  }
}
#deprecated("Use `==` instead")
pub extend BatchWriteRequest_LabelsEntry with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BatchWriteRequest_LabelsEntry with Eq::{not_equal}
pub extend BatchWriteRequest_LabelsEntry with Debug::{to_repr}
pub extend BatchWriteRequest_LabelsEntry with Default::{default}
pub extend BatchWriteRequest_LabelsEntry with @lib.Sized::{size_of}
pub extend BatchWriteRequest_LabelsEntry with @lib.Read::{read, read_with_limit}
pub extend BatchWriteRequest_LabelsEntry with @lib.Write::{write}
pub extend BatchWriteRequest_LabelsEntry with ToJson::{to_json}
pub extend BatchWriteRequest_LabelsEntry with @json.FromJson::{from_json}
pub(all) struct BatchWriteRequest {
  mut database : String
  mut writes : Array[Write]
  mut labels : Map[String, String]
  mut request_options : RequestOptions?
} derive(Eq, Debug)
pub impl @lib.Sized for BatchWriteRequest with fn size_of(self) {
  let mut size = 0U
  if self.database != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.database))
  }
  for s in self.writes {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  for k, v in self.labels {
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    size += @lib.size_of_length_delimited_field(3U, key_size + value_size)
  }
  if self.request_options is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  size
}
pub impl Default for BatchWriteRequest with fn default() -> BatchWriteRequest {
  BatchWriteRequest::{
    database : Default::default(),
    writes : [],
    labels : {},
    request_options : None,
  }
}
#alias(new, deprecated)
pub fn BatchWriteRequest::BatchWriteRequest(database : String, writes : Array[Write], labels : Map[String, String], request_options? : RequestOptions) -> BatchWriteRequest {
  BatchWriteRequest::{
    database,
    writes,
    labels,
    request_options,
  }
}
pub impl @lib.Read for BatchWriteRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> BatchWriteRequest raise {
  let msg : BatchWriteRequest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.writes.push((reader |> @lib.read_message() : Write))
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.read_message() : BatchWriteRequest_LabelsEntry); msg.labels[key] = value }
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.read_message() : RequestOptions) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for BatchWriteRequest with fn write(self: BatchWriteRequest, writer : &@lib.Writer) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.database)
  }
  for item in self.writes {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
  let keys = self.labels.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.labels.get(k).unwrap()
    writer |> @lib.write_varint(26UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.write_uint32(key_size + value_size)
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_string(k)
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_string(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for BatchWriteRequest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.database != Default::default() {
  json["database"] = ToJson::to_json(self.database)
  }
  if self.writes != Default::default() {
  json["writes"] = ToJson::to_json(self.writes)
  }
  if self.labels != Default::default() {
  json["labels"] = ToJson::to_json(self.labels)
  }
  match self.request_options {
      Some(v) => json["requestOptions"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for BatchWriteRequest with fn from_json(json: Json, path: @json.JsonPath) -> BatchWriteRequest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for BatchWriteRequest"))
  }
  let message : BatchWriteRequest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("database", value) => message.database = @json.from_json(value, path~)
      ("writes", Array(value)) => message.writes = value.map(v => 
@json.from_json(v, path~))
      ("labels", _) => message.labels = @json.from_json(value, path~)
      ("requestOptions", value) => message.request_options = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for BatchWriteRequest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> BatchWriteRequest raise {
  let msg : BatchWriteRequest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.database = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.writes.push((reader |> @lib.async_read_message() : Write))
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { let {key, value} = (reader |> @lib.async_read_message() : BatchWriteRequest_LabelsEntry); msg.labels[key] = value }
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.request_options = (reader |> @lib.async_read_message() : RequestOptions) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for BatchWriteRequest with fn write(self: BatchWriteRequest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.database != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.database)
  }
  for item in self.writes {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
  let keys = self.labels.keys().collect()
  for i in 0..<keys.length() {
    let k = keys[i]
    let v = self.labels.get(k).unwrap()
    writer |> @lib.async_write_varint(26UL)
    let key_size = @lib.size_of_length_delimited_field(1U, @lib.size_of(k))
    let value_size = @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
    writer |> @lib.async_write_uint32(key_size + value_size)
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_string(k)
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_string(v)
  }
  if self.request_options is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend BatchWriteRequest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BatchWriteRequest with Eq::{not_equal}
pub extend BatchWriteRequest with Debug::{to_repr}
pub extend BatchWriteRequest with Default::{default}
pub extend BatchWriteRequest with @lib.Sized::{size_of}
pub extend BatchWriteRequest with @lib.Read::{read, read_with_limit}
pub extend BatchWriteRequest with @lib.Write::{write}
pub extend BatchWriteRequest with ToJson::{to_json}
pub extend BatchWriteRequest with @json.FromJson::{from_json}
pub(all) struct BatchWriteResponse {
  mut write_results : Array[WriteResult]
  mut status : Array[@rpc.Status]
} derive(Eq, Debug)
pub impl @lib.Sized for BatchWriteResponse with fn size_of(self) {
  let mut size = 0U
  for s in self.write_results {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  for s in self.status {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  size
}
pub impl Default for BatchWriteResponse with fn default() -> BatchWriteResponse {
  BatchWriteResponse::{
    write_results : [],
    status : [],
  }
}
#alias(new, deprecated)
pub fn BatchWriteResponse::BatchWriteResponse(write_results : Array[WriteResult], status : Array[@rpc.Status]) -> BatchWriteResponse {
  BatchWriteResponse::{
    write_results,
    status,
  }
}
pub impl @lib.Read for BatchWriteResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> BatchWriteResponse raise {
  let msg : BatchWriteResponse = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.write_results.push((reader |> @lib.read_message() : WriteResult))
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.status.push((reader |> @lib.read_message() : @rpc.Status))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for BatchWriteResponse with fn write(self: BatchWriteResponse, writer : &@lib.Writer) -> Unit raise {
  for item in self.write_results {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
  for item in self.status {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
}
pub impl ToJson for BatchWriteResponse with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.write_results != Default::default() {
  json["writeResults"] = ToJson::to_json(self.write_results)
  }
  if self.status != Default::default() {
  json["status"] = ToJson::to_json(self.status)
  }
  Json::object(json)
}
pub impl @json.FromJson for BatchWriteResponse with fn from_json(json: Json, path: @json.JsonPath) -> BatchWriteResponse raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for BatchWriteResponse"))
  }
  let message : BatchWriteResponse = Default::default()
  for key, value in obj {
    match (key, value) {
      ("writeResults", Array(value)) => message.write_results = value.map(v => 
@json.from_json(v, path~))
      ("status", Array(value)) => message.status = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for BatchWriteResponse with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> BatchWriteResponse raise {
  let msg : BatchWriteResponse = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.write_results.push((reader |> @lib.async_read_message() : WriteResult))
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.status.push((reader |> @lib.async_read_message() : @rpc.Status))
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for BatchWriteResponse with fn write(self: BatchWriteResponse, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.write_results {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
  for item in self.status {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
}
#deprecated("Use `==` instead")
pub extend BatchWriteResponse with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend BatchWriteResponse with Eq::{not_equal}
pub extend BatchWriteResponse with Debug::{to_repr}
pub extend BatchWriteResponse with Default::{default}
pub extend BatchWriteResponse with @lib.Sized::{size_of}
pub extend BatchWriteResponse with @lib.Read::{read, read_with_limit}
pub extend BatchWriteResponse with @lib.Write::{write}
pub extend BatchWriteResponse with ToJson::{to_json}
pub extend BatchWriteResponse with @json.FromJson::{from_json}
