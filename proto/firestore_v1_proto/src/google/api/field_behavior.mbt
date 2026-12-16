pub(all) enum FieldBehavior {
  FIELD_BEHAVIOR_UNSPECIFIED
  OPTIONAL
  REQUIRED
  OUTPUT_ONLY
  INPUT_ONLY
  IMMUTABLE
  UNORDERED_LIST
  NON_EMPTY_DEFAULT
  IDENTIFIER
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn FieldBehavior::to_enum(self : FieldBehavior) -> @lib.Enum {
  match self {
    FieldBehavior::FIELD_BEHAVIOR_UNSPECIFIED => 0
    FieldBehavior::OPTIONAL => 1
    FieldBehavior::REQUIRED => 2
    FieldBehavior::OUTPUT_ONLY => 3
    FieldBehavior::INPUT_ONLY => 4
    FieldBehavior::IMMUTABLE => 5
    FieldBehavior::UNORDERED_LIST => 6
    FieldBehavior::NON_EMPTY_DEFAULT => 7
    FieldBehavior::IDENTIFIER => 8
    FieldBehavior::Unknown(value) => value
  }
}
pub fn FieldBehavior::from_enum(i : @lib.Enum) -> FieldBehavior {
  match i.0 {
    0 => FieldBehavior::FIELD_BEHAVIOR_UNSPECIFIED
    1 => FieldBehavior::OPTIONAL
    2 => FieldBehavior::REQUIRED
    3 => FieldBehavior::OUTPUT_ONLY
    4 => FieldBehavior::INPUT_ONLY
    5 => FieldBehavior::IMMUTABLE
    6 => FieldBehavior::UNORDERED_LIST
    7 => FieldBehavior::NON_EMPTY_DEFAULT
    8 => FieldBehavior::IDENTIFIER
    _ => FieldBehavior::Unknown(i)
  }
}
pub impl Default for FieldBehavior with fn default() -> FieldBehavior {
  FieldBehavior::FIELD_BEHAVIOR_UNSPECIFIED
}
pub impl @lib.Sized for FieldBehavior with fn size_of(self : FieldBehavior) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for FieldBehavior with fn from_json(json: Json, path: @json.JsonPath) -> FieldBehavior raise {
  match json {
    String("FIELD_BEHAVIOR_UNSPECIFIED") => FieldBehavior::FIELD_BEHAVIOR_UNSPECIFIED
    String("OPTIONAL") => FieldBehavior::OPTIONAL
    String("REQUIRED") => FieldBehavior::REQUIRED
    String("OUTPUT_ONLY") => FieldBehavior::OUTPUT_ONLY
    String("INPUT_ONLY") => FieldBehavior::INPUT_ONLY
    String("IMMUTABLE") => FieldBehavior::IMMUTABLE
    String("UNORDERED_LIST") => FieldBehavior::UNORDERED_LIST
    String("NON_EMPTY_DEFAULT") => FieldBehavior::NON_EMPTY_DEFAULT
    String("IDENTIFIER") => FieldBehavior::IDENTIFIER
    Number(0, ..) => FieldBehavior::FIELD_BEHAVIOR_UNSPECIFIED
    Number(1, ..) => FieldBehavior::OPTIONAL
    Number(2, ..) => FieldBehavior::REQUIRED
    Number(3, ..) => FieldBehavior::OUTPUT_ONLY
    Number(4, ..) => FieldBehavior::INPUT_ONLY
    Number(5, ..) => FieldBehavior::IMMUTABLE
    Number(6, ..) => FieldBehavior::UNORDERED_LIST
    Number(7, ..) => FieldBehavior::NON_EMPTY_DEFAULT
    Number(8, ..) => FieldBehavior::IDENTIFIER
    Number(value, ..) =>
      if value.trunc() == value {
        FieldBehavior::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for FieldBehavior with fn to_json(self : FieldBehavior) -> Json {
  match self {
    FieldBehavior::FIELD_BEHAVIOR_UNSPECIFIED => "FIELD_BEHAVIOR_UNSPECIFIED"
    FieldBehavior::OPTIONAL => "OPTIONAL"
    FieldBehavior::REQUIRED => "REQUIRED"
    FieldBehavior::OUTPUT_ONLY => "OUTPUT_ONLY"
    FieldBehavior::INPUT_ONLY => "INPUT_ONLY"
    FieldBehavior::IMMUTABLE => "IMMUTABLE"
    FieldBehavior::UNORDERED_LIST => "UNORDERED_LIST"
    FieldBehavior::NON_EMPTY_DEFAULT => "NON_EMPTY_DEFAULT"
    FieldBehavior::IDENTIFIER => "IDENTIFIER"
    FieldBehavior::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend FieldBehavior with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend FieldBehavior with Eq::{not_equal}
pub extend FieldBehavior with Debug::{to_repr}
pub extend FieldBehavior with Default::{default}
pub extend FieldBehavior with @lib.Sized::{size_of}
pub extend FieldBehavior with ToJson::{to_json}
pub extend FieldBehavior with @json.FromJson::{from_json}
