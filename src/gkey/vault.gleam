import gkey/crypto as gkey_crypto
import gkey/record
import gleam/bit_array
import gleam/crypto
import gleam/result
import simplifile

pub type VaultError {
  FileError(simplifile.FileError)
  CryptoError(gkey_crypto.CryptoError)
  InvalidVaultFile
  SerializationError
}

pub type Vault {
  Vault(
    filename: String,
    key: BitArray,
    records: List(record.PasswordRecord),
    salt: BitArray,
  )
}

pub fn create_vault(name: String, password: String) -> Result(Vault, VaultError) {
  let salt = crypto.strong_random_bytes(16)

  use key <- result.try(
    gkey_crypto.derive_key(password, salt)
    |> result.map_error(CryptoError),
  )

  let empty_data = record.encode_list([])
  let plaintext = bit_array.from_string(empty_data)

  use #(ciphertext, iv) <- result.try(
    gkey_crypto.encrypt(plaintext, key)
    |> result.map_error(CryptoError),
  )

  let vault_data = bit_array.concat([salt, iv, ciphertext])

  let filename = name <> ".gkvault"
  use _ <- result.try(
    simplifile.write_bits(filename, vault_data)
    |> result.map_error(FileError),
  )

  Ok(Vault(filename: filename, key: key, records: [], salt: salt))
}

pub fn open_vault(name: String, password: String) -> Result(Vault, VaultError) {
  let filename = name <> ".gkvault"

  use vault_data <- result.try(
    simplifile.read_bits(filename)
    |> result.map_error(FileError),
  )

  let size = bit_array.byte_size(vault_data)
  use <- bool_guard(size < 28, Error(InvalidVaultFile))

  use salt <- result.try(
    bit_array.slice(vault_data, 0, 16)
    |> result.replace_error(InvalidVaultFile),
  )

  use iv <- result.try(
    bit_array.slice(vault_data, 16, 12)
    |> result.replace_error(InvalidVaultFile),
  )

  use ciphertext <- result.try(
    bit_array.slice(vault_data, 28, size - 28)
    |> result.replace_error(InvalidVaultFile),
  )

  use key <- result.try(
    gkey_crypto.derive_key(password, salt)
    |> result.map_error(CryptoError),
  )

  use plaintext <- result.try(
    gkey_crypto.decrypt(ciphertext, key, iv)
    |> result.map_error(CryptoError),
  )

  let plaintext_string = bit_array.to_string(plaintext)
  use plaintext_string <- result.try(
    plaintext_string
    |> result.replace_error(SerializationError),
  )

  use records <- result.try(
    record.decode_list(plaintext_string)
    |> result.map_error(fn(_) { SerializationError }),
  )

  Ok(Vault(filename: filename, key: key, records: records, salt: salt))
}

pub fn save_vault(vault: Vault) -> Result(Nil, VaultError) {
  let plaintext_string = record.encode_list(vault.records)
  let plaintext = bit_array.from_string(plaintext_string)

  use #(ciphertext, iv) <- result.try(
    gkey_crypto.encrypt(plaintext, vault.key)
    |> result.map_error(CryptoError),
  )

  let vault_data = bit_array.concat([vault.salt, iv, ciphertext])

  simplifile.write_bits(vault.filename, vault_data)
  |> result.map_error(FileError)
}

fn bool_guard(
  condition: Bool,
  return: Result(a, e),
  next: fn() -> Result(a, e),
) -> Result(a, e) {
  case condition {
    True -> return
    False -> next()
  }
}
