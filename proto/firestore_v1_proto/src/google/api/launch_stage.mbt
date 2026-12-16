pub(all) enum LaunchStage {
  LAUNCH_STAGE_UNSPECIFIED
  UNIMPLEMENTED
  PRELAUNCH
  EARLY_ACCESS
  ALPHA
  BETA
  GA
  DEPRECATED
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn LaunchStage::to_enum(self : LaunchStage) -> @lib.Enum {
  match self {
    LaunchStage::LAUNCH_STAGE_UNSPECIFIED => 0
    LaunchStage::UNIMPLEMENTED => 6
    LaunchStage::PRELAUNCH => 7
    LaunchStage::EARLY_ACCESS => 1
    LaunchStage::ALPHA => 2
    LaunchStage::BETA => 3
    LaunchStage::GA => 4
    LaunchStage::DEPRECATED => 5
    LaunchStage::Unknown(value) => value
  }
}
pub fn LaunchStage::from_enum(i : @lib.Enum) -> LaunchStage {
  match i.0 {
    0 => LaunchStage::LAUNCH_STAGE_UNSPECIFIED
    6 => LaunchStage::UNIMPLEMENTED
    7 => LaunchStage::PRELAUNCH
    1 => LaunchStage::EARLY_ACCESS
    2 => LaunchStage::ALPHA
    3 => LaunchStage::BETA
    4 => LaunchStage::GA
    5 => LaunchStage::DEPRECATED
    _ => LaunchStage::Unknown(i)
  }
}
pub impl Default for LaunchStage with fn default() -> LaunchStage {
  LaunchStage::LAUNCH_STAGE_UNSPECIFIED
}
pub impl @lib.Sized for LaunchStage with fn size_of(self : LaunchStage) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for LaunchStage with fn from_json(json: Json, path: @json.JsonPath) -> LaunchStage raise {
  match json {
    String("LAUNCH_STAGE_UNSPECIFIED") => LaunchStage::LAUNCH_STAGE_UNSPECIFIED
    String("UNIMPLEMENTED") => LaunchStage::UNIMPLEMENTED
    String("PRELAUNCH") => LaunchStage::PRELAUNCH
    String("EARLY_ACCESS") => LaunchStage::EARLY_ACCESS
    String("ALPHA") => LaunchStage::ALPHA
    String("BETA") => LaunchStage::BETA
    String("GA") => LaunchStage::GA
    String("DEPRECATED") => LaunchStage::DEPRECATED
    Number(0, ..) => LaunchStage::LAUNCH_STAGE_UNSPECIFIED
    Number(6, ..) => LaunchStage::UNIMPLEMENTED
    Number(7, ..) => LaunchStage::PRELAUNCH
    Number(1, ..) => LaunchStage::EARLY_ACCESS
    Number(2, ..) => LaunchStage::ALPHA
    Number(3, ..) => LaunchStage::BETA
    Number(4, ..) => LaunchStage::GA
    Number(5, ..) => LaunchStage::DEPRECATED
    Number(value, ..) =>
      if value.trunc() == value {
        LaunchStage::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for LaunchStage with fn to_json(self : LaunchStage) -> Json {
  match self {
    LaunchStage::LAUNCH_STAGE_UNSPECIFIED => "LAUNCH_STAGE_UNSPECIFIED"
    LaunchStage::UNIMPLEMENTED => "UNIMPLEMENTED"
    LaunchStage::PRELAUNCH => "PRELAUNCH"
    LaunchStage::EARLY_ACCESS => "EARLY_ACCESS"
    LaunchStage::ALPHA => "ALPHA"
    LaunchStage::BETA => "BETA"
    LaunchStage::GA => "GA"
    LaunchStage::DEPRECATED => "DEPRECATED"
    LaunchStage::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend LaunchStage with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend LaunchStage with Eq::{not_equal}
pub extend LaunchStage with Debug::{to_repr}
pub extend LaunchStage with Default::{default}
pub extend LaunchStage with @lib.Sized::{size_of}
pub extend LaunchStage with ToJson::{to_json}
pub extend LaunchStage with @json.FromJson::{from_json}
