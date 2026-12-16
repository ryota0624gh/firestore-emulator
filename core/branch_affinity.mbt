///|
/// Fixed branch-to-worker affinity. New branches go to the least-loaded worker;
/// existing branches never move, including across worker restarts.
pub struct BranchAffinity {
  assignments : Map[String, Int32]
  loads : Array[Int32]
}

///|
pub fn BranchAffinity::new(worker_count : Int32) -> BranchAffinity raise {
  if worker_count <= 0 {
    raise Failure::Failure("worker count must be positive")
  }
  let loads : Array[Int32] = []
  for _ in 0..<worker_count {
    loads.push(0)
  }
  BranchAffinity::{ assignments: Map([]), loads, }
}

///|
pub fn BranchAffinity::worker_count(self : BranchAffinity) -> Int32 {
  self.loads.length()
}

///|
pub fn BranchAffinity::assign(self : BranchAffinity, branch : String) -> Int32 {
  match self.assignments.get(branch) {
    Some(worker) => worker
    None => {
      let mut selected = 0
      for i in 1..<self.loads.length() {
        if self.loads[i] < self.loads[selected] {
          selected = i
        }
      }
      self.assignments[branch] = selected
      self.loads[selected] = self.loads[selected] + 1
      selected
    }
  }
}

///|
pub fn BranchAffinity::assignment(
  self : BranchAffinity,
  branch : String,
) -> Int32? {
  self.assignments.get(branch)
}

///|
pub fn BranchAffinity::load(self : BranchAffinity, worker : Int32) -> Int32 {
  self.loads[worker.to_int()]
}

///|
pub fn BranchAffinity::assign_worker(
  self : BranchAffinity,
  branch : String,
  worker : Int32,
) -> Int32 raise {
  if worker < 0 || worker >= self.worker_count() {
    raise Failure::Failure("worker is out of range")
  }
  match self.assignments.get(branch) {
    Some(existing) =>
      if existing == worker {
        existing
      } else {
        raise Failure::Failure("branch already has a different worker")
      }
    None => {
      self.assignments[branch] = worker
      self.loads[worker.to_int()] = self.loads[worker.to_int()] + 1
      worker
    }
  }
}

///|
pub fn BranchAffinity::release(self : BranchAffinity, branch : String) -> Unit {
  match self.assignments.get(branch) {
    Some(worker) => {
      self.assignments.remove(branch)
      self.loads[worker.to_int()] = self.loads[worker.to_int()] - 1
    }
    None => ()
  }
}
