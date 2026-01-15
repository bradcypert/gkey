import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode
import gleam/io
import gleam/string

@external(erlang, "io", "get_line")
fn get_line_ffi(prompt: String) -> Dynamic

pub fn prompt(message: String) -> String {
  io.print(message)
  case decode.run(get_line_ffi(""), decode.string) {
    Ok(line) -> string.trim(line)
    Error(_) -> ""
  }
}

pub fn read_password(message: String) -> String {
  io.print(message)
  case decode.run(get_line_ffi(""), decode.string) {
    Ok(password) -> string.trim(password)
    Error(_) -> ""
  }
}
