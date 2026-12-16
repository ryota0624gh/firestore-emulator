pub(all) enum StructuredQuery_Direction {
  DIRECTION_UNSPECIFIED
  ASCENDING
  DESCENDING
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn StructuredQuery_Direction::to_enum(self : StructuredQuery_Direction) -> @lib.Enum {
  match self {
    StructuredQuery_Direction::DIRECTION_UNSPECIFIED => 0
    StructuredQuery_Direction::ASCENDING => 1
    StructuredQuery_Direction::DESCENDING => 2
    StructuredQuery_Direction::Unknown(value) => value
  }
}
pub fn StructuredQuery_Direction::from_enum(i : @lib.Enum) -> StructuredQuery_Direction {
  match i.0 {
    0 => StructuredQuery_Direction::DIRECTION_UNSPECIFIED
    1 => StructuredQuery_Direction::ASCENDING
    2 => StructuredQuery_Direction::DESCENDING
    _ => StructuredQuery_Direction::Unknown(i)
  }
}
pub impl Default for StructuredQuery_Direction with fn default() -> StructuredQuery_Direction {
  StructuredQuery_Direction::DIRECTION_UNSPECIFIED
}
pub impl @lib.Sized for StructuredQuery_Direction with fn size_of(self : StructuredQuery_Direction) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for StructuredQuery_Direction with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_Direction raise {
  match json {
    String("DIRECTION_UNSPECIFIED") => StructuredQuery_Direction::DIRECTION_UNSPECIFIED
    String("ASCENDING") => StructuredQuery_Direction::ASCENDING
    String("DESCENDING") => StructuredQuery_Direction::DESCENDING
    Number(0, ..) => StructuredQuery_Direction::DIRECTION_UNSPECIFIED
    Number(1, ..) => StructuredQuery_Direction::ASCENDING
    Number(2, ..) => StructuredQuery_Direction::DESCENDING
    Number(value, ..) =>
      if value.trunc() == value {
        StructuredQuery_Direction::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for StructuredQuery_Direction with fn to_json(self : StructuredQuery_Direction) -> Json {
  match self {
    StructuredQuery_Direction::DIRECTION_UNSPECIFIED => "DIRECTION_UNSPECIFIED"
    StructuredQuery_Direction::ASCENDING => "ASCENDING"
    StructuredQuery_Direction::DESCENDING => "DESCENDING"
    StructuredQuery_Direction::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_Direction with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_Direction with Eq::{not_equal}
pub extend StructuredQuery_Direction with Debug::{to_repr}
pub extend StructuredQuery_Direction with Default::{default}
pub extend StructuredQuery_Direction with @lib.Sized::{size_of}
pub extend StructuredQuery_Direction with ToJson::{to_json}
pub extend StructuredQuery_Direction with @json.FromJson::{from_json}
pub(all) struct StructuredQuery_CollectionSelector {
  mut collection_id : String
  mut all_descendants : Bool
} derive(Eq, Debug)
pub impl @lib.Sized for StructuredQuery_CollectionSelector with fn size_of(self) {
  let mut size = 0U
  if self.collection_id != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.collection_id))
  }
  if self.all_descendants != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.all_descendants))
  }
  size
}
pub impl Default for StructuredQuery_CollectionSelector with fn default() -> StructuredQuery_CollectionSelector {
  StructuredQuery_CollectionSelector::{
    collection_id : Default::default(),
    all_descendants : Default::default(),
  }
}
#alias(new, deprecated)
pub fn StructuredQuery_CollectionSelector::StructuredQuery_CollectionSelector(collection_id : String, all_descendants : Bool) -> StructuredQuery_CollectionSelector {
  StructuredQuery_CollectionSelector::{
    collection_id,
    all_descendants,
  }
}
pub impl @lib.Read for StructuredQuery_CollectionSelector with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredQuery_CollectionSelector raise {
  let msg : StructuredQuery_CollectionSelector = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, _) => msg.collection_id = reader |> @lib.read_string()
      (3, _) => msg.all_descendants = reader |> @lib.read_bool()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredQuery_CollectionSelector with fn write(self: StructuredQuery_CollectionSelector, writer : &@lib.Writer) -> Unit raise {
  if self.collection_id != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.collection_id)
  }
  if self.all_descendants != Default::default() {
  writer |> @lib.write_varint(24UL);
  writer |> @lib.write_bool(self.all_descendants)
  }
}
pub impl ToJson for StructuredQuery_CollectionSelector with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.collection_id != Default::default() {
  json["collectionId"] = ToJson::to_json(self.collection_id)
  }
  if self.all_descendants != Default::default() {
  json["allDescendants"] = ToJson::to_json(self.all_descendants)
  }
  Json::object(json)
}
pub impl @json.FromJson for StructuredQuery_CollectionSelector with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_CollectionSelector raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredQuery_CollectionSelector"))
  }
  let message : StructuredQuery_CollectionSelector = Default::default()
  for key, value in obj {
    match (key, value) {
      ("collectionId", value) => message.collection_id = @json.from_json(value, path~)
      ("allDescendants", value) => message.all_descendants = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredQuery_CollectionSelector with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredQuery_CollectionSelector raise {
  let msg : StructuredQuery_CollectionSelector = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, _) => msg.collection_id = reader |> @lib.async_read_string()
      (3, _) => msg.all_descendants = reader |> @lib.async_read_bool()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredQuery_CollectionSelector with fn write(self: StructuredQuery_CollectionSelector, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.collection_id != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.collection_id)
  }
  if self.all_descendants != Default::default() {
  writer |> @lib.async_write_varint(24UL);
  writer |> @lib.async_write_bool(self.all_descendants)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_CollectionSelector with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_CollectionSelector with Eq::{not_equal}
pub extend StructuredQuery_CollectionSelector with Debug::{to_repr}
pub extend StructuredQuery_CollectionSelector with Default::{default}
pub extend StructuredQuery_CollectionSelector with @lib.Sized::{size_of}
pub extend StructuredQuery_CollectionSelector with @lib.Read::{read, read_with_limit}
pub extend StructuredQuery_CollectionSelector with @lib.Write::{write}
pub extend StructuredQuery_CollectionSelector with ToJson::{to_json}
pub extend StructuredQuery_CollectionSelector with @json.FromJson::{from_json}
pub(all) struct StructuredQuery_Filter {
  mut filter_type : StructuredQuery_Filter_FilterType
} derive(Eq, Debug)
pub(all) enum StructuredQuery_Filter_FilterType {
  CompositeFilter(StructuredQuery_CompositeFilter)
  FieldFilter(StructuredQuery_FieldFilter)
  UnaryFilter(StructuredQuery_UnaryFilter)
  NotSet
} derive(Eq, Debug)
pub impl Default for StructuredQuery_Filter_FilterType with fn default() -> StructuredQuery_Filter_FilterType {
  NotSet
}
pub impl @json.FromJson for StructuredQuery_Filter_FilterType with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_Filter_FilterType raise {
  try { StructuredQuery_Filter_FilterType::CompositeFilter(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { StructuredQuery_Filter_FilterType::FieldFilter(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { StructuredQuery_Filter_FilterType::UnaryFilter(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
StructuredQuery_Filter_FilterType::NotSet
}
pub impl ToJson for StructuredQuery_Filter_FilterType with fn to_json(self : StructuredQuery_Filter_FilterType) -> Json {
  match self {
    StructuredQuery_Filter_FilterType::CompositeFilter(v) => ToJson::to_json(v)
    StructuredQuery_Filter_FilterType::FieldFilter(v) => ToJson::to_json(v)
    StructuredQuery_Filter_FilterType::UnaryFilter(v) => ToJson::to_json(v)
    StructuredQuery_Filter_FilterType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_Filter_FilterType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_Filter_FilterType with Eq::{not_equal}
pub extend StructuredQuery_Filter_FilterType with Debug::{to_repr}
pub extend StructuredQuery_Filter_FilterType with Default::{default}
pub extend StructuredQuery_Filter_FilterType with ToJson::{to_json}
pub extend StructuredQuery_Filter_FilterType with @json.FromJson::{from_json}
pub impl @lib.Sized for StructuredQuery_Filter with fn size_of(self) {
  let mut size = 0U
  match self.filter_type {
    CompositeFilter(v) => { size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v)) }
    FieldFilter(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    UnaryFilter(v) => { size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for StructuredQuery_Filter with fn default() -> StructuredQuery_Filter {
  StructuredQuery_Filter::{
    filter_type : StructuredQuery_Filter_FilterType::NotSet,
  }
}
#alias(new, deprecated)
pub fn StructuredQuery_Filter::StructuredQuery_Filter(filter_type?: StructuredQuery_Filter_FilterType = StructuredQuery_Filter_FilterType::NotSet) -> StructuredQuery_Filter {
  StructuredQuery_Filter::{
    filter_type,
  }
}
pub impl @lib.Read for StructuredQuery_Filter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredQuery_Filter raise {
  let msg : StructuredQuery_Filter = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.filter_type = (reader |> @lib.read_message() : StructuredQuery_CompositeFilter) |> StructuredQuery_Filter_FilterType::CompositeFilter
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.filter_type = (reader |> @lib.read_message() : StructuredQuery_FieldFilter) |> StructuredQuery_Filter_FilterType::FieldFilter
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.filter_type = (reader |> @lib.read_message() : StructuredQuery_UnaryFilter) |> StructuredQuery_Filter_FilterType::UnaryFilter
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredQuery_Filter with fn write(self: StructuredQuery_Filter, writer : &@lib.Writer) -> Unit raise {
  match self.filter_type {
    StructuredQuery_Filter_FilterType::CompositeFilter(v) => {
      writer |> @lib.write_varint(10UL)
      writer |> @lib.write_message(v)
     }
    StructuredQuery_Filter_FilterType::FieldFilter(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    StructuredQuery_Filter_FilterType::UnaryFilter(v) => {
      writer |> @lib.write_varint(26UL)
      writer |> @lib.write_message(v)
     }
    StructuredQuery_Filter_FilterType::NotSet => ()
  }
}
pub impl ToJson for StructuredQuery_Filter with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.filter_type {
    NotSet => ()
    CompositeFilter(v) => json["compositeFilter"] = ToJson::to_json(v)
    FieldFilter(v) => json["fieldFilter"] = ToJson::to_json(v)
    UnaryFilter(v) => json["unaryFilter"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for StructuredQuery_Filter with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_Filter raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredQuery_Filter"))
  }
  let message : StructuredQuery_Filter = Default::default()
  for key, value in obj {
    match (key, value) {
      ("compositeFilter", value) => message.filter_type = @json.from_json(value, path~)
      ("fieldFilter", value) => message.filter_type = @json.from_json(value, path~)
      ("unaryFilter", value) => message.filter_type = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredQuery_Filter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredQuery_Filter raise {
  let msg : StructuredQuery_Filter = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.filter_type = (reader |> @lib.async_read_message() : StructuredQuery_CompositeFilter) |> StructuredQuery_Filter_FilterType::CompositeFilter
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.filter_type = (reader |> @lib.async_read_message() : StructuredQuery_FieldFilter) |> StructuredQuery_Filter_FilterType::FieldFilter
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.filter_type = (reader |> @lib.async_read_message() : StructuredQuery_UnaryFilter) |> StructuredQuery_Filter_FilterType::UnaryFilter
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredQuery_Filter with fn write(self: StructuredQuery_Filter, writer : &@lib.AsyncWriter) -> Unit raise {
  match self.filter_type {
    StructuredQuery_Filter_FilterType::CompositeFilter(v) => {
      writer |> @lib.async_write_varint(10UL)
      writer |> @lib.async_write_message(v)
     }
    StructuredQuery_Filter_FilterType::FieldFilter(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    StructuredQuery_Filter_FilterType::UnaryFilter(v) => {
      writer |> @lib.async_write_varint(26UL)
      writer |> @lib.async_write_message(v)
     }
    StructuredQuery_Filter_FilterType::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_Filter with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_Filter with Eq::{not_equal}
pub extend StructuredQuery_Filter with Debug::{to_repr}
pub extend StructuredQuery_Filter with Default::{default}
pub extend StructuredQuery_Filter with @lib.Sized::{size_of}
pub extend StructuredQuery_Filter with @lib.Read::{read, read_with_limit}
pub extend StructuredQuery_Filter with @lib.Write::{write}
pub extend StructuredQuery_Filter with ToJson::{to_json}
pub extend StructuredQuery_Filter with @json.FromJson::{from_json}
pub(all) enum StructuredQuery_CompositeFilter_Operator {
  OPERATOR_UNSPECIFIED
  AND
  OR
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn StructuredQuery_CompositeFilter_Operator::to_enum(self : StructuredQuery_CompositeFilter_Operator) -> @lib.Enum {
  match self {
    StructuredQuery_CompositeFilter_Operator::OPERATOR_UNSPECIFIED => 0
    StructuredQuery_CompositeFilter_Operator::AND => 1
    StructuredQuery_CompositeFilter_Operator::OR => 2
    StructuredQuery_CompositeFilter_Operator::Unknown(value) => value
  }
}
pub fn StructuredQuery_CompositeFilter_Operator::from_enum(i : @lib.Enum) -> StructuredQuery_CompositeFilter_Operator {
  match i.0 {
    0 => StructuredQuery_CompositeFilter_Operator::OPERATOR_UNSPECIFIED
    1 => StructuredQuery_CompositeFilter_Operator::AND
    2 => StructuredQuery_CompositeFilter_Operator::OR
    _ => StructuredQuery_CompositeFilter_Operator::Unknown(i)
  }
}
pub impl Default for StructuredQuery_CompositeFilter_Operator with fn default() -> StructuredQuery_CompositeFilter_Operator {
  StructuredQuery_CompositeFilter_Operator::OPERATOR_UNSPECIFIED
}
pub impl @lib.Sized for StructuredQuery_CompositeFilter_Operator with fn size_of(self : StructuredQuery_CompositeFilter_Operator) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for StructuredQuery_CompositeFilter_Operator with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_CompositeFilter_Operator raise {
  match json {
    String("OPERATOR_UNSPECIFIED") => StructuredQuery_CompositeFilter_Operator::OPERATOR_UNSPECIFIED
    String("AND") => StructuredQuery_CompositeFilter_Operator::AND
    String("OR") => StructuredQuery_CompositeFilter_Operator::OR
    Number(0, ..) => StructuredQuery_CompositeFilter_Operator::OPERATOR_UNSPECIFIED
    Number(1, ..) => StructuredQuery_CompositeFilter_Operator::AND
    Number(2, ..) => StructuredQuery_CompositeFilter_Operator::OR
    Number(value, ..) =>
      if value.trunc() == value {
        StructuredQuery_CompositeFilter_Operator::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for StructuredQuery_CompositeFilter_Operator with fn to_json(self : StructuredQuery_CompositeFilter_Operator) -> Json {
  match self {
    StructuredQuery_CompositeFilter_Operator::OPERATOR_UNSPECIFIED => "OPERATOR_UNSPECIFIED"
    StructuredQuery_CompositeFilter_Operator::AND => "AND"
    StructuredQuery_CompositeFilter_Operator::OR => "OR"
    StructuredQuery_CompositeFilter_Operator::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_CompositeFilter_Operator with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_CompositeFilter_Operator with Eq::{not_equal}
pub extend StructuredQuery_CompositeFilter_Operator with Debug::{to_repr}
pub extend StructuredQuery_CompositeFilter_Operator with Default::{default}
pub extend StructuredQuery_CompositeFilter_Operator with @lib.Sized::{size_of}
pub extend StructuredQuery_CompositeFilter_Operator with ToJson::{to_json}
pub extend StructuredQuery_CompositeFilter_Operator with @json.FromJson::{from_json}
pub(all) struct StructuredQuery_CompositeFilter {
  mut op : StructuredQuery_CompositeFilter_Operator 
  mut filters : Array[StructuredQuery_Filter]
} derive(Eq, Debug)
pub impl @lib.Sized for StructuredQuery_CompositeFilter with fn size_of(self) {
  let mut size = 0U
  if self.op != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.op))
  }
  for s in self.filters {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  size
}
pub impl Default for StructuredQuery_CompositeFilter with fn default() -> StructuredQuery_CompositeFilter {
  StructuredQuery_CompositeFilter::{
    op : Default::default(),
    filters : [],
  }
}
#alias(new, deprecated)
pub fn StructuredQuery_CompositeFilter::StructuredQuery_CompositeFilter(op : StructuredQuery_CompositeFilter_Operator, filters : Array[StructuredQuery_Filter]) -> StructuredQuery_CompositeFilter {
  StructuredQuery_CompositeFilter::{
    op,
    filters,
  }
}
pub impl @lib.Read for StructuredQuery_CompositeFilter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredQuery_CompositeFilter raise {
  let msg : StructuredQuery_CompositeFilter = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.op = reader |> @lib.read_enum() |> StructuredQuery_CompositeFilter_Operator::from_enum
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.filters.push((reader |> @lib.read_message() : StructuredQuery_Filter))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredQuery_CompositeFilter with fn write(self: StructuredQuery_CompositeFilter, writer : &@lib.Writer) -> Unit raise {
  if self.op != Default::default() {
  writer |> @lib.write_varint(8UL);
  writer |> @lib.write_enum(self.op.to_enum())
  }
  for item in self.filters {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
}
pub impl ToJson for StructuredQuery_CompositeFilter with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.op != Default::default() {
  json["op"] = ToJson::to_json(self.op)
  }
  if self.filters != Default::default() {
  json["filters"] = ToJson::to_json(self.filters)
  }
  Json::object(json)
}
pub impl @json.FromJson for StructuredQuery_CompositeFilter with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_CompositeFilter raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredQuery_CompositeFilter"))
  }
  let message : StructuredQuery_CompositeFilter = Default::default()
  for key, value in obj {
    match (key, value) {
      ("op", value) => message.op = @json.from_json(value, path~)
      ("filters", Array(value)) => message.filters = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredQuery_CompositeFilter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredQuery_CompositeFilter raise {
  let msg : StructuredQuery_CompositeFilter = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.op = reader |> @lib.async_read_enum() |> StructuredQuery_CompositeFilter_Operator::from_enum
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.filters.push((reader |> @lib.async_read_message() : StructuredQuery_Filter))
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredQuery_CompositeFilter with fn write(self: StructuredQuery_CompositeFilter, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.op != Default::default() {
  writer |> @lib.async_write_varint(8UL);
  writer |> @lib.async_write_enum(self.op.to_enum())
  }
  for item in self.filters {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_CompositeFilter with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_CompositeFilter with Eq::{not_equal}
pub extend StructuredQuery_CompositeFilter with Debug::{to_repr}
pub extend StructuredQuery_CompositeFilter with Default::{default}
pub extend StructuredQuery_CompositeFilter with @lib.Sized::{size_of}
pub extend StructuredQuery_CompositeFilter with @lib.Read::{read, read_with_limit}
pub extend StructuredQuery_CompositeFilter with @lib.Write::{write}
pub extend StructuredQuery_CompositeFilter with ToJson::{to_json}
pub extend StructuredQuery_CompositeFilter with @json.FromJson::{from_json}
pub(all) enum StructuredQuery_FieldFilter_Operator {
  OPERATOR_UNSPECIFIED
  LESS_THAN
  LESS_THAN_OR_EQUAL
  GREATER_THAN
  GREATER_THAN_OR_EQUAL
  EQUAL
  NOT_EQUAL
  ARRAY_CONTAINS
  IN
  ARRAY_CONTAINS_ANY
  NOT_IN
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn StructuredQuery_FieldFilter_Operator::to_enum(self : StructuredQuery_FieldFilter_Operator) -> @lib.Enum {
  match self {
    StructuredQuery_FieldFilter_Operator::OPERATOR_UNSPECIFIED => 0
    StructuredQuery_FieldFilter_Operator::LESS_THAN => 1
    StructuredQuery_FieldFilter_Operator::LESS_THAN_OR_EQUAL => 2
    StructuredQuery_FieldFilter_Operator::GREATER_THAN => 3
    StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL => 4
    StructuredQuery_FieldFilter_Operator::EQUAL => 5
    StructuredQuery_FieldFilter_Operator::NOT_EQUAL => 6
    StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS => 7
    StructuredQuery_FieldFilter_Operator::IN => 8
    StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY => 9
    StructuredQuery_FieldFilter_Operator::NOT_IN => 10
    StructuredQuery_FieldFilter_Operator::Unknown(value) => value
  }
}
pub fn StructuredQuery_FieldFilter_Operator::from_enum(i : @lib.Enum) -> StructuredQuery_FieldFilter_Operator {
  match i.0 {
    0 => StructuredQuery_FieldFilter_Operator::OPERATOR_UNSPECIFIED
    1 => StructuredQuery_FieldFilter_Operator::LESS_THAN
    2 => StructuredQuery_FieldFilter_Operator::LESS_THAN_OR_EQUAL
    3 => StructuredQuery_FieldFilter_Operator::GREATER_THAN
    4 => StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL
    5 => StructuredQuery_FieldFilter_Operator::EQUAL
    6 => StructuredQuery_FieldFilter_Operator::NOT_EQUAL
    7 => StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS
    8 => StructuredQuery_FieldFilter_Operator::IN
    9 => StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY
    10 => StructuredQuery_FieldFilter_Operator::NOT_IN
    _ => StructuredQuery_FieldFilter_Operator::Unknown(i)
  }
}
pub impl Default for StructuredQuery_FieldFilter_Operator with fn default() -> StructuredQuery_FieldFilter_Operator {
  StructuredQuery_FieldFilter_Operator::OPERATOR_UNSPECIFIED
}
pub impl @lib.Sized for StructuredQuery_FieldFilter_Operator with fn size_of(self : StructuredQuery_FieldFilter_Operator) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for StructuredQuery_FieldFilter_Operator with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_FieldFilter_Operator raise {
  match json {
    String("OPERATOR_UNSPECIFIED") => StructuredQuery_FieldFilter_Operator::OPERATOR_UNSPECIFIED
    String("LESS_THAN") => StructuredQuery_FieldFilter_Operator::LESS_THAN
    String("LESS_THAN_OR_EQUAL") => StructuredQuery_FieldFilter_Operator::LESS_THAN_OR_EQUAL
    String("GREATER_THAN") => StructuredQuery_FieldFilter_Operator::GREATER_THAN
    String("GREATER_THAN_OR_EQUAL") => StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL
    String("EQUAL") => StructuredQuery_FieldFilter_Operator::EQUAL
    String("NOT_EQUAL") => StructuredQuery_FieldFilter_Operator::NOT_EQUAL
    String("ARRAY_CONTAINS") => StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS
    String("IN") => StructuredQuery_FieldFilter_Operator::IN
    String("ARRAY_CONTAINS_ANY") => StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY
    String("NOT_IN") => StructuredQuery_FieldFilter_Operator::NOT_IN
    Number(0, ..) => StructuredQuery_FieldFilter_Operator::OPERATOR_UNSPECIFIED
    Number(1, ..) => StructuredQuery_FieldFilter_Operator::LESS_THAN
    Number(2, ..) => StructuredQuery_FieldFilter_Operator::LESS_THAN_OR_EQUAL
    Number(3, ..) => StructuredQuery_FieldFilter_Operator::GREATER_THAN
    Number(4, ..) => StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL
    Number(5, ..) => StructuredQuery_FieldFilter_Operator::EQUAL
    Number(6, ..) => StructuredQuery_FieldFilter_Operator::NOT_EQUAL
    Number(7, ..) => StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS
    Number(8, ..) => StructuredQuery_FieldFilter_Operator::IN
    Number(9, ..) => StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY
    Number(10, ..) => StructuredQuery_FieldFilter_Operator::NOT_IN
    Number(value, ..) =>
      if value.trunc() == value {
        StructuredQuery_FieldFilter_Operator::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for StructuredQuery_FieldFilter_Operator with fn to_json(self : StructuredQuery_FieldFilter_Operator) -> Json {
  match self {
    StructuredQuery_FieldFilter_Operator::OPERATOR_UNSPECIFIED => "OPERATOR_UNSPECIFIED"
    StructuredQuery_FieldFilter_Operator::LESS_THAN => "LESS_THAN"
    StructuredQuery_FieldFilter_Operator::LESS_THAN_OR_EQUAL => "LESS_THAN_OR_EQUAL"
    StructuredQuery_FieldFilter_Operator::GREATER_THAN => "GREATER_THAN"
    StructuredQuery_FieldFilter_Operator::GREATER_THAN_OR_EQUAL => "GREATER_THAN_OR_EQUAL"
    StructuredQuery_FieldFilter_Operator::EQUAL => "EQUAL"
    StructuredQuery_FieldFilter_Operator::NOT_EQUAL => "NOT_EQUAL"
    StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS => "ARRAY_CONTAINS"
    StructuredQuery_FieldFilter_Operator::IN => "IN"
    StructuredQuery_FieldFilter_Operator::ARRAY_CONTAINS_ANY => "ARRAY_CONTAINS_ANY"
    StructuredQuery_FieldFilter_Operator::NOT_IN => "NOT_IN"
    StructuredQuery_FieldFilter_Operator::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_FieldFilter_Operator with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_FieldFilter_Operator with Eq::{not_equal}
pub extend StructuredQuery_FieldFilter_Operator with Debug::{to_repr}
pub extend StructuredQuery_FieldFilter_Operator with Default::{default}
pub extend StructuredQuery_FieldFilter_Operator with @lib.Sized::{size_of}
pub extend StructuredQuery_FieldFilter_Operator with ToJson::{to_json}
pub extend StructuredQuery_FieldFilter_Operator with @json.FromJson::{from_json}
pub(all) struct StructuredQuery_FieldFilter {
  mut field : StructuredQuery_FieldReference?
  mut op : StructuredQuery_FieldFilter_Operator 
  mut value : Value?
} derive(Eq, Debug)
pub impl @lib.Sized for StructuredQuery_FieldFilter with fn size_of(self) {
  let mut size = 0U
  if self.field is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.op != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.op))
  }
  if self.value is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  size
}
pub impl Default for StructuredQuery_FieldFilter with fn default() -> StructuredQuery_FieldFilter {
  StructuredQuery_FieldFilter::{
    field : None,
    op : Default::default(),
    value : None,
  }
}
#alias(new, deprecated)
pub fn StructuredQuery_FieldFilter::StructuredQuery_FieldFilter(field? : StructuredQuery_FieldReference, op : StructuredQuery_FieldFilter_Operator, value? : Value) -> StructuredQuery_FieldFilter {
  StructuredQuery_FieldFilter::{
    field,
    op,
    value,
  }
}
pub impl @lib.Read for StructuredQuery_FieldFilter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredQuery_FieldFilter raise {
  let msg : StructuredQuery_FieldFilter = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.field = (reader |> @lib.read_message() : StructuredQuery_FieldReference) |> Some
      (2, _) => msg.op = reader |> @lib.read_enum() |> StructuredQuery_FieldFilter_Operator::from_enum
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.read_message() : Value) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredQuery_FieldFilter with fn write(self: StructuredQuery_FieldFilter, writer : &@lib.Writer) -> Unit raise {
  if self.field is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  if self.op != Default::default() {
  writer |> @lib.write_varint(16UL);
  writer |> @lib.write_enum(self.op.to_enum())
  }
  if self.value is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for StructuredQuery_FieldFilter with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.field {
      Some(v) => json["field"] = ToJson::to_json(v)
      _ => ()
    }
  if self.op != Default::default() {
  json["op"] = ToJson::to_json(self.op)
  }
  match self.value {
      Some(v) => json["value"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for StructuredQuery_FieldFilter with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_FieldFilter raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredQuery_FieldFilter"))
  }
  let message : StructuredQuery_FieldFilter = Default::default()
  for key, value in obj {
    match (key, value) {
      ("field", value) => message.field = Some(@json.from_json(value, path~))
      ("op", value) => message.op = @json.from_json(value, path~)
      ("value", value) => message.value = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredQuery_FieldFilter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredQuery_FieldFilter raise {
  let msg : StructuredQuery_FieldFilter = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.field = (reader |> @lib.async_read_message() : StructuredQuery_FieldReference) |> Some
      (2, _) => msg.op = reader |> @lib.async_read_enum() |> StructuredQuery_FieldFilter_Operator::from_enum
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.value = (reader |> @lib.async_read_message() : Value) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredQuery_FieldFilter with fn write(self: StructuredQuery_FieldFilter, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.field is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  if self.op != Default::default() {
  writer |> @lib.async_write_varint(16UL);
  writer |> @lib.async_write_enum(self.op.to_enum())
  }
  if self.value is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_FieldFilter with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_FieldFilter with Eq::{not_equal}
pub extend StructuredQuery_FieldFilter with Debug::{to_repr}
pub extend StructuredQuery_FieldFilter with Default::{default}
pub extend StructuredQuery_FieldFilter with @lib.Sized::{size_of}
pub extend StructuredQuery_FieldFilter with @lib.Read::{read, read_with_limit}
pub extend StructuredQuery_FieldFilter with @lib.Write::{write}
pub extend StructuredQuery_FieldFilter with ToJson::{to_json}
pub extend StructuredQuery_FieldFilter with @json.FromJson::{from_json}
pub(all) enum StructuredQuery_UnaryFilter_Operator {
  OPERATOR_UNSPECIFIED
  IS_NAN
  IS_NULL
  IS_NOT_NAN
  IS_NOT_NULL
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn StructuredQuery_UnaryFilter_Operator::to_enum(self : StructuredQuery_UnaryFilter_Operator) -> @lib.Enum {
  match self {
    StructuredQuery_UnaryFilter_Operator::OPERATOR_UNSPECIFIED => 0
    StructuredQuery_UnaryFilter_Operator::IS_NAN => 2
    StructuredQuery_UnaryFilter_Operator::IS_NULL => 3
    StructuredQuery_UnaryFilter_Operator::IS_NOT_NAN => 4
    StructuredQuery_UnaryFilter_Operator::IS_NOT_NULL => 5
    StructuredQuery_UnaryFilter_Operator::Unknown(value) => value
  }
}
pub fn StructuredQuery_UnaryFilter_Operator::from_enum(i : @lib.Enum) -> StructuredQuery_UnaryFilter_Operator {
  match i.0 {
    0 => StructuredQuery_UnaryFilter_Operator::OPERATOR_UNSPECIFIED
    2 => StructuredQuery_UnaryFilter_Operator::IS_NAN
    3 => StructuredQuery_UnaryFilter_Operator::IS_NULL
    4 => StructuredQuery_UnaryFilter_Operator::IS_NOT_NAN
    5 => StructuredQuery_UnaryFilter_Operator::IS_NOT_NULL
    _ => StructuredQuery_UnaryFilter_Operator::Unknown(i)
  }
}
pub impl Default for StructuredQuery_UnaryFilter_Operator with fn default() -> StructuredQuery_UnaryFilter_Operator {
  StructuredQuery_UnaryFilter_Operator::OPERATOR_UNSPECIFIED
}
pub impl @lib.Sized for StructuredQuery_UnaryFilter_Operator with fn size_of(self : StructuredQuery_UnaryFilter_Operator) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for StructuredQuery_UnaryFilter_Operator with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_UnaryFilter_Operator raise {
  match json {
    String("OPERATOR_UNSPECIFIED") => StructuredQuery_UnaryFilter_Operator::OPERATOR_UNSPECIFIED
    String("IS_NAN") => StructuredQuery_UnaryFilter_Operator::IS_NAN
    String("IS_NULL") => StructuredQuery_UnaryFilter_Operator::IS_NULL
    String("IS_NOT_NAN") => StructuredQuery_UnaryFilter_Operator::IS_NOT_NAN
    String("IS_NOT_NULL") => StructuredQuery_UnaryFilter_Operator::IS_NOT_NULL
    Number(0, ..) => StructuredQuery_UnaryFilter_Operator::OPERATOR_UNSPECIFIED
    Number(2, ..) => StructuredQuery_UnaryFilter_Operator::IS_NAN
    Number(3, ..) => StructuredQuery_UnaryFilter_Operator::IS_NULL
    Number(4, ..) => StructuredQuery_UnaryFilter_Operator::IS_NOT_NAN
    Number(5, ..) => StructuredQuery_UnaryFilter_Operator::IS_NOT_NULL
    Number(value, ..) =>
      if value.trunc() == value {
        StructuredQuery_UnaryFilter_Operator::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for StructuredQuery_UnaryFilter_Operator with fn to_json(self : StructuredQuery_UnaryFilter_Operator) -> Json {
  match self {
    StructuredQuery_UnaryFilter_Operator::OPERATOR_UNSPECIFIED => "OPERATOR_UNSPECIFIED"
    StructuredQuery_UnaryFilter_Operator::IS_NAN => "IS_NAN"
    StructuredQuery_UnaryFilter_Operator::IS_NULL => "IS_NULL"
    StructuredQuery_UnaryFilter_Operator::IS_NOT_NAN => "IS_NOT_NAN"
    StructuredQuery_UnaryFilter_Operator::IS_NOT_NULL => "IS_NOT_NULL"
    StructuredQuery_UnaryFilter_Operator::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_UnaryFilter_Operator with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_UnaryFilter_Operator with Eq::{not_equal}
pub extend StructuredQuery_UnaryFilter_Operator with Debug::{to_repr}
pub extend StructuredQuery_UnaryFilter_Operator with Default::{default}
pub extend StructuredQuery_UnaryFilter_Operator with @lib.Sized::{size_of}
pub extend StructuredQuery_UnaryFilter_Operator with ToJson::{to_json}
pub extend StructuredQuery_UnaryFilter_Operator with @json.FromJson::{from_json}
pub(all) struct StructuredQuery_UnaryFilter {
  mut op : StructuredQuery_UnaryFilter_Operator 
  mut operand_type : StructuredQuery_UnaryFilter_OperandType
} derive(Eq, Debug)
pub(all) enum StructuredQuery_UnaryFilter_OperandType {
  Field(StructuredQuery_FieldReference)
  NotSet
} derive(Eq, Debug)
pub impl Default for StructuredQuery_UnaryFilter_OperandType with fn default() -> StructuredQuery_UnaryFilter_OperandType {
  NotSet
}
pub impl @json.FromJson for StructuredQuery_UnaryFilter_OperandType with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_UnaryFilter_OperandType raise {
  try { StructuredQuery_UnaryFilter_OperandType::Field(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
StructuredQuery_UnaryFilter_OperandType::NotSet
}
pub impl ToJson for StructuredQuery_UnaryFilter_OperandType with fn to_json(self : StructuredQuery_UnaryFilter_OperandType) -> Json {
  match self {
    StructuredQuery_UnaryFilter_OperandType::Field(v) => ToJson::to_json(v)
    StructuredQuery_UnaryFilter_OperandType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_UnaryFilter_OperandType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_UnaryFilter_OperandType with Eq::{not_equal}
pub extend StructuredQuery_UnaryFilter_OperandType with Debug::{to_repr}
pub extend StructuredQuery_UnaryFilter_OperandType with Default::{default}
pub extend StructuredQuery_UnaryFilter_OperandType with ToJson::{to_json}
pub extend StructuredQuery_UnaryFilter_OperandType with @json.FromJson::{from_json}
pub impl @lib.Sized for StructuredQuery_UnaryFilter with fn size_of(self) {
  let mut size = 0U
  if self.op != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.op))
  }
  match self.operand_type {
    Field(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for StructuredQuery_UnaryFilter with fn default() -> StructuredQuery_UnaryFilter {
  StructuredQuery_UnaryFilter::{
    op : Default::default(),
    operand_type : StructuredQuery_UnaryFilter_OperandType::NotSet,
  }
}
#alias(new, deprecated)
pub fn StructuredQuery_UnaryFilter::StructuredQuery_UnaryFilter(op : StructuredQuery_UnaryFilter_Operator, operand_type?: StructuredQuery_UnaryFilter_OperandType = StructuredQuery_UnaryFilter_OperandType::NotSet) -> StructuredQuery_UnaryFilter {
  StructuredQuery_UnaryFilter::{
    op,
    operand_type,
  }
}
pub impl @lib.Read for StructuredQuery_UnaryFilter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredQuery_UnaryFilter raise {
  let msg : StructuredQuery_UnaryFilter = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.op = reader |> @lib.read_enum() |> StructuredQuery_UnaryFilter_Operator::from_enum
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.operand_type = (reader |> @lib.read_message() : StructuredQuery_FieldReference) |> StructuredQuery_UnaryFilter_OperandType::Field
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredQuery_UnaryFilter with fn write(self: StructuredQuery_UnaryFilter, writer : &@lib.Writer) -> Unit raise {
  if self.op != Default::default() {
  writer |> @lib.write_varint(8UL);
  writer |> @lib.write_enum(self.op.to_enum())
  }
  match self.operand_type {
    StructuredQuery_UnaryFilter_OperandType::Field(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    StructuredQuery_UnaryFilter_OperandType::NotSet => ()
  }
}
pub impl ToJson for StructuredQuery_UnaryFilter with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.op != Default::default() {
  json["op"] = ToJson::to_json(self.op)
  }
  match self.operand_type {
    NotSet => ()
    Field(v) => json["field"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for StructuredQuery_UnaryFilter with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_UnaryFilter raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredQuery_UnaryFilter"))
  }
  let message : StructuredQuery_UnaryFilter = Default::default()
  for key, value in obj {
    match (key, value) {
      ("op", value) => message.op = @json.from_json(value, path~)
      ("field", value) => message.operand_type = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredQuery_UnaryFilter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredQuery_UnaryFilter raise {
  let msg : StructuredQuery_UnaryFilter = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.op = reader |> @lib.async_read_enum() |> StructuredQuery_UnaryFilter_Operator::from_enum
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.operand_type = (reader |> @lib.async_read_message() : StructuredQuery_FieldReference) |> StructuredQuery_UnaryFilter_OperandType::Field
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredQuery_UnaryFilter with fn write(self: StructuredQuery_UnaryFilter, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.op != Default::default() {
  writer |> @lib.async_write_varint(8UL);
  writer |> @lib.async_write_enum(self.op.to_enum())
  }
  match self.operand_type {
    StructuredQuery_UnaryFilter_OperandType::Field(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    StructuredQuery_UnaryFilter_OperandType::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_UnaryFilter with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_UnaryFilter with Eq::{not_equal}
pub extend StructuredQuery_UnaryFilter with Debug::{to_repr}
pub extend StructuredQuery_UnaryFilter with Default::{default}
pub extend StructuredQuery_UnaryFilter with @lib.Sized::{size_of}
pub extend StructuredQuery_UnaryFilter with @lib.Read::{read, read_with_limit}
pub extend StructuredQuery_UnaryFilter with @lib.Write::{write}
pub extend StructuredQuery_UnaryFilter with ToJson::{to_json}
pub extend StructuredQuery_UnaryFilter with @json.FromJson::{from_json}
pub(all) struct StructuredQuery_Order {
  mut field : StructuredQuery_FieldReference?
  mut direction : StructuredQuery_Direction 
} derive(Eq, Debug)
pub impl @lib.Sized for StructuredQuery_Order with fn size_of(self) {
  let mut size = 0U
  if self.field is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.direction != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.direction))
  }
  size
}
pub impl Default for StructuredQuery_Order with fn default() -> StructuredQuery_Order {
  StructuredQuery_Order::{
    field : None,
    direction : Default::default(),
  }
}
#alias(new, deprecated)
pub fn StructuredQuery_Order::StructuredQuery_Order(field? : StructuredQuery_FieldReference, direction : StructuredQuery_Direction) -> StructuredQuery_Order {
  StructuredQuery_Order::{
    field,
    direction,
  }
}
pub impl @lib.Read for StructuredQuery_Order with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredQuery_Order raise {
  let msg : StructuredQuery_Order = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.field = (reader |> @lib.read_message() : StructuredQuery_FieldReference) |> Some
      (2, _) => msg.direction = reader |> @lib.read_enum() |> StructuredQuery_Direction::from_enum
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredQuery_Order with fn write(self: StructuredQuery_Order, writer : &@lib.Writer) -> Unit raise {
  if self.field is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  if self.direction != Default::default() {
  writer |> @lib.write_varint(16UL);
  writer |> @lib.write_enum(self.direction.to_enum())
  }
}
pub impl ToJson for StructuredQuery_Order with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.field {
      Some(v) => json["field"] = ToJson::to_json(v)
      _ => ()
    }
  if self.direction != Default::default() {
  json["direction"] = ToJson::to_json(self.direction)
  }
  Json::object(json)
}
pub impl @json.FromJson for StructuredQuery_Order with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_Order raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredQuery_Order"))
  }
  let message : StructuredQuery_Order = Default::default()
  for key, value in obj {
    match (key, value) {
      ("field", value) => message.field = Some(@json.from_json(value, path~))
      ("direction", value) => message.direction = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredQuery_Order with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredQuery_Order raise {
  let msg : StructuredQuery_Order = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.field = (reader |> @lib.async_read_message() : StructuredQuery_FieldReference) |> Some
      (2, _) => msg.direction = reader |> @lib.async_read_enum() |> StructuredQuery_Direction::from_enum
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredQuery_Order with fn write(self: StructuredQuery_Order, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.field is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  if self.direction != Default::default() {
  writer |> @lib.async_write_varint(16UL);
  writer |> @lib.async_write_enum(self.direction.to_enum())
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_Order with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_Order with Eq::{not_equal}
pub extend StructuredQuery_Order with Debug::{to_repr}
pub extend StructuredQuery_Order with Default::{default}
pub extend StructuredQuery_Order with @lib.Sized::{size_of}
pub extend StructuredQuery_Order with @lib.Read::{read, read_with_limit}
pub extend StructuredQuery_Order with @lib.Write::{write}
pub extend StructuredQuery_Order with ToJson::{to_json}
pub extend StructuredQuery_Order with @json.FromJson::{from_json}
pub(all) struct StructuredQuery_FieldReference {
  mut field_path : String
} derive(Eq, Debug)
pub impl @lib.Sized for StructuredQuery_FieldReference with fn size_of(self) {
  let mut size = 0U
  if self.field_path != Default::default() {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(self.field_path))
  }
  size
}
pub impl Default for StructuredQuery_FieldReference with fn default() -> StructuredQuery_FieldReference {
  StructuredQuery_FieldReference::{
    field_path : Default::default(),
  }
}
#alias(new, deprecated)
pub fn StructuredQuery_FieldReference::StructuredQuery_FieldReference(field_path : String) -> StructuredQuery_FieldReference {
  StructuredQuery_FieldReference::{
    field_path,
  }
}
pub impl @lib.Read for StructuredQuery_FieldReference with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredQuery_FieldReference raise {
  let msg : StructuredQuery_FieldReference = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, _) => msg.field_path = reader |> @lib.read_string()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredQuery_FieldReference with fn write(self: StructuredQuery_FieldReference, writer : &@lib.Writer) -> Unit raise {
  if self.field_path != Default::default() {
  writer |> @lib.write_varint(18UL);
  writer |> @lib.write_string(self.field_path)
  }
}
pub impl ToJson for StructuredQuery_FieldReference with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.field_path != Default::default() {
  json["fieldPath"] = ToJson::to_json(self.field_path)
  }
  Json::object(json)
}
pub impl @json.FromJson for StructuredQuery_FieldReference with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_FieldReference raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredQuery_FieldReference"))
  }
  let message : StructuredQuery_FieldReference = Default::default()
  for key, value in obj {
    match (key, value) {
      ("fieldPath", value) => message.field_path = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredQuery_FieldReference with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredQuery_FieldReference raise {
  let msg : StructuredQuery_FieldReference = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, _) => msg.field_path = reader |> @lib.async_read_string()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredQuery_FieldReference with fn write(self: StructuredQuery_FieldReference, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.field_path != Default::default() {
  writer |> @lib.async_write_varint(18UL);
  writer |> @lib.async_write_string(self.field_path)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_FieldReference with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_FieldReference with Eq::{not_equal}
pub extend StructuredQuery_FieldReference with Debug::{to_repr}
pub extend StructuredQuery_FieldReference with Default::{default}
pub extend StructuredQuery_FieldReference with @lib.Sized::{size_of}
pub extend StructuredQuery_FieldReference with @lib.Read::{read, read_with_limit}
pub extend StructuredQuery_FieldReference with @lib.Write::{write}
pub extend StructuredQuery_FieldReference with ToJson::{to_json}
pub extend StructuredQuery_FieldReference with @json.FromJson::{from_json}
pub(all) struct StructuredQuery_Projection {
  mut fields : Array[StructuredQuery_FieldReference]
} derive(Eq, Debug)
pub impl @lib.Sized for StructuredQuery_Projection with fn size_of(self) {
  let mut size = 0U
  for s in self.fields {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  size
}
pub impl Default for StructuredQuery_Projection with fn default() -> StructuredQuery_Projection {
  StructuredQuery_Projection::{
    fields : [],
  }
}
#alias(new, deprecated)
pub fn StructuredQuery_Projection::StructuredQuery_Projection(fields : Array[StructuredQuery_FieldReference]) -> StructuredQuery_Projection {
  StructuredQuery_Projection::{
    fields,
  }
}
pub impl @lib.Read for StructuredQuery_Projection with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredQuery_Projection raise {
  let msg : StructuredQuery_Projection = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.fields.push((reader |> @lib.read_message() : StructuredQuery_FieldReference))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredQuery_Projection with fn write(self: StructuredQuery_Projection, writer : &@lib.Writer) -> Unit raise {
  for item in self.fields {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
}
pub impl ToJson for StructuredQuery_Projection with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.fields != Default::default() {
  json["fields"] = ToJson::to_json(self.fields)
  }
  Json::object(json)
}
pub impl @json.FromJson for StructuredQuery_Projection with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_Projection raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredQuery_Projection"))
  }
  let message : StructuredQuery_Projection = Default::default()
  for key, value in obj {
    match (key, value) {
      ("fields", Array(value)) => message.fields = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredQuery_Projection with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredQuery_Projection raise {
  let msg : StructuredQuery_Projection = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.fields.push((reader |> @lib.async_read_message() : StructuredQuery_FieldReference))
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredQuery_Projection with fn write(self: StructuredQuery_Projection, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.fields {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_Projection with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_Projection with Eq::{not_equal}
pub extend StructuredQuery_Projection with Debug::{to_repr}
pub extend StructuredQuery_Projection with Default::{default}
pub extend StructuredQuery_Projection with @lib.Sized::{size_of}
pub extend StructuredQuery_Projection with @lib.Read::{read, read_with_limit}
pub extend StructuredQuery_Projection with @lib.Write::{write}
pub extend StructuredQuery_Projection with ToJson::{to_json}
pub extend StructuredQuery_Projection with @json.FromJson::{from_json}
pub(all) enum StructuredQuery_FindNearest_DistanceMeasure {
  DISTANCE_MEASURE_UNSPECIFIED
  EUCLIDEAN
  COSINE
  DOT_PRODUCT
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn StructuredQuery_FindNearest_DistanceMeasure::to_enum(self : StructuredQuery_FindNearest_DistanceMeasure) -> @lib.Enum {
  match self {
    StructuredQuery_FindNearest_DistanceMeasure::DISTANCE_MEASURE_UNSPECIFIED => 0
    StructuredQuery_FindNearest_DistanceMeasure::EUCLIDEAN => 1
    StructuredQuery_FindNearest_DistanceMeasure::COSINE => 2
    StructuredQuery_FindNearest_DistanceMeasure::DOT_PRODUCT => 3
    StructuredQuery_FindNearest_DistanceMeasure::Unknown(value) => value
  }
}
pub fn StructuredQuery_FindNearest_DistanceMeasure::from_enum(i : @lib.Enum) -> StructuredQuery_FindNearest_DistanceMeasure {
  match i.0 {
    0 => StructuredQuery_FindNearest_DistanceMeasure::DISTANCE_MEASURE_UNSPECIFIED
    1 => StructuredQuery_FindNearest_DistanceMeasure::EUCLIDEAN
    2 => StructuredQuery_FindNearest_DistanceMeasure::COSINE
    3 => StructuredQuery_FindNearest_DistanceMeasure::DOT_PRODUCT
    _ => StructuredQuery_FindNearest_DistanceMeasure::Unknown(i)
  }
}
pub impl Default for StructuredQuery_FindNearest_DistanceMeasure with fn default() -> StructuredQuery_FindNearest_DistanceMeasure {
  StructuredQuery_FindNearest_DistanceMeasure::DISTANCE_MEASURE_UNSPECIFIED
}
pub impl @lib.Sized for StructuredQuery_FindNearest_DistanceMeasure with fn size_of(self : StructuredQuery_FindNearest_DistanceMeasure) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for StructuredQuery_FindNearest_DistanceMeasure with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_FindNearest_DistanceMeasure raise {
  match json {
    String("DISTANCE_MEASURE_UNSPECIFIED") => StructuredQuery_FindNearest_DistanceMeasure::DISTANCE_MEASURE_UNSPECIFIED
    String("EUCLIDEAN") => StructuredQuery_FindNearest_DistanceMeasure::EUCLIDEAN
    String("COSINE") => StructuredQuery_FindNearest_DistanceMeasure::COSINE
    String("DOT_PRODUCT") => StructuredQuery_FindNearest_DistanceMeasure::DOT_PRODUCT
    Number(0, ..) => StructuredQuery_FindNearest_DistanceMeasure::DISTANCE_MEASURE_UNSPECIFIED
    Number(1, ..) => StructuredQuery_FindNearest_DistanceMeasure::EUCLIDEAN
    Number(2, ..) => StructuredQuery_FindNearest_DistanceMeasure::COSINE
    Number(3, ..) => StructuredQuery_FindNearest_DistanceMeasure::DOT_PRODUCT
    Number(value, ..) =>
      if value.trunc() == value {
        StructuredQuery_FindNearest_DistanceMeasure::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for StructuredQuery_FindNearest_DistanceMeasure with fn to_json(self : StructuredQuery_FindNearest_DistanceMeasure) -> Json {
  match self {
    StructuredQuery_FindNearest_DistanceMeasure::DISTANCE_MEASURE_UNSPECIFIED => "DISTANCE_MEASURE_UNSPECIFIED"
    StructuredQuery_FindNearest_DistanceMeasure::EUCLIDEAN => "EUCLIDEAN"
    StructuredQuery_FindNearest_DistanceMeasure::COSINE => "COSINE"
    StructuredQuery_FindNearest_DistanceMeasure::DOT_PRODUCT => "DOT_PRODUCT"
    StructuredQuery_FindNearest_DistanceMeasure::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_FindNearest_DistanceMeasure with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_FindNearest_DistanceMeasure with Eq::{not_equal}
pub extend StructuredQuery_FindNearest_DistanceMeasure with Debug::{to_repr}
pub extend StructuredQuery_FindNearest_DistanceMeasure with Default::{default}
pub extend StructuredQuery_FindNearest_DistanceMeasure with @lib.Sized::{size_of}
pub extend StructuredQuery_FindNearest_DistanceMeasure with ToJson::{to_json}
pub extend StructuredQuery_FindNearest_DistanceMeasure with @json.FromJson::{from_json}
pub(all) struct StructuredQuery_FindNearest {
  mut vector_field : StructuredQuery_FieldReference?
  mut query_vector : Value?
  mut distance_measure : StructuredQuery_FindNearest_DistanceMeasure 
  mut limit : @protobuf.Int32Value?
  mut distance_result_field : String
  mut distance_threshold : @protobuf.DoubleValue?
} derive(Eq, Debug)
pub impl @lib.Sized for StructuredQuery_FindNearest with fn size_of(self) {
  let mut size = 0U
  if self.vector_field is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if self.query_vector is Some(v) {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v))
  }
  if self.distance_measure != Default::default() {
    size += @lib.size_of_field(3U, @lib.size_of(self.distance_measure))
  }
  if self.limit is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  if self.distance_result_field != Default::default() {
    size += @lib.size_of_length_delimited_field(5U, @lib.size_of(self.distance_result_field))
  }
  if self.distance_threshold is Some(v) {
    size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v))
  }
  size
}
pub impl Default for StructuredQuery_FindNearest with fn default() -> StructuredQuery_FindNearest {
  StructuredQuery_FindNearest::{
    vector_field : None,
    query_vector : None,
    distance_measure : Default::default(),
    limit : None,
    distance_result_field : Default::default(),
    distance_threshold : None,
  }
}
#alias(new, deprecated)
pub fn StructuredQuery_FindNearest::StructuredQuery_FindNearest(vector_field? : StructuredQuery_FieldReference, query_vector? : Value, distance_measure : StructuredQuery_FindNearest_DistanceMeasure, limit? : @protobuf.Int32Value, distance_result_field : String, distance_threshold? : @protobuf.DoubleValue) -> StructuredQuery_FindNearest {
  StructuredQuery_FindNearest::{
    vector_field,
    query_vector,
    distance_measure,
    limit,
    distance_result_field,
    distance_threshold,
  }
}
pub impl @lib.Read for StructuredQuery_FindNearest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredQuery_FindNearest raise {
  let msg : StructuredQuery_FindNearest = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.vector_field = (reader |> @lib.read_message() : StructuredQuery_FieldReference) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.query_vector = (reader |> @lib.read_message() : Value) |> Some
      (3, _) => msg.distance_measure = reader |> @lib.read_enum() |> StructuredQuery_FindNearest_DistanceMeasure::from_enum
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.limit = (reader |> @lib.read_message() : @protobuf.Int32Value) |> Some
      (5, _) => msg.distance_result_field = reader |> @lib.read_string()
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.distance_threshold = (reader |> @lib.read_message() : @protobuf.DoubleValue) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredQuery_FindNearest with fn write(self: StructuredQuery_FindNearest, writer : &@lib.Writer) -> Unit raise {
  if self.vector_field is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  if self.query_vector is Some(v) {
    writer |> @lib.write_varint(18UL);
    writer |> @lib.write_message(v)
  }
  if self.distance_measure != Default::default() {
  writer |> @lib.write_varint(24UL);
  writer |> @lib.write_enum(self.distance_measure.to_enum())
  }
  if self.limit is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
  if self.distance_result_field != Default::default() {
  writer |> @lib.write_varint(42UL);
  writer |> @lib.write_string(self.distance_result_field)
  }
  if self.distance_threshold is Some(v) {
    writer |> @lib.write_varint(50UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for StructuredQuery_FindNearest with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.vector_field {
      Some(v) => json["vectorField"] = ToJson::to_json(v)
      _ => ()
    }
  match self.query_vector {
      Some(v) => json["queryVector"] = ToJson::to_json(v)
      _ => ()
    }
  if self.distance_measure != Default::default() {
  json["distanceMeasure"] = ToJson::to_json(self.distance_measure)
  }
  match self.limit {
      Some(v) => json["limit"] = ToJson::to_json(v)
      _ => ()
    }
  if self.distance_result_field != Default::default() {
  json["distanceResultField"] = ToJson::to_json(self.distance_result_field)
  }
  match self.distance_threshold {
      Some(v) => json["distanceThreshold"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for StructuredQuery_FindNearest with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery_FindNearest raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredQuery_FindNearest"))
  }
  let message : StructuredQuery_FindNearest = Default::default()
  for key, value in obj {
    match (key, value) {
      ("vectorField", value) => message.vector_field = Some(@json.from_json(value, path~))
      ("queryVector", value) => message.query_vector = Some(@json.from_json(value, path~))
      ("distanceMeasure", value) => message.distance_measure = @json.from_json(value, path~)
      ("limit", value) => message.limit = Some(@json.from_json(value, path~))
      ("distanceResultField", value) => message.distance_result_field = @json.from_json(value, path~)
      ("distanceThreshold", value) => message.distance_threshold = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredQuery_FindNearest with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredQuery_FindNearest raise {
  let msg : StructuredQuery_FindNearest = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.vector_field = (reader |> @lib.async_read_message() : StructuredQuery_FieldReference) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.query_vector = (reader |> @lib.async_read_message() : Value) |> Some
      (3, _) => msg.distance_measure = reader |> @lib.async_read_enum() |> StructuredQuery_FindNearest_DistanceMeasure::from_enum
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.limit = (reader |> @lib.async_read_message() : @protobuf.Int32Value) |> Some
      (5, _) => msg.distance_result_field = reader |> @lib.async_read_string()
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.distance_threshold = (reader |> @lib.async_read_message() : @protobuf.DoubleValue) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredQuery_FindNearest with fn write(self: StructuredQuery_FindNearest, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.vector_field is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  if self.query_vector is Some(v) {
    writer |> @lib.async_write_varint(18UL);
    writer |> @lib.async_write_message(v)
  }
  if self.distance_measure != Default::default() {
  writer |> @lib.async_write_varint(24UL);
  writer |> @lib.async_write_enum(self.distance_measure.to_enum())
  }
  if self.limit is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
  if self.distance_result_field != Default::default() {
  writer |> @lib.async_write_varint(42UL);
  writer |> @lib.async_write_string(self.distance_result_field)
  }
  if self.distance_threshold is Some(v) {
    writer |> @lib.async_write_varint(50UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery_FindNearest with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery_FindNearest with Eq::{not_equal}
pub extend StructuredQuery_FindNearest with Debug::{to_repr}
pub extend StructuredQuery_FindNearest with Default::{default}
pub extend StructuredQuery_FindNearest with @lib.Sized::{size_of}
pub extend StructuredQuery_FindNearest with @lib.Read::{read, read_with_limit}
pub extend StructuredQuery_FindNearest with @lib.Write::{write}
pub extend StructuredQuery_FindNearest with ToJson::{to_json}
pub extend StructuredQuery_FindNearest with @json.FromJson::{from_json}
pub(all) struct StructuredQuery {
  mut select : StructuredQuery_Projection?
  mut from : Array[StructuredQuery_CollectionSelector]
  mut where_ : StructuredQuery_Filter?
  mut order_by : Array[StructuredQuery_Order]
  mut start_at : Cursor?
  mut end_at : Cursor?
  mut offset : Int
  mut limit : @protobuf.Int32Value?
  mut find_nearest : StructuredQuery_FindNearest?
} derive(Eq, Debug)
pub impl @lib.Sized for StructuredQuery with fn size_of(self) {
  let mut size = 0U
  if self.select is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  for s in self.from {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  if self.where_ is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  for s in self.order_by {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(s))
  }
  if self.start_at is Some(v) {
    size += @lib.size_of_length_delimited_field(7U, @lib.size_of(v))
  }
  if self.end_at is Some(v) {
    size += @lib.size_of_length_delimited_field(8U, @lib.size_of(v))
  }
  if self.offset != Default::default() {
    size += @lib.size_of_field(6U, @lib.size_of(self.offset))
  }
  if self.limit is Some(v) {
    size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v))
  }
  if self.find_nearest is Some(v) {
    size += @lib.size_of_length_delimited_field(9U, @lib.size_of(v))
  }
  size
}
pub impl Default for StructuredQuery with fn default() -> StructuredQuery {
  StructuredQuery::{
    select : None,
    from : [],
    where_ : None,
    order_by : [],
    start_at : None,
    end_at : None,
    offset : Default::default(),
    limit : None,
    find_nearest : None,
  }
}
#alias(new, deprecated)
pub fn StructuredQuery::StructuredQuery(select? : StructuredQuery_Projection, from : Array[StructuredQuery_CollectionSelector], where_? : StructuredQuery_Filter, order_by : Array[StructuredQuery_Order], start_at? : Cursor, end_at? : Cursor, offset : Int, limit? : @protobuf.Int32Value, find_nearest? : StructuredQuery_FindNearest) -> StructuredQuery {
  StructuredQuery::{
    select,
    from,
    where_,
    order_by,
    start_at,
    end_at,
    offset,
    limit,
    find_nearest,
  }
}
pub impl @lib.Read for StructuredQuery with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredQuery raise {
  let msg : StructuredQuery = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.select = (reader |> @lib.read_message() : StructuredQuery_Projection) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.from.push((reader |> @lib.read_message() : StructuredQuery_CollectionSelector))
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.where_ = (reader |> @lib.read_message() : StructuredQuery_Filter) |> Some
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.order_by.push((reader |> @lib.read_message() : StructuredQuery_Order))
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.start_at = (reader |> @lib.read_message() : Cursor) |> Some
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.end_at = (reader |> @lib.read_message() : Cursor) |> Some
      (6, _) => msg.offset = reader |> @lib.read_int32()
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.limit = (reader |> @lib.read_message() : @protobuf.Int32Value) |> Some
      (9, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.find_nearest = (reader |> @lib.read_message() : StructuredQuery_FindNearest) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredQuery with fn write(self: StructuredQuery, writer : &@lib.Writer) -> Unit raise {
  if self.select is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  for item in self.from {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
  if self.where_ is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
  for item in self.order_by {
    writer |> @lib.write_varint(34UL)
    writer |> @lib.write_message(item)
  }
  if self.start_at is Some(v) {
    writer |> @lib.write_varint(58UL);
    writer |> @lib.write_message(v)
  }
  if self.end_at is Some(v) {
    writer |> @lib.write_varint(66UL);
    writer |> @lib.write_message(v)
  }
  if self.offset != Default::default() {
  writer |> @lib.write_varint(48UL);
  writer |> @lib.write_int32(self.offset)
  }
  if self.limit is Some(v) {
    writer |> @lib.write_varint(42UL);
    writer |> @lib.write_message(v)
  }
  if self.find_nearest is Some(v) {
    writer |> @lib.write_varint(74UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for StructuredQuery with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.select {
      Some(v) => json["select"] = ToJson::to_json(v)
      _ => ()
    }
  if self.from != Default::default() {
  json["from"] = ToJson::to_json(self.from)
  }
  match self.where_ {
      Some(v) => json["where"] = ToJson::to_json(v)
      _ => ()
    }
  if self.order_by != Default::default() {
  json["orderBy"] = ToJson::to_json(self.order_by)
  }
  match self.start_at {
      Some(v) => json["startAt"] = ToJson::to_json(v)
      _ => ()
    }
  match self.end_at {
      Some(v) => json["endAt"] = ToJson::to_json(v)
      _ => ()
    }
  if self.offset != Default::default() {
  json["offset"] = ToJson::to_json(self.offset)
  }
  match self.limit {
      Some(v) => json["limit"] = ToJson::to_json(v)
      _ => ()
    }
  match self.find_nearest {
      Some(v) => json["findNearest"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for StructuredQuery with fn from_json(json: Json, path: @json.JsonPath) -> StructuredQuery raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredQuery"))
  }
  let message : StructuredQuery = Default::default()
  for key, value in obj {
    match (key, value) {
      ("select", value) => message.select = Some(@json.from_json(value, path~))
      ("from", Array(value)) => message.from = value.map(v => 
@json.from_json(v, path~))
      ("where", value) => message.where_ = Some(@json.from_json(value, path~))
      ("orderBy", Array(value)) => message.order_by = value.map(v => 
@json.from_json(v, path~))
      ("startAt", value) => message.start_at = Some(@json.from_json(value, path~))
      ("endAt", value) => message.end_at = Some(@json.from_json(value, path~))
      ("offset", value) => message.offset = @json.from_json(value, path~)
      ("limit", value) => message.limit = Some(@json.from_json(value, path~))
      ("findNearest", value) => message.find_nearest = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredQuery with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredQuery raise {
  let msg : StructuredQuery = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.select = (reader |> @lib.async_read_message() : StructuredQuery_Projection) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.from.push((reader |> @lib.async_read_message() : StructuredQuery_CollectionSelector))
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.where_ = (reader |> @lib.async_read_message() : StructuredQuery_Filter) |> Some
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.order_by.push((reader |> @lib.async_read_message() : StructuredQuery_Order))
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.start_at = (reader |> @lib.async_read_message() : Cursor) |> Some
      (8, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.end_at = (reader |> @lib.async_read_message() : Cursor) |> Some
      (6, _) => msg.offset = reader |> @lib.async_read_int32()
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.limit = (reader |> @lib.async_read_message() : @protobuf.Int32Value) |> Some
      (9, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.find_nearest = (reader |> @lib.async_read_message() : StructuredQuery_FindNearest) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredQuery with fn write(self: StructuredQuery, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.select is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  for item in self.from {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
  if self.where_ is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
  for item in self.order_by {
    writer |> @lib.async_write_varint(34UL)
    writer |> @lib.async_write_message(item)
  }
  if self.start_at is Some(v) {
    writer |> @lib.async_write_varint(58UL);
    writer |> @lib.async_write_message(v)
  }
  if self.end_at is Some(v) {
    writer |> @lib.async_write_varint(66UL);
    writer |> @lib.async_write_message(v)
  }
  if self.offset != Default::default() {
  writer |> @lib.async_write_varint(48UL);
  writer |> @lib.async_write_int32(self.offset)
  }
  if self.limit is Some(v) {
    writer |> @lib.async_write_varint(42UL);
    writer |> @lib.async_write_message(v)
  }
  if self.find_nearest is Some(v) {
    writer |> @lib.async_write_varint(74UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredQuery with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredQuery with Eq::{not_equal}
pub extend StructuredQuery with Debug::{to_repr}
pub extend StructuredQuery with Default::{default}
pub extend StructuredQuery with @lib.Sized::{size_of}
pub extend StructuredQuery with @lib.Read::{read, read_with_limit}
pub extend StructuredQuery with @lib.Write::{write}
pub extend StructuredQuery with ToJson::{to_json}
pub extend StructuredQuery with @json.FromJson::{from_json}
pub(all) struct StructuredAggregationQuery_Aggregation_Count {
  mut up_to : @protobuf.Int64Value?
} derive(Eq, Debug)
pub impl @lib.Sized for StructuredAggregationQuery_Aggregation_Count with fn size_of(self) {
  let mut size = 0U
  if self.up_to is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  size
}
pub impl Default for StructuredAggregationQuery_Aggregation_Count with fn default() -> StructuredAggregationQuery_Aggregation_Count {
  StructuredAggregationQuery_Aggregation_Count::{
    up_to : None,
  }
}
#alias(new, deprecated)
pub fn StructuredAggregationQuery_Aggregation_Count::StructuredAggregationQuery_Aggregation_Count(up_to? : @protobuf.Int64Value) -> StructuredAggregationQuery_Aggregation_Count {
  StructuredAggregationQuery_Aggregation_Count::{
    up_to,
  }
}
pub impl @lib.Read for StructuredAggregationQuery_Aggregation_Count with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredAggregationQuery_Aggregation_Count raise {
  let msg : StructuredAggregationQuery_Aggregation_Count = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.up_to = (reader |> @lib.read_message() : @protobuf.Int64Value) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredAggregationQuery_Aggregation_Count with fn write(self: StructuredAggregationQuery_Aggregation_Count, writer : &@lib.Writer) -> Unit raise {
  if self.up_to is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for StructuredAggregationQuery_Aggregation_Count with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.up_to {
      Some(v) => json["upTo"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for StructuredAggregationQuery_Aggregation_Count with fn from_json(json: Json, path: @json.JsonPath) -> StructuredAggregationQuery_Aggregation_Count raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredAggregationQuery_Aggregation_Count"))
  }
  let message : StructuredAggregationQuery_Aggregation_Count = Default::default()
  for key, value in obj {
    match (key, value) {
      ("upTo", value) => message.up_to = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredAggregationQuery_Aggregation_Count with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredAggregationQuery_Aggregation_Count raise {
  let msg : StructuredAggregationQuery_Aggregation_Count = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.up_to = (reader |> @lib.async_read_message() : @protobuf.Int64Value) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredAggregationQuery_Aggregation_Count with fn write(self: StructuredAggregationQuery_Aggregation_Count, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.up_to is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredAggregationQuery_Aggregation_Count with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredAggregationQuery_Aggregation_Count with Eq::{not_equal}
pub extend StructuredAggregationQuery_Aggregation_Count with Debug::{to_repr}
pub extend StructuredAggregationQuery_Aggregation_Count with Default::{default}
pub extend StructuredAggregationQuery_Aggregation_Count with @lib.Sized::{size_of}
pub extend StructuredAggregationQuery_Aggregation_Count with @lib.Read::{read, read_with_limit}
pub extend StructuredAggregationQuery_Aggregation_Count with @lib.Write::{write}
pub extend StructuredAggregationQuery_Aggregation_Count with ToJson::{to_json}
pub extend StructuredAggregationQuery_Aggregation_Count with @json.FromJson::{from_json}
pub(all) struct StructuredAggregationQuery_Aggregation_Sum {
  mut field : StructuredQuery_FieldReference?
} derive(Eq, Debug)
pub impl @lib.Sized for StructuredAggregationQuery_Aggregation_Sum with fn size_of(self) {
  let mut size = 0U
  if self.field is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  size
}
pub impl Default for StructuredAggregationQuery_Aggregation_Sum with fn default() -> StructuredAggregationQuery_Aggregation_Sum {
  StructuredAggregationQuery_Aggregation_Sum::{
    field : None,
  }
}
#alias(new, deprecated)
pub fn StructuredAggregationQuery_Aggregation_Sum::StructuredAggregationQuery_Aggregation_Sum(field? : StructuredQuery_FieldReference) -> StructuredAggregationQuery_Aggregation_Sum {
  StructuredAggregationQuery_Aggregation_Sum::{
    field,
  }
}
pub impl @lib.Read for StructuredAggregationQuery_Aggregation_Sum with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredAggregationQuery_Aggregation_Sum raise {
  let msg : StructuredAggregationQuery_Aggregation_Sum = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.field = (reader |> @lib.read_message() : StructuredQuery_FieldReference) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredAggregationQuery_Aggregation_Sum with fn write(self: StructuredAggregationQuery_Aggregation_Sum, writer : &@lib.Writer) -> Unit raise {
  if self.field is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for StructuredAggregationQuery_Aggregation_Sum with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.field {
      Some(v) => json["field"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for StructuredAggregationQuery_Aggregation_Sum with fn from_json(json: Json, path: @json.JsonPath) -> StructuredAggregationQuery_Aggregation_Sum raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredAggregationQuery_Aggregation_Sum"))
  }
  let message : StructuredAggregationQuery_Aggregation_Sum = Default::default()
  for key, value in obj {
    match (key, value) {
      ("field", value) => message.field = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredAggregationQuery_Aggregation_Sum with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredAggregationQuery_Aggregation_Sum raise {
  let msg : StructuredAggregationQuery_Aggregation_Sum = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.field = (reader |> @lib.async_read_message() : StructuredQuery_FieldReference) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredAggregationQuery_Aggregation_Sum with fn write(self: StructuredAggregationQuery_Aggregation_Sum, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.field is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredAggregationQuery_Aggregation_Sum with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredAggregationQuery_Aggregation_Sum with Eq::{not_equal}
pub extend StructuredAggregationQuery_Aggregation_Sum with Debug::{to_repr}
pub extend StructuredAggregationQuery_Aggregation_Sum with Default::{default}
pub extend StructuredAggregationQuery_Aggregation_Sum with @lib.Sized::{size_of}
pub extend StructuredAggregationQuery_Aggregation_Sum with @lib.Read::{read, read_with_limit}
pub extend StructuredAggregationQuery_Aggregation_Sum with @lib.Write::{write}
pub extend StructuredAggregationQuery_Aggregation_Sum with ToJson::{to_json}
pub extend StructuredAggregationQuery_Aggregation_Sum with @json.FromJson::{from_json}
pub(all) struct StructuredAggregationQuery_Aggregation_Avg {
  mut field : StructuredQuery_FieldReference?
} derive(Eq, Debug)
pub impl @lib.Sized for StructuredAggregationQuery_Aggregation_Avg with fn size_of(self) {
  let mut size = 0U
  if self.field is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  size
}
pub impl Default for StructuredAggregationQuery_Aggregation_Avg with fn default() -> StructuredAggregationQuery_Aggregation_Avg {
  StructuredAggregationQuery_Aggregation_Avg::{
    field : None,
  }
}
#alias(new, deprecated)
pub fn StructuredAggregationQuery_Aggregation_Avg::StructuredAggregationQuery_Aggregation_Avg(field? : StructuredQuery_FieldReference) -> StructuredAggregationQuery_Aggregation_Avg {
  StructuredAggregationQuery_Aggregation_Avg::{
    field,
  }
}
pub impl @lib.Read for StructuredAggregationQuery_Aggregation_Avg with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredAggregationQuery_Aggregation_Avg raise {
  let msg : StructuredAggregationQuery_Aggregation_Avg = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.field = (reader |> @lib.read_message() : StructuredQuery_FieldReference) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredAggregationQuery_Aggregation_Avg with fn write(self: StructuredAggregationQuery_Aggregation_Avg, writer : &@lib.Writer) -> Unit raise {
  if self.field is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for StructuredAggregationQuery_Aggregation_Avg with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.field {
      Some(v) => json["field"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for StructuredAggregationQuery_Aggregation_Avg with fn from_json(json: Json, path: @json.JsonPath) -> StructuredAggregationQuery_Aggregation_Avg raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredAggregationQuery_Aggregation_Avg"))
  }
  let message : StructuredAggregationQuery_Aggregation_Avg = Default::default()
  for key, value in obj {
    match (key, value) {
      ("field", value) => message.field = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredAggregationQuery_Aggregation_Avg with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredAggregationQuery_Aggregation_Avg raise {
  let msg : StructuredAggregationQuery_Aggregation_Avg = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.field = (reader |> @lib.async_read_message() : StructuredQuery_FieldReference) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredAggregationQuery_Aggregation_Avg with fn write(self: StructuredAggregationQuery_Aggregation_Avg, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.field is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend StructuredAggregationQuery_Aggregation_Avg with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredAggregationQuery_Aggregation_Avg with Eq::{not_equal}
pub extend StructuredAggregationQuery_Aggregation_Avg with Debug::{to_repr}
pub extend StructuredAggregationQuery_Aggregation_Avg with Default::{default}
pub extend StructuredAggregationQuery_Aggregation_Avg with @lib.Sized::{size_of}
pub extend StructuredAggregationQuery_Aggregation_Avg with @lib.Read::{read, read_with_limit}
pub extend StructuredAggregationQuery_Aggregation_Avg with @lib.Write::{write}
pub extend StructuredAggregationQuery_Aggregation_Avg with ToJson::{to_json}
pub extend StructuredAggregationQuery_Aggregation_Avg with @json.FromJson::{from_json}
pub(all) struct StructuredAggregationQuery_Aggregation {
  mut alias_ : String
  mut operator : StructuredAggregationQuery_Aggregation_Operator
} derive(Eq, Debug)
pub(all) enum StructuredAggregationQuery_Aggregation_Operator {
  Count(StructuredAggregationQuery_Aggregation_Count)
  Sum(StructuredAggregationQuery_Aggregation_Sum)
  Avg(StructuredAggregationQuery_Aggregation_Avg)
  NotSet
} derive(Eq, Debug)
pub impl Default for StructuredAggregationQuery_Aggregation_Operator with fn default() -> StructuredAggregationQuery_Aggregation_Operator {
  NotSet
}
pub impl @json.FromJson for StructuredAggregationQuery_Aggregation_Operator with fn from_json(json: Json, path: @json.JsonPath) -> StructuredAggregationQuery_Aggregation_Operator raise {
  try { StructuredAggregationQuery_Aggregation_Operator::Count(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { StructuredAggregationQuery_Aggregation_Operator::Sum(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { StructuredAggregationQuery_Aggregation_Operator::Avg(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
StructuredAggregationQuery_Aggregation_Operator::NotSet
}
pub impl ToJson for StructuredAggregationQuery_Aggregation_Operator with fn to_json(self : StructuredAggregationQuery_Aggregation_Operator) -> Json {
  match self {
    StructuredAggregationQuery_Aggregation_Operator::Count(v) => ToJson::to_json(v)
    StructuredAggregationQuery_Aggregation_Operator::Sum(v) => ToJson::to_json(v)
    StructuredAggregationQuery_Aggregation_Operator::Avg(v) => ToJson::to_json(v)
    StructuredAggregationQuery_Aggregation_Operator::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend StructuredAggregationQuery_Aggregation_Operator with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredAggregationQuery_Aggregation_Operator with Eq::{not_equal}
pub extend StructuredAggregationQuery_Aggregation_Operator with Debug::{to_repr}
pub extend StructuredAggregationQuery_Aggregation_Operator with Default::{default}
pub extend StructuredAggregationQuery_Aggregation_Operator with ToJson::{to_json}
pub extend StructuredAggregationQuery_Aggregation_Operator with @json.FromJson::{from_json}
pub impl @lib.Sized for StructuredAggregationQuery_Aggregation with fn size_of(self) {
  let mut size = 0U
  if self.alias_ != Default::default() {
    size += @lib.size_of_length_delimited_field(7U, @lib.size_of(self.alias_))
  }
  match self.operator {
    Count(v) => { size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v)) }
    Sum(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    Avg(v) => { size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for StructuredAggregationQuery_Aggregation with fn default() -> StructuredAggregationQuery_Aggregation {
  StructuredAggregationQuery_Aggregation::{
    alias_ : Default::default(),
    operator : StructuredAggregationQuery_Aggregation_Operator::NotSet,
  }
}
#alias(new, deprecated)
pub fn StructuredAggregationQuery_Aggregation::StructuredAggregationQuery_Aggregation(alias_ : String, operator?: StructuredAggregationQuery_Aggregation_Operator = StructuredAggregationQuery_Aggregation_Operator::NotSet) -> StructuredAggregationQuery_Aggregation {
  StructuredAggregationQuery_Aggregation::{
    alias_,
    operator,
  }
}
pub impl @lib.Read for StructuredAggregationQuery_Aggregation with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredAggregationQuery_Aggregation raise {
  let msg : StructuredAggregationQuery_Aggregation = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (7, _) => msg.alias_ = reader |> @lib.read_string()
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.operator = (reader |> @lib.read_message() : StructuredAggregationQuery_Aggregation_Count) |> StructuredAggregationQuery_Aggregation_Operator::Count
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.operator = (reader |> @lib.read_message() : StructuredAggregationQuery_Aggregation_Sum) |> StructuredAggregationQuery_Aggregation_Operator::Sum
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.operator = (reader |> @lib.read_message() : StructuredAggregationQuery_Aggregation_Avg) |> StructuredAggregationQuery_Aggregation_Operator::Avg
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredAggregationQuery_Aggregation with fn write(self: StructuredAggregationQuery_Aggregation, writer : &@lib.Writer) -> Unit raise {
  if self.alias_ != Default::default() {
  writer |> @lib.write_varint(58UL);
  writer |> @lib.write_string(self.alias_)
  }
  match self.operator {
    StructuredAggregationQuery_Aggregation_Operator::Count(v) => {
      writer |> @lib.write_varint(10UL)
      writer |> @lib.write_message(v)
     }
    StructuredAggregationQuery_Aggregation_Operator::Sum(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_message(v)
     }
    StructuredAggregationQuery_Aggregation_Operator::Avg(v) => {
      writer |> @lib.write_varint(26UL)
      writer |> @lib.write_message(v)
     }
    StructuredAggregationQuery_Aggregation_Operator::NotSet => ()
  }
}
pub impl ToJson for StructuredAggregationQuery_Aggregation with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.alias_ != Default::default() {
  json["alias"] = ToJson::to_json(self.alias_)
  }
  match self.operator {
    NotSet => ()
    Count(v) => json["count"] = ToJson::to_json(v)
    Sum(v) => json["sum"] = ToJson::to_json(v)
    Avg(v) => json["avg"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for StructuredAggregationQuery_Aggregation with fn from_json(json: Json, path: @json.JsonPath) -> StructuredAggregationQuery_Aggregation raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredAggregationQuery_Aggregation"))
  }
  let message : StructuredAggregationQuery_Aggregation = Default::default()
  for key, value in obj {
    match (key, value) {
      ("alias", value) => message.alias_ = @json.from_json(value, path~)
      ("count", value) => message.operator = @json.from_json(value, path~)
      ("sum", value) => message.operator = @json.from_json(value, path~)
      ("avg", value) => message.operator = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredAggregationQuery_Aggregation with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredAggregationQuery_Aggregation raise {
  let msg : StructuredAggregationQuery_Aggregation = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (7, _) => msg.alias_ = reader |> @lib.async_read_string()
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.operator = (reader |> @lib.async_read_message() : StructuredAggregationQuery_Aggregation_Count) |> StructuredAggregationQuery_Aggregation_Operator::Count
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.operator = (reader |> @lib.async_read_message() : StructuredAggregationQuery_Aggregation_Sum) |> StructuredAggregationQuery_Aggregation_Operator::Sum
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.operator = (reader |> @lib.async_read_message() : StructuredAggregationQuery_Aggregation_Avg) |> StructuredAggregationQuery_Aggregation_Operator::Avg
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredAggregationQuery_Aggregation with fn write(self: StructuredAggregationQuery_Aggregation, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.alias_ != Default::default() {
  writer |> @lib.async_write_varint(58UL);
  writer |> @lib.async_write_string(self.alias_)
  }
  match self.operator {
    StructuredAggregationQuery_Aggregation_Operator::Count(v) => {
      writer |> @lib.async_write_varint(10UL)
      writer |> @lib.async_write_message(v)
     }
    StructuredAggregationQuery_Aggregation_Operator::Sum(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_message(v)
     }
    StructuredAggregationQuery_Aggregation_Operator::Avg(v) => {
      writer |> @lib.async_write_varint(26UL)
      writer |> @lib.async_write_message(v)
     }
    StructuredAggregationQuery_Aggregation_Operator::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend StructuredAggregationQuery_Aggregation with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredAggregationQuery_Aggregation with Eq::{not_equal}
pub extend StructuredAggregationQuery_Aggregation with Debug::{to_repr}
pub extend StructuredAggregationQuery_Aggregation with Default::{default}
pub extend StructuredAggregationQuery_Aggregation with @lib.Sized::{size_of}
pub extend StructuredAggregationQuery_Aggregation with @lib.Read::{read, read_with_limit}
pub extend StructuredAggregationQuery_Aggregation with @lib.Write::{write}
pub extend StructuredAggregationQuery_Aggregation with ToJson::{to_json}
pub extend StructuredAggregationQuery_Aggregation with @json.FromJson::{from_json}
pub(all) struct StructuredAggregationQuery {
  mut aggregations : Array[StructuredAggregationQuery_Aggregation]
  mut query_type : StructuredAggregationQuery_QueryType
} derive(Eq, Debug)
pub(all) enum StructuredAggregationQuery_QueryType {
  StructuredQuery(StructuredQuery)
  NotSet
} derive(Eq, Debug)
pub impl Default for StructuredAggregationQuery_QueryType with fn default() -> StructuredAggregationQuery_QueryType {
  NotSet
}
pub impl @json.FromJson for StructuredAggregationQuery_QueryType with fn from_json(json: Json, path: @json.JsonPath) -> StructuredAggregationQuery_QueryType raise {
  try { StructuredAggregationQuery_QueryType::StructuredQuery(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
StructuredAggregationQuery_QueryType::NotSet
}
pub impl ToJson for StructuredAggregationQuery_QueryType with fn to_json(self : StructuredAggregationQuery_QueryType) -> Json {
  match self {
    StructuredAggregationQuery_QueryType::StructuredQuery(v) => ToJson::to_json(v)
    StructuredAggregationQuery_QueryType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend StructuredAggregationQuery_QueryType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredAggregationQuery_QueryType with Eq::{not_equal}
pub extend StructuredAggregationQuery_QueryType with Debug::{to_repr}
pub extend StructuredAggregationQuery_QueryType with Default::{default}
pub extend StructuredAggregationQuery_QueryType with ToJson::{to_json}
pub extend StructuredAggregationQuery_QueryType with @json.FromJson::{from_json}
pub impl @lib.Sized for StructuredAggregationQuery with fn size_of(self) {
  let mut size = 0U
  for s in self.aggregations {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(s))
  }
  match self.query_type {
    StructuredQuery(v) => { size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for StructuredAggregationQuery with fn default() -> StructuredAggregationQuery {
  StructuredAggregationQuery::{
    aggregations : [],
    query_type : StructuredAggregationQuery_QueryType::NotSet,
  }
}
#alias(new, deprecated)
pub fn StructuredAggregationQuery::StructuredAggregationQuery(aggregations : Array[StructuredAggregationQuery_Aggregation], query_type?: StructuredAggregationQuery_QueryType = StructuredAggregationQuery_QueryType::NotSet) -> StructuredAggregationQuery {
  StructuredAggregationQuery::{
    aggregations,
    query_type,
  }
}
pub impl @lib.Read for StructuredAggregationQuery with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> StructuredAggregationQuery raise {
  let msg : StructuredAggregationQuery = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.aggregations.push((reader |> @lib.read_message() : StructuredAggregationQuery_Aggregation))
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.query_type = (reader |> @lib.read_message() : StructuredQuery) |> StructuredAggregationQuery_QueryType::StructuredQuery
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for StructuredAggregationQuery with fn write(self: StructuredAggregationQuery, writer : &@lib.Writer) -> Unit raise {
  for item in self.aggregations {
    writer |> @lib.write_varint(26UL)
    writer |> @lib.write_message(item)
  }
  match self.query_type {
    StructuredAggregationQuery_QueryType::StructuredQuery(v) => {
      writer |> @lib.write_varint(10UL)
      writer |> @lib.write_message(v)
     }
    StructuredAggregationQuery_QueryType::NotSet => ()
  }
}
pub impl ToJson for StructuredAggregationQuery with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.aggregations != Default::default() {
  json["aggregations"] = ToJson::to_json(self.aggregations)
  }
  match self.query_type {
    NotSet => ()
    StructuredQuery(v) => json["structuredQuery"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for StructuredAggregationQuery with fn from_json(json: Json, path: @json.JsonPath) -> StructuredAggregationQuery raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for StructuredAggregationQuery"))
  }
  let message : StructuredAggregationQuery = Default::default()
  for key, value in obj {
    match (key, value) {
      ("aggregations", Array(value)) => message.aggregations = value.map(v => 
@json.from_json(v, path~))
      ("structuredQuery", value) => message.query_type = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for StructuredAggregationQuery with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> StructuredAggregationQuery raise {
  let msg : StructuredAggregationQuery = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.aggregations.push((reader |> @lib.async_read_message() : StructuredAggregationQuery_Aggregation))
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.query_type = (reader |> @lib.async_read_message() : StructuredQuery) |> StructuredAggregationQuery_QueryType::StructuredQuery
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for StructuredAggregationQuery with fn write(self: StructuredAggregationQuery, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.aggregations {
    writer |> @lib.async_write_varint(26UL)
    writer |> @lib.async_write_message(item)
  }
  match self.query_type {
    StructuredAggregationQuery_QueryType::StructuredQuery(v) => {
      writer |> @lib.async_write_varint(10UL)
      writer |> @lib.async_write_message(v)
     }
    StructuredAggregationQuery_QueryType::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend StructuredAggregationQuery with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend StructuredAggregationQuery with Eq::{not_equal}
pub extend StructuredAggregationQuery with Debug::{to_repr}
pub extend StructuredAggregationQuery with Default::{default}
pub extend StructuredAggregationQuery with @lib.Sized::{size_of}
pub extend StructuredAggregationQuery with @lib.Read::{read, read_with_limit}
pub extend StructuredAggregationQuery with @lib.Write::{write}
pub extend StructuredAggregationQuery with ToJson::{to_json}
pub extend StructuredAggregationQuery with @json.FromJson::{from_json}
pub(all) struct Cursor {
  mut values : Array[Value]
  mut before : Bool
} derive(Eq, Debug)
pub impl @lib.Sized for Cursor with fn size_of(self) {
  let mut size = 0U
  for s in self.values {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(s))
  }
  if self.before != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.before))
  }
  size
}
pub impl Default for Cursor with fn default() -> Cursor {
  Cursor::{
    values : [],
    before : Default::default(),
  }
}
#alias(new, deprecated)
pub fn Cursor::Cursor(values : Array[Value], before : Bool) -> Cursor {
  Cursor::{
    values,
    before,
  }
}
pub impl @lib.Read for Cursor with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Cursor raise {
  let msg : Cursor = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.values.push((reader |> @lib.read_message() : Value))
      (2, _) => msg.before = reader |> @lib.read_bool()
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Cursor with fn write(self: Cursor, writer : &@lib.Writer) -> Unit raise {
  for item in self.values {
    writer |> @lib.write_varint(10UL)
    writer |> @lib.write_message(item)
  }
  if self.before != Default::default() {
  writer |> @lib.write_varint(16UL);
  writer |> @lib.write_bool(self.before)
  }
}
pub impl ToJson for Cursor with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.values != Default::default() {
  json["values"] = ToJson::to_json(self.values)
  }
  if self.before != Default::default() {
  json["before"] = ToJson::to_json(self.before)
  }
  Json::object(json)
}
pub impl @json.FromJson for Cursor with fn from_json(json: Json, path: @json.JsonPath) -> Cursor raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Cursor"))
  }
  let message : Cursor = Default::default()
  for key, value in obj {
    match (key, value) {
      ("values", Array(value)) => message.values = value.map(v => 
@json.from_json(v, path~))
      ("before", value) => message.before = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Cursor with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Cursor raise {
  let msg : Cursor = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.values.push((reader |> @lib.async_read_message() : Value))
      (2, _) => msg.before = reader |> @lib.async_read_bool()
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Cursor with fn write(self: Cursor, writer : &@lib.AsyncWriter) -> Unit raise {
  for item in self.values {
    writer |> @lib.async_write_varint(10UL)
    writer |> @lib.async_write_message(item)
  }
  if self.before != Default::default() {
  writer |> @lib.async_write_varint(16UL);
  writer |> @lib.async_write_bool(self.before)
  }
}
#deprecated("Use `==` instead")
pub extend Cursor with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Cursor with Eq::{not_equal}
pub extend Cursor with Debug::{to_repr}
pub extend Cursor with Default::{default}
pub extend Cursor with @lib.Sized::{size_of}
pub extend Cursor with @lib.Read::{read, read_with_limit}
pub extend Cursor with @lib.Write::{write}
pub extend Cursor with ToJson::{to_json}
pub extend Cursor with @json.FromJson::{from_json}
