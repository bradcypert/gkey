import gleam/dynamic/decode
import gleam/json.{type Json}
import gleam/list

pub type PasswordRecord {
  PasswordRecord(name: String, username: String, password: String)
}

pub fn encode(record: PasswordRecord) -> Json {
  json.object([
    #("name", json.string(record.name)),
    #("username", json.string(record.username)),
    #("password", json.string(record.password)),
  ])
}

pub fn decoder() -> decode.Decoder(PasswordRecord) {
  use name <- decode.field("name", decode.string)
  use username <- decode.field("username", decode.string)
  use password <- decode.field("password", decode.string)
  decode.success(PasswordRecord(
    name: name,
    username: username,
    password: password,
  ))
}

pub fn encode_list(records: List(PasswordRecord)) -> String {
  records
  |> list.map(encode)
  |> json.preprocessed_array
  |> json.to_string
}

pub fn decode_list(
  data: String,
) -> Result(List(PasswordRecord), json.DecodeError) {
  json.parse(data, decode.list(decoder()))
}
