pub(all) struct Write {
  mut update_mask : DocumentMask?
  mut update_transforms : Array[DocumentTransform_FieldTransform]
  mut current_document : Precondition?
  mut operation : Write_Operation
} derive(Eq, Debug)
pub(all) enum Write_Operation {
  Update(Document)
  Delete(String)
  Transform(DocumentTransform)
  NotSet
} derive(Eq, Debug)
pub impl Default for Write_Operation with fn default() -> Write_Operation {
  NotSet
}
pub impl @json.FromJson for Write_Operation with fn from_json(json: Json, path: @json.JsonPath) -> Write_Operation raise {
  try { Write_Operation::Update(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Write_Operation::Delete(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { Write_Operation::Transform(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
Write_Operation::NotSet
}
pub impl ToJson for Write_Operation with fn to_json(self : Write_Operation) -> Json {
  match self {
    Write_Operation::Update(v) => ToJson::to_json(v)
    Write_Operation::Delete(v) => ToJson::to_json(v)
    Write_Operation::Transform(v) => ToJson::to_json(v)
    Write_Operation::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend Write_Operation with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Write_Operation with Eq::{not_equal}
pub extend Write_Operation with Debug::{to_repr}
pub extend Write_Operation with Default::{default}
pub extend Write_Operation with ToJson::{to_json}
pub extend Write_Operation with @json.FromJson::{from_json}
pub impl @lib.Sized for Write with fn size_of(self) {
  let mut size = 0U
  if self.update_mask is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  for s in self.update_transforms {
    size += @lib.size_of_length_delimited_field(7U, @lib.size_of(s))
  }
  if self.current_document is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  match self.operation {
    Update(v) => { size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v)) }
    Delete(v) => { size += @lib.size_of_length_delimited_field(2U, @lib.size_of(v)) }
    Transform(v) => { size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for Write with fn default() -> Write {
  Write::{
    update_mask : None,
    update_transforms : [],
    current_document : None,
    operation : Write_Operation::NotSet,
  }
}
#alias(new, deprecated)
pub fn Write::Write(update_mask? : DocumentMask, update_transforms : Array[DocumentTransform_FieldTransform], current_document? : Precondition, operation?: Write_Operation = Write_Operation::NotSet) -> Write {
  Write::{
    update_mask,
    update_transforms,
    current_document,
    operation,
  }
}
pub impl @lib.Read for Write with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> Write raise {
  let msg : Write = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.update_mask = (reader |> @lib.read_message() : DocumentMask) |> Some
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.update_transforms.push((reader |> @lib.read_message() : DocumentTransform_FieldTransform))
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.current_document = (reader |> @lib.read_message() : Precondition) |> Some
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.operation = (reader |> @lib.read_message() : Document) |> Write_Operation::Update
      (2, _) => msg.operation = reader |> @lib.read_string() |> Write_Operation::Delete
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.operation = (reader |> @lib.read_message() : DocumentTransform) |> Write_Operation::Transform
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for Write with fn write(self: Write, writer : &@lib.Writer) -> Unit raise {
  if self.update_mask is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
  for item in self.update_transforms {
    writer |> @lib.write_varint(58UL)
    writer |> @lib.write_message(item)
  }
  if self.current_document is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
  match self.operation {
    Write_Operation::Update(v) => {
      writer |> @lib.write_varint(10UL)
      writer |> @lib.write_message(v)
     }
    Write_Operation::Delete(v) => {
      writer |> @lib.write_varint(18UL)
      writer |> @lib.write_string(v)
     }
    Write_Operation::Transform(v) => {
      writer |> @lib.write_varint(50UL)
      writer |> @lib.write_message(v)
     }
    Write_Operation::NotSet => ()
  }
}
pub impl ToJson for Write with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.update_mask {
      Some(v) => json["updateMask"] = ToJson::to_json(v)
      _ => ()
    }
  if self.update_transforms != Default::default() {
  json["updateTransforms"] = ToJson::to_json(self.update_transforms)
  }
  match self.current_document {
      Some(v) => json["currentDocument"] = ToJson::to_json(v)
      _ => ()
    }
  match self.operation {
    NotSet => ()
    Update(v) => json["update"] = ToJson::to_json(v)
    Delete(v) => json["delete"] = ToJson::to_json(v)
    Transform(v) => json["transform"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for Write with fn from_json(json: Json, path: @json.JsonPath) -> Write raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for Write"))
  }
  let message : Write = Default::default()
  for key, value in obj {
    match (key, value) {
      ("updateMask", value) => message.update_mask = Some(@json.from_json(value, path~))
      ("updateTransforms", Array(value)) => message.update_transforms = value.map(v => 
@json.from_json(v, path~))
      ("currentDocument", value) => message.current_document = Some(@json.from_json(value, path~))
      ("update", value) => message.operation = @json.from_json(value, path~)
      ("delete", value) => message.operation = @json.from_json(value, path~)
      ("transform", value) => message.operation = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for Write with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> Write raise {
  let msg : Write = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.update_mask = (reader |> @lib.async_read_message() : DocumentMask) |> Some
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.update_transforms.push((reader |> @lib.async_read_message() : DocumentTransform_FieldTransform))
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.current_document = (reader |> @lib.async_read_message() : Precondition) |> Some
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.operation = (reader |> @lib.async_read_message() : Document) |> Write_Operation::Update
      (2, _) => msg.operation = reader |> @lib.async_read_string() |> Write_Operation::Delete
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.operation = (reader |> @lib.async_read_message() : DocumentTransform) |> Write_Operation::Transform
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for Write with fn write(self: Write, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.update_mask is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
  for item in self.update_transforms {
    writer |> @lib.async_write_varint(58UL)
    writer |> @lib.async_write_message(item)
  }
  if self.current_document is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
  match self.operation {
    Write_Operation::Update(v) => {
      writer |> @lib.async_write_varint(10UL)
      writer |> @lib.async_write_message(v)
     }
    Write_Operation::Delete(v) => {
      writer |> @lib.async_write_varint(18UL)
      writer |> @lib.async_write_string(v)
     }
    Write_Operation::Transform(v) => {
      writer |> @lib.async_write_varint(50UL)
      writer |> @lib.async_write_message(v)
     }
    Write_Operation::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend Write with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend Write with Eq::{not_equal}
pub extend Write with Debug::{to_repr}
pub extend Write with Default::{default}
pub extend Write with @lib.Sized::{size_of}
pub extend Write with @lib.Read::{read, read_with_limit}
pub extend Write with @lib.Write::{write}
pub extend Write with ToJson::{to_json}
pub extend Write with @json.FromJson::{from_json}
pub(all) enum DocumentTransform_FieldTransform_ServerValue {
  SERVER_VALUE_UNSPECIFIED
  REQUEST_TIME
  Unknown(@lib.Enum)
} derive(Eq, Debug)
pub fn DocumentTransform_FieldTransform_ServerValue::to_enum(self : DocumentTransform_FieldTransform_ServerValue) -> @lib.Enum {
  match self {
    DocumentTransform_FieldTransform_ServerValue::SERVER_VALUE_UNSPECIFIED => 0
    DocumentTransform_FieldTransform_ServerValue::REQUEST_TIME => 1
    DocumentTransform_FieldTransform_ServerValue::Unknown(value) => value
  }
}
pub fn DocumentTransform_FieldTransform_ServerValue::from_enum(i : @lib.Enum) -> DocumentTransform_FieldTransform_ServerValue {
  match i.0 {
    0 => DocumentTransform_FieldTransform_ServerValue::SERVER_VALUE_UNSPECIFIED
    1 => DocumentTransform_FieldTransform_ServerValue::REQUEST_TIME
    _ => DocumentTransform_FieldTransform_ServerValue::Unknown(i)
  }
}
pub impl Default for DocumentTransform_FieldTransform_ServerValue with fn default() -> DocumentTransform_FieldTransform_ServerValue {
  DocumentTransform_FieldTransform_ServerValue::SERVER_VALUE_UNSPECIFIED
}
pub impl @lib.Sized for DocumentTransform_FieldTransform_ServerValue with fn size_of(self : DocumentTransform_FieldTransform_ServerValue) {
  @lib.Sized::size_of(self.to_enum())
}
pub impl @json.FromJson for DocumentTransform_FieldTransform_ServerValue with fn from_json(json: Json, path: @json.JsonPath) -> DocumentTransform_FieldTransform_ServerValue raise {
  match json {
    String("SERVER_VALUE_UNSPECIFIED") => DocumentTransform_FieldTransform_ServerValue::SERVER_VALUE_UNSPECIFIED
    String("REQUEST_TIME") => DocumentTransform_FieldTransform_ServerValue::REQUEST_TIME
    Number(0, ..) => DocumentTransform_FieldTransform_ServerValue::SERVER_VALUE_UNSPECIFIED
    Number(1, ..) => DocumentTransform_FieldTransform_ServerValue::REQUEST_TIME
    Number(value, ..) =>
      if value.trunc() == value {
        DocumentTransform_FieldTransform_ServerValue::Unknown(@lib.Enum(value.to_uint()))
      } else {
        raise @json.JsonDecodeError((path, "Expected an integer number or string for enum"))
      }
    _ =>  raise @json.JsonDecodeError((path, "Expected a number or string for enum"))
  }
}
pub impl ToJson for DocumentTransform_FieldTransform_ServerValue with fn to_json(self : DocumentTransform_FieldTransform_ServerValue) -> Json {
  match self {
    DocumentTransform_FieldTransform_ServerValue::SERVER_VALUE_UNSPECIFIED => "SERVER_VALUE_UNSPECIFIED"
    DocumentTransform_FieldTransform_ServerValue::REQUEST_TIME => "REQUEST_TIME"
    DocumentTransform_FieldTransform_ServerValue::Unknown(value) => Json(value.0)
  }
}
#deprecated("Use `==` instead")
pub extend DocumentTransform_FieldTransform_ServerValue with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend DocumentTransform_FieldTransform_ServerValue with Eq::{not_equal}
pub extend DocumentTransform_FieldTransform_ServerValue with Debug::{to_repr}
pub extend DocumentTransform_FieldTransform_ServerValue with Default::{default}
pub extend DocumentTransform_FieldTransform_ServerValue with @lib.Sized::{size_of}
pub extend DocumentTransform_FieldTransform_ServerValue with ToJson::{to_json}
pub extend DocumentTransform_FieldTransform_ServerValue with @json.FromJson::{from_json}
pub(all) struct DocumentTransform_FieldTransform {
  mut field_path : String
  mut transform_type : DocumentTransform_FieldTransform_TransformType
} derive(Eq, Debug)
pub(all) enum DocumentTransform_FieldTransform_TransformType {
  SetToServerValue(DocumentTransform_FieldTransform_ServerValue)
  Increment(Value)
  Maximum(Value)
  Minimum(Value)
  AppendMissingElements(ArrayValue)
  RemoveAllFromArray(ArrayValue)
  NotSet
} derive(Eq, Debug)
pub impl Default for DocumentTransform_FieldTransform_TransformType with fn default() -> DocumentTransform_FieldTransform_TransformType {
  NotSet
}
pub impl @json.FromJson for DocumentTransform_FieldTransform_TransformType with fn from_json(json: Json, path: @json.JsonPath) -> DocumentTransform_FieldTransform_TransformType raise {
  try { DocumentTransform_FieldTransform_TransformType::SetToServerValue(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { DocumentTransform_FieldTransform_TransformType::Increment(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { DocumentTransform_FieldTransform_TransformType::Maximum(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { DocumentTransform_FieldTransform_TransformType::Minimum(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { DocumentTransform_FieldTransform_TransformType::AppendMissingElements(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
  try { DocumentTransform_FieldTransform_TransformType::RemoveAllFromArray(json |> @json.from_json(path~)) } catch {
    _ => ()
  } noraise {
    v => return v
  }
DocumentTransform_FieldTransform_TransformType::NotSet
}
pub impl ToJson for DocumentTransform_FieldTransform_TransformType with fn to_json(self : DocumentTransform_FieldTransform_TransformType) -> Json {
  match self {
    DocumentTransform_FieldTransform_TransformType::SetToServerValue(v) => ToJson::to_json(v)
    DocumentTransform_FieldTransform_TransformType::Increment(v) => ToJson::to_json(v)
    DocumentTransform_FieldTransform_TransformType::Maximum(v) => ToJson::to_json(v)
    DocumentTransform_FieldTransform_TransformType::Minimum(v) => ToJson::to_json(v)
    DocumentTransform_FieldTransform_TransformType::AppendMissingElements(v) => ToJson::to_json(v)
    DocumentTransform_FieldTransform_TransformType::RemoveAllFromArray(v) => ToJson::to_json(v)
    DocumentTransform_FieldTransform_TransformType::NotSet => Json::null()
  }
}
#deprecated("Use `==` instead")
pub extend DocumentTransform_FieldTransform_TransformType with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend DocumentTransform_FieldTransform_TransformType with Eq::{not_equal}
pub extend DocumentTransform_FieldTransform_TransformType with Debug::{to_repr}
pub extend DocumentTransform_FieldTransform_TransformType with Default::{default}
pub extend DocumentTransform_FieldTransform_TransformType with ToJson::{to_json}
pub extend DocumentTransform_FieldTransform_TransformType with @json.FromJson::{from_json}
pub impl @lib.Sized for DocumentTransform_FieldTransform with fn size_of(self) {
  let mut size = 0U
  if self.field_path != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.field_path))
  }
  match self.transform_type {
    SetToServerValue(v) => { size += @lib.size_of_field(2U, @lib.size_of(v)) }
    Increment(v) => { size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v)) }
    Maximum(v) => { size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v)) }
    Minimum(v) => { size += @lib.size_of_length_delimited_field(5U, @lib.size_of(v)) }
    AppendMissingElements(v) => { size += @lib.size_of_length_delimited_field(6U, @lib.size_of(v)) }
    RemoveAllFromArray(v) => { size += @lib.size_of_length_delimited_field(7U, @lib.size_of(v)) }
    NotSet => ()
  }
  size
}
pub impl Default for DocumentTransform_FieldTransform with fn default() -> DocumentTransform_FieldTransform {
  DocumentTransform_FieldTransform::{
    field_path : Default::default(),
    transform_type : DocumentTransform_FieldTransform_TransformType::NotSet,
  }
}
#alias(new, deprecated)
pub fn DocumentTransform_FieldTransform::DocumentTransform_FieldTransform(field_path : String, transform_type?: DocumentTransform_FieldTransform_TransformType = DocumentTransform_FieldTransform_TransformType::NotSet) -> DocumentTransform_FieldTransform {
  DocumentTransform_FieldTransform::{
    field_path,
    transform_type,
  }
}
pub impl @lib.Read for DocumentTransform_FieldTransform with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> DocumentTransform_FieldTransform raise {
  let msg : DocumentTransform_FieldTransform = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.field_path = reader |> @lib.read_string()
      (2, _) => msg.transform_type = reader |> @lib.read_enum() |> DocumentTransform_FieldTransform_ServerValue::from_enum |> DocumentTransform_FieldTransform_TransformType::SetToServerValue
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.transform_type = (reader |> @lib.read_message() : Value) |> DocumentTransform_FieldTransform_TransformType::Increment
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.transform_type = (reader |> @lib.read_message() : Value) |> DocumentTransform_FieldTransform_TransformType::Maximum
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.transform_type = (reader |> @lib.read_message() : Value) |> DocumentTransform_FieldTransform_TransformType::Minimum
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.transform_type = (reader |> @lib.read_message() : ArrayValue) |> DocumentTransform_FieldTransform_TransformType::AppendMissingElements
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.transform_type = (reader |> @lib.read_message() : ArrayValue) |> DocumentTransform_FieldTransform_TransformType::RemoveAllFromArray
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for DocumentTransform_FieldTransform with fn write(self: DocumentTransform_FieldTransform, writer : &@lib.Writer) -> Unit raise {
  if self.field_path != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.field_path)
  }
  match self.transform_type {
    DocumentTransform_FieldTransform_TransformType::SetToServerValue(v) => {
      writer |> @lib.write_varint(16UL)
      writer |> @lib.write_enum(v.to_enum())
     }
    DocumentTransform_FieldTransform_TransformType::Increment(v) => {
      writer |> @lib.write_varint(26UL)
      writer |> @lib.write_message(v)
     }
    DocumentTransform_FieldTransform_TransformType::Maximum(v) => {
      writer |> @lib.write_varint(34UL)
      writer |> @lib.write_message(v)
     }
    DocumentTransform_FieldTransform_TransformType::Minimum(v) => {
      writer |> @lib.write_varint(42UL)
      writer |> @lib.write_message(v)
     }
    DocumentTransform_FieldTransform_TransformType::AppendMissingElements(v) => {
      writer |> @lib.write_varint(50UL)
      writer |> @lib.write_message(v)
     }
    DocumentTransform_FieldTransform_TransformType::RemoveAllFromArray(v) => {
      writer |> @lib.write_varint(58UL)
      writer |> @lib.write_message(v)
     }
    DocumentTransform_FieldTransform_TransformType::NotSet => ()
  }
}
pub impl ToJson for DocumentTransform_FieldTransform with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.field_path != Default::default() {
  json["fieldPath"] = ToJson::to_json(self.field_path)
  }
  match self.transform_type {
    NotSet => ()
    SetToServerValue(v) => json["setToServerValue"] = ToJson::to_json(v)
    Increment(v) => json["increment"] = ToJson::to_json(v)
    Maximum(v) => json["maximum"] = ToJson::to_json(v)
    Minimum(v) => json["minimum"] = ToJson::to_json(v)
    AppendMissingElements(v) => json["appendMissingElements"] = ToJson::to_json(v)
    RemoveAllFromArray(v) => json["removeAllFromArray"] = ToJson::to_json(v)
  }
  Json::object(json)
}
pub impl @json.FromJson for DocumentTransform_FieldTransform with fn from_json(json: Json, path: @json.JsonPath) -> DocumentTransform_FieldTransform raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for DocumentTransform_FieldTransform"))
  }
  let message : DocumentTransform_FieldTransform = Default::default()
  for key, value in obj {
    match (key, value) {
      ("fieldPath", value) => message.field_path = @json.from_json(value, path~)
      ("setToServerValue", value) => message.transform_type = @json.from_json(value, path~)
      ("increment", value) => message.transform_type = @json.from_json(value, path~)
      ("maximum", value) => message.transform_type = @json.from_json(value, path~)
      ("minimum", value) => message.transform_type = @json.from_json(value, path~)
      ("appendMissingElements", value) => message.transform_type = @json.from_json(value, path~)
      ("removeAllFromArray", value) => message.transform_type = @json.from_json(value, path~)
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for DocumentTransform_FieldTransform with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> DocumentTransform_FieldTransform raise {
  let msg : DocumentTransform_FieldTransform = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.field_path = reader |> @lib.async_read_string()
      (2, _) => msg.transform_type = reader |> @lib.async_read_enum() |> DocumentTransform_FieldTransform_ServerValue::from_enum |> DocumentTransform_FieldTransform_TransformType::SetToServerValue
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.transform_type = (reader |> @lib.async_read_message() : Value) |> DocumentTransform_FieldTransform_TransformType::Increment
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.transform_type = (reader |> @lib.async_read_message() : Value) |> DocumentTransform_FieldTransform_TransformType::Maximum
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.transform_type = (reader |> @lib.async_read_message() : Value) |> DocumentTransform_FieldTransform_TransformType::Minimum
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.transform_type = (reader |> @lib.async_read_message() : ArrayValue) |> DocumentTransform_FieldTransform_TransformType::AppendMissingElements
      (7, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.transform_type = (reader |> @lib.async_read_message() : ArrayValue) |> DocumentTransform_FieldTransform_TransformType::RemoveAllFromArray
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for DocumentTransform_FieldTransform with fn write(self: DocumentTransform_FieldTransform, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.field_path != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.field_path)
  }
  match self.transform_type {
    DocumentTransform_FieldTransform_TransformType::SetToServerValue(v) => {
      writer |> @lib.async_write_varint(16UL)
      writer |> @lib.async_write_enum(v.to_enum())
     }
    DocumentTransform_FieldTransform_TransformType::Increment(v) => {
      writer |> @lib.async_write_varint(26UL)
      writer |> @lib.async_write_message(v)
     }
    DocumentTransform_FieldTransform_TransformType::Maximum(v) => {
      writer |> @lib.async_write_varint(34UL)
      writer |> @lib.async_write_message(v)
     }
    DocumentTransform_FieldTransform_TransformType::Minimum(v) => {
      writer |> @lib.async_write_varint(42UL)
      writer |> @lib.async_write_message(v)
     }
    DocumentTransform_FieldTransform_TransformType::AppendMissingElements(v) => {
      writer |> @lib.async_write_varint(50UL)
      writer |> @lib.async_write_message(v)
     }
    DocumentTransform_FieldTransform_TransformType::RemoveAllFromArray(v) => {
      writer |> @lib.async_write_varint(58UL)
      writer |> @lib.async_write_message(v)
     }
    DocumentTransform_FieldTransform_TransformType::NotSet => ()
  }
}
#deprecated("Use `==` instead")
pub extend DocumentTransform_FieldTransform with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend DocumentTransform_FieldTransform with Eq::{not_equal}
pub extend DocumentTransform_FieldTransform with Debug::{to_repr}
pub extend DocumentTransform_FieldTransform with Default::{default}
pub extend DocumentTransform_FieldTransform with @lib.Sized::{size_of}
pub extend DocumentTransform_FieldTransform with @lib.Read::{read, read_with_limit}
pub extend DocumentTransform_FieldTransform with @lib.Write::{write}
pub extend DocumentTransform_FieldTransform with ToJson::{to_json}
pub extend DocumentTransform_FieldTransform with @json.FromJson::{from_json}
pub(all) struct DocumentTransform {
  mut document : String
  mut field_transforms : Array[DocumentTransform_FieldTransform]
} derive(Eq, Debug)
pub impl @lib.Sized for DocumentTransform with fn size_of(self) {
  let mut size = 0U
  if self.document != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.document))
  }
  for s in self.field_transforms {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  size
}
pub impl Default for DocumentTransform with fn default() -> DocumentTransform {
  DocumentTransform::{
    document : Default::default(),
    field_transforms : [],
  }
}
#alias(new, deprecated)
pub fn DocumentTransform::DocumentTransform(document : String, field_transforms : Array[DocumentTransform_FieldTransform]) -> DocumentTransform {
  DocumentTransform::{
    document,
    field_transforms,
  }
}
pub impl @lib.Read for DocumentTransform with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> DocumentTransform raise {
  let msg : DocumentTransform = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.document = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.field_transforms.push((reader |> @lib.read_message() : DocumentTransform_FieldTransform))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for DocumentTransform with fn write(self: DocumentTransform, writer : &@lib.Writer) -> Unit raise {
  if self.document != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.document)
  }
  for item in self.field_transforms {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
}
pub impl ToJson for DocumentTransform with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.document != Default::default() {
  json["document"] = ToJson::to_json(self.document)
  }
  if self.field_transforms != Default::default() {
  json["fieldTransforms"] = ToJson::to_json(self.field_transforms)
  }
  Json::object(json)
}
pub impl @json.FromJson for DocumentTransform with fn from_json(json: Json, path: @json.JsonPath) -> DocumentTransform raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for DocumentTransform"))
  }
  let message : DocumentTransform = Default::default()
  for key, value in obj {
    match (key, value) {
      ("document", value) => message.document = @json.from_json(value, path~)
      ("fieldTransforms", Array(value)) => message.field_transforms = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for DocumentTransform with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> DocumentTransform raise {
  let msg : DocumentTransform = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.document = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.field_transforms.push((reader |> @lib.async_read_message() : DocumentTransform_FieldTransform))
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for DocumentTransform with fn write(self: DocumentTransform, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.document != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.document)
  }
  for item in self.field_transforms {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
}
#deprecated("Use `==` instead")
pub extend DocumentTransform with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend DocumentTransform with Eq::{not_equal}
pub extend DocumentTransform with Debug::{to_repr}
pub extend DocumentTransform with Default::{default}
pub extend DocumentTransform with @lib.Sized::{size_of}
pub extend DocumentTransform with @lib.Read::{read, read_with_limit}
pub extend DocumentTransform with @lib.Write::{write}
pub extend DocumentTransform with ToJson::{to_json}
pub extend DocumentTransform with @json.FromJson::{from_json}
pub(all) struct WriteResult {
  mut update_time : @protobuf.Timestamp?
  mut transform_results : Array[Value]
} derive(Eq, Debug)
pub impl @lib.Sized for WriteResult with fn size_of(self) {
  let mut size = 0U
  if self.update_time is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  for s in self.transform_results {
    size += @lib.size_of_length_delimited_field(2U, @lib.size_of(s))
  }
  size
}
pub impl Default for WriteResult with fn default() -> WriteResult {
  WriteResult::{
    update_time : None,
    transform_results : [],
  }
}
#alias(new, deprecated)
pub fn WriteResult::WriteResult(update_time? : @protobuf.Timestamp, transform_results : Array[Value]) -> WriteResult {
  WriteResult::{
    update_time,
    transform_results,
  }
}
pub impl @lib.Read for WriteResult with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> WriteResult raise {
  let msg : WriteResult = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.update_time = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.transform_results.push((reader |> @lib.read_message() : Value))
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for WriteResult with fn write(self: WriteResult, writer : &@lib.Writer) -> Unit raise {
  if self.update_time is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  for item in self.transform_results {
    writer |> @lib.write_varint(18UL)
    writer |> @lib.write_message(item)
  }
}
pub impl ToJson for WriteResult with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.update_time {
      Some(v) => json["updateTime"] = ToJson::to_json(v)
      _ => ()
    }
  if self.transform_results != Default::default() {
  json["transformResults"] = ToJson::to_json(self.transform_results)
  }
  Json::object(json)
}
pub impl @json.FromJson for WriteResult with fn from_json(json: Json, path: @json.JsonPath) -> WriteResult raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for WriteResult"))
  }
  let message : WriteResult = Default::default()
  for key, value in obj {
    match (key, value) {
      ("updateTime", value) => message.update_time = Some(@json.from_json(value, path~))
      ("transformResults", Array(value)) => message.transform_results = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for WriteResult with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> WriteResult raise {
  let msg : WriteResult = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.update_time = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Some
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.transform_results.push((reader |> @lib.async_read_message() : Value))
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for WriteResult with fn write(self: WriteResult, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.update_time is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  for item in self.transform_results {
    writer |> @lib.async_write_varint(18UL)
    writer |> @lib.async_write_message(item)
  }
}
#deprecated("Use `==` instead")
pub extend WriteResult with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend WriteResult with Eq::{not_equal}
pub extend WriteResult with Debug::{to_repr}
pub extend WriteResult with Default::{default}
pub extend WriteResult with @lib.Sized::{size_of}
pub extend WriteResult with @lib.Read::{read, read_with_limit}
pub extend WriteResult with @lib.Write::{write}
pub extend WriteResult with ToJson::{to_json}
pub extend WriteResult with @json.FromJson::{from_json}
pub(all) struct DocumentChange {
  mut document : Document?
  mut target_ids : Array[Int]
  mut removed_target_ids : Array[Int]
} derive(Eq, Debug)
pub impl @lib.Sized for DocumentChange with fn size_of(self) {
  let mut size = 0U
  if self.document is Some(v) {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(v))
  }
  if !self.target_ids.is_empty() {
    size += @lib.size_of_length_delimited_field(5U, self.target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add))
  }
  if !self.removed_target_ids.is_empty() {
    size += @lib.size_of_length_delimited_field(6U, self.removed_target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add))
  }
  size
}
pub impl Default for DocumentChange with fn default() -> DocumentChange {
  DocumentChange::{
    document : None,
    target_ids : [],
    removed_target_ids : [],
  }
}
#alias(new, deprecated)
pub fn DocumentChange::DocumentChange(document? : Document, target_ids : Array[Int], removed_target_ids : Array[Int]) -> DocumentChange {
  DocumentChange::{
    document,
    target_ids,
    removed_target_ids,
  }
}
pub impl @lib.Read for DocumentChange with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> DocumentChange raise {
  let msg : DocumentChange = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.document = (reader |> @lib.read_message() : Document) |> Some
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { msg.target_ids.push_iter((reader |> @lib.read_packed(@lib.read_int32, None)).iter()) }
      (5, @lib.WIRE_TYPE_VARINT) => msg.target_ids.push(reader |> @lib.read_int32())
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { msg.removed_target_ids.push_iter((reader |> @lib.read_packed(@lib.read_int32, None)).iter()) }
      (6, @lib.WIRE_TYPE_VARINT) => msg.removed_target_ids.push(reader |> @lib.read_int32())
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for DocumentChange with fn write(self: DocumentChange, writer : &@lib.Writer) -> Unit raise {
  if self.document is Some(v) {
    writer |> @lib.write_varint(10UL);
    writer |> @lib.write_message(v)
  }
  if !self.target_ids.is_empty() {
    writer |> @lib.write_varint(42UL)
    let size = self.target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.write_uint32(size)
    for item in self.target_ids {
        writer |> @lib.write_int32(item)
    }
  }
  if !self.removed_target_ids.is_empty() {
    writer |> @lib.write_varint(50UL)
    let size = self.removed_target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.write_uint32(size)
    for item in self.removed_target_ids {
        writer |> @lib.write_int32(item)
    }
  }
}
pub impl ToJson for DocumentChange with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  match self.document {
      Some(v) => json["document"] = ToJson::to_json(v)
      _ => ()
    }
  if self.target_ids != Default::default() {
  json["targetIds"] = ToJson::to_json(self.target_ids)
  }
  if self.removed_target_ids != Default::default() {
  json["removedTargetIds"] = ToJson::to_json(self.removed_target_ids)
  }
  Json::object(json)
}
pub impl @json.FromJson for DocumentChange with fn from_json(json: Json, path: @json.JsonPath) -> DocumentChange raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for DocumentChange"))
  }
  let message : DocumentChange = Default::default()
  for key, value in obj {
    match (key, value) {
      ("document", value) => message.document = Some(@json.from_json(value, path~))
      ("targetIds", Array(value)) => message.target_ids = value.map(v => 
@json.from_json(v, path~))
      ("removedTargetIds", Array(value)) => message.removed_target_ids = value.map(v => 
@json.from_json(v, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for DocumentChange with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> DocumentChange raise {
  let msg : DocumentChange = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.document = (reader |> @lib.async_read_message() : Document) |> Some
      (5, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { msg.target_ids.push_iter((reader |> @lib.async_read_packed(@lib.async_read_int32, None)).iter()) }
      (5, @lib.WIRE_TYPE_VARINT) => msg.target_ids.push(reader |> @lib.async_read_int32())
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { msg.removed_target_ids.push_iter((reader |> @lib.async_read_packed(@lib.async_read_int32, None)).iter()) }
      (6, @lib.WIRE_TYPE_VARINT) => msg.removed_target_ids.push(reader |> @lib.async_read_int32())
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for DocumentChange with fn write(self: DocumentChange, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.document is Some(v) {
    writer |> @lib.async_write_varint(10UL);
    writer |> @lib.async_write_message(v)
  }
  if !self.target_ids.is_empty() {
    writer |> @lib.async_write_varint(42UL)
    let size = self.target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.target_ids {
        writer |> @lib.async_write_int32(item)
    }
  }
  if !self.removed_target_ids.is_empty() {
    writer |> @lib.async_write_varint(50UL)
    let size = self.removed_target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.removed_target_ids {
        writer |> @lib.async_write_int32(item)
    }
  }
}
#deprecated("Use `==` instead")
pub extend DocumentChange with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend DocumentChange with Eq::{not_equal}
pub extend DocumentChange with Debug::{to_repr}
pub extend DocumentChange with Default::{default}
pub extend DocumentChange with @lib.Sized::{size_of}
pub extend DocumentChange with @lib.Read::{read, read_with_limit}
pub extend DocumentChange with @lib.Write::{write}
pub extend DocumentChange with ToJson::{to_json}
pub extend DocumentChange with @json.FromJson::{from_json}
pub(all) struct DocumentDelete {
  mut document : String
  mut removed_target_ids : Array[Int]
  mut read_time : @protobuf.Timestamp?
} derive(Eq, Debug)
pub impl @lib.Sized for DocumentDelete with fn size_of(self) {
  let mut size = 0U
  if self.document != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.document))
  }
  if !self.removed_target_ids.is_empty() {
    size += @lib.size_of_length_delimited_field(6U, self.removed_target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add))
  }
  if self.read_time is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  size
}
pub impl Default for DocumentDelete with fn default() -> DocumentDelete {
  DocumentDelete::{
    document : Default::default(),
    removed_target_ids : [],
    read_time : None,
  }
}
#alias(new, deprecated)
pub fn DocumentDelete::DocumentDelete(document : String, removed_target_ids : Array[Int], read_time? : @protobuf.Timestamp) -> DocumentDelete {
  DocumentDelete::{
    document,
    removed_target_ids,
    read_time,
  }
}
pub impl @lib.Read for DocumentDelete with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> DocumentDelete raise {
  let msg : DocumentDelete = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.document = reader |> @lib.read_string()
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { msg.removed_target_ids.push_iter((reader |> @lib.read_packed(@lib.read_int32, None)).iter()) }
      (6, @lib.WIRE_TYPE_VARINT) => msg.removed_target_ids.push(reader |> @lib.read_int32())
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.read_time = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for DocumentDelete with fn write(self: DocumentDelete, writer : &@lib.Writer) -> Unit raise {
  if self.document != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.document)
  }
  if !self.removed_target_ids.is_empty() {
    writer |> @lib.write_varint(50UL)
    let size = self.removed_target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.write_uint32(size)
    for item in self.removed_target_ids {
        writer |> @lib.write_int32(item)
    }
  }
  if self.read_time is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for DocumentDelete with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.document != Default::default() {
  json["document"] = ToJson::to_json(self.document)
  }
  if self.removed_target_ids != Default::default() {
  json["removedTargetIds"] = ToJson::to_json(self.removed_target_ids)
  }
  match self.read_time {
      Some(v) => json["readTime"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for DocumentDelete with fn from_json(json: Json, path: @json.JsonPath) -> DocumentDelete raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for DocumentDelete"))
  }
  let message : DocumentDelete = Default::default()
  for key, value in obj {
    match (key, value) {
      ("document", value) => message.document = @json.from_json(value, path~)
      ("removedTargetIds", Array(value)) => message.removed_target_ids = value.map(v => 
@json.from_json(v, path~))
      ("readTime", value) => message.read_time = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for DocumentDelete with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> DocumentDelete raise {
  let msg : DocumentDelete = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.document = reader |> @lib.async_read_string()
      (6, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { msg.removed_target_ids.push_iter((reader |> @lib.async_read_packed(@lib.async_read_int32, None)).iter()) }
      (6, @lib.WIRE_TYPE_VARINT) => msg.removed_target_ids.push(reader |> @lib.async_read_int32())
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.read_time = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for DocumentDelete with fn write(self: DocumentDelete, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.document != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.document)
  }
  if !self.removed_target_ids.is_empty() {
    writer |> @lib.async_write_varint(50UL)
    let size = self.removed_target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.removed_target_ids {
        writer |> @lib.async_write_int32(item)
    }
  }
  if self.read_time is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend DocumentDelete with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend DocumentDelete with Eq::{not_equal}
pub extend DocumentDelete with Debug::{to_repr}
pub extend DocumentDelete with Default::{default}
pub extend DocumentDelete with @lib.Sized::{size_of}
pub extend DocumentDelete with @lib.Read::{read, read_with_limit}
pub extend DocumentDelete with @lib.Write::{write}
pub extend DocumentDelete with ToJson::{to_json}
pub extend DocumentDelete with @json.FromJson::{from_json}
pub(all) struct DocumentRemove {
  mut document : String
  mut removed_target_ids : Array[Int]
  mut read_time : @protobuf.Timestamp?
} derive(Eq, Debug)
pub impl @lib.Sized for DocumentRemove with fn size_of(self) {
  let mut size = 0U
  if self.document != Default::default() {
    size += @lib.size_of_length_delimited_field(1U, @lib.size_of(self.document))
  }
  if !self.removed_target_ids.is_empty() {
    size += @lib.size_of_length_delimited_field(2U, self.removed_target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add))
  }
  if self.read_time is Some(v) {
    size += @lib.size_of_length_delimited_field(4U, @lib.size_of(v))
  }
  size
}
pub impl Default for DocumentRemove with fn default() -> DocumentRemove {
  DocumentRemove::{
    document : Default::default(),
    removed_target_ids : [],
    read_time : None,
  }
}
#alias(new, deprecated)
pub fn DocumentRemove::DocumentRemove(document : String, removed_target_ids : Array[Int], read_time? : @protobuf.Timestamp) -> DocumentRemove {
  DocumentRemove::{
    document,
    removed_target_ids,
    read_time,
  }
}
pub impl @lib.Read for DocumentRemove with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> DocumentRemove raise {
  let msg : DocumentRemove = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.document = reader |> @lib.read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { msg.removed_target_ids.push_iter((reader |> @lib.read_packed(@lib.read_int32, None)).iter()) }
      (2, @lib.WIRE_TYPE_VARINT) => msg.removed_target_ids.push(reader |> @lib.read_int32())
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.read_time = (reader |> @lib.read_message() : @protobuf.Timestamp) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for DocumentRemove with fn write(self: DocumentRemove, writer : &@lib.Writer) -> Unit raise {
  if self.document != Default::default() {
  writer |> @lib.write_varint(10UL);
  writer |> @lib.write_string(self.document)
  }
  if !self.removed_target_ids.is_empty() {
    writer |> @lib.write_varint(18UL)
    let size = self.removed_target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.write_uint32(size)
    for item in self.removed_target_ids {
        writer |> @lib.write_int32(item)
    }
  }
  if self.read_time is Some(v) {
    writer |> @lib.write_varint(34UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for DocumentRemove with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.document != Default::default() {
  json["document"] = ToJson::to_json(self.document)
  }
  if self.removed_target_ids != Default::default() {
  json["removedTargetIds"] = ToJson::to_json(self.removed_target_ids)
  }
  match self.read_time {
      Some(v) => json["readTime"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for DocumentRemove with fn from_json(json: Json, path: @json.JsonPath) -> DocumentRemove raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for DocumentRemove"))
  }
  let message : DocumentRemove = Default::default()
  for key, value in obj {
    match (key, value) {
      ("document", value) => message.document = @json.from_json(value, path~)
      ("removedTargetIds", Array(value)) => message.removed_target_ids = value.map(v => 
@json.from_json(v, path~))
      ("readTime", value) => message.read_time = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for DocumentRemove with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> DocumentRemove raise {
  let msg : DocumentRemove = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.document = reader |> @lib.async_read_string()
      (2, @lib.WIRE_TYPE_LENGTH_DELIMITED) => { msg.removed_target_ids.push_iter((reader |> @lib.async_read_packed(@lib.async_read_int32, None)).iter()) }
      (2, @lib.WIRE_TYPE_VARINT) => msg.removed_target_ids.push(reader |> @lib.async_read_int32())
      (4, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.read_time = (reader |> @lib.async_read_message() : @protobuf.Timestamp) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for DocumentRemove with fn write(self: DocumentRemove, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.document != Default::default() {
  writer |> @lib.async_write_varint(10UL);
  writer |> @lib.async_write_string(self.document)
  }
  if !self.removed_target_ids.is_empty() {
    writer |> @lib.async_write_varint(18UL)
    let size = self.removed_target_ids.iter().map(@lib.size_of).fold(init=0U, UInt::add)
    writer |> @lib.async_write_uint32(size)
    for item in self.removed_target_ids {
        writer |> @lib.async_write_int32(item)
    }
  }
  if self.read_time is Some(v) {
    writer |> @lib.async_write_varint(34UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend DocumentRemove with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend DocumentRemove with Eq::{not_equal}
pub extend DocumentRemove with Debug::{to_repr}
pub extend DocumentRemove with Default::{default}
pub extend DocumentRemove with @lib.Sized::{size_of}
pub extend DocumentRemove with @lib.Read::{read, read_with_limit}
pub extend DocumentRemove with @lib.Write::{write}
pub extend DocumentRemove with ToJson::{to_json}
pub extend DocumentRemove with @json.FromJson::{from_json}
pub(all) struct ExistenceFilter {
  mut target_id : Int
  mut count : Int
  mut unchanged_names : BloomFilter?
} derive(Eq, Debug)
pub impl @lib.Sized for ExistenceFilter with fn size_of(self) {
  let mut size = 0U
  if self.target_id != Default::default() {
    size += @lib.size_of_field(1U, @lib.size_of(self.target_id))
  }
  if self.count != Default::default() {
    size += @lib.size_of_field(2U, @lib.size_of(self.count))
  }
  if self.unchanged_names is Some(v) {
    size += @lib.size_of_length_delimited_field(3U, @lib.size_of(v))
  }
  size
}
pub impl Default for ExistenceFilter with fn default() -> ExistenceFilter {
  ExistenceFilter::{
    target_id : Default::default(),
    count : Default::default(),
    unchanged_names : None,
  }
}
#alias(new, deprecated)
pub fn ExistenceFilter::ExistenceFilter(target_id : Int, count : Int, unchanged_names? : BloomFilter) -> ExistenceFilter {
  ExistenceFilter::{
    target_id,
    count,
    unchanged_names,
  }
}
pub impl @lib.Read for ExistenceFilter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.Reader]) -> ExistenceFilter raise {
  let msg : ExistenceFilter = Default::default()
  while (reader |> @lib.read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.target_id = reader |> @lib.read_int32()
      (2, _) => msg.count = reader |> @lib.read_int32()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.unchanged_names = (reader |> @lib.read_message() : BloomFilter) |> Some
      _ => reader |> @lib.skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.Write for ExistenceFilter with fn write(self: ExistenceFilter, writer : &@lib.Writer) -> Unit raise {
  if self.target_id != Default::default() {
  writer |> @lib.write_varint(8UL);
  writer |> @lib.write_int32(self.target_id)
  }
  if self.count != Default::default() {
  writer |> @lib.write_varint(16UL);
  writer |> @lib.write_int32(self.count)
  }
  if self.unchanged_names is Some(v) {
    writer |> @lib.write_varint(26UL);
    writer |> @lib.write_message(v)
  }
}
pub impl ToJson for ExistenceFilter with fn to_json(self) {
  let json: Map[String, Json] = Map([])
  if self.target_id != Default::default() {
  json["targetId"] = ToJson::to_json(self.target_id)
  }
  if self.count != Default::default() {
  json["count"] = ToJson::to_json(self.count)
  }
  match self.unchanged_names {
      Some(v) => json["unchangedNames"] = ToJson::to_json(v)
      _ => ()
    }
  Json::object(json)
}
pub impl @json.FromJson for ExistenceFilter with fn from_json(json: Json, path: @json.JsonPath) -> ExistenceFilter raise {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Expected an object for ExistenceFilter"))
  }
  let message : ExistenceFilter = Default::default()
  for key, value in obj {
    match (key, value) {
      ("targetId", value) => message.target_id = @json.from_json(value, path~)
      ("count", value) => message.count = @json.from_json(value, path~)
      ("unchangedNames", value) => message.unchanged_names = Some(@json.from_json(value, path~))
      (key, _) => raise @json.JsonDecodeError((path, "Unknown field \{key}"))
    }
  }
  message
}
pub impl @lib.AsyncRead for ExistenceFilter with fn read_with_limit(reader : @lib.LimitedReader[&@lib.AsyncReader]) -> ExistenceFilter raise {
  let msg : ExistenceFilter = Default::default()
  while (reader |> @lib.async_read_next_message_field()) is Some((field_number, wire)) {
    match (field_number, wire) {
      (1, _) => msg.target_id = reader |> @lib.async_read_int32()
      (2, _) => msg.count = reader |> @lib.async_read_int32()
      (3, @lib.WIRE_TYPE_LENGTH_DELIMITED) => msg.unchanged_names = (reader |> @lib.async_read_message() : BloomFilter) |> Some
      _ => reader |> @lib.async_skip_message_field_by_number(field_number, wire)
    }
  }
  msg
}
pub impl @lib.AsyncWrite for ExistenceFilter with fn write(self: ExistenceFilter, writer : &@lib.AsyncWriter) -> Unit raise {
  if self.target_id != Default::default() {
  writer |> @lib.async_write_varint(8UL);
  writer |> @lib.async_write_int32(self.target_id)
  }
  if self.count != Default::default() {
  writer |> @lib.async_write_varint(16UL);
  writer |> @lib.async_write_int32(self.count)
  }
  if self.unchanged_names is Some(v) {
    writer |> @lib.async_write_varint(26UL);
    writer |> @lib.async_write_message(v)
  }
}
#deprecated("Use `==` instead")
pub extend ExistenceFilter with Eq::{equal}
#deprecated("Use `!=` instead")
pub extend ExistenceFilter with Eq::{not_equal}
pub extend ExistenceFilter with Debug::{to_repr}
pub extend ExistenceFilter with Default::{default}
pub extend ExistenceFilter with @lib.Sized::{size_of}
pub extend ExistenceFilter with @lib.Read::{read, read_with_limit}
pub extend ExistenceFilter with @lib.Write::{write}
pub extend ExistenceFilter with ToJson::{to_json}
pub extend ExistenceFilter with @json.FromJson::{from_json}
