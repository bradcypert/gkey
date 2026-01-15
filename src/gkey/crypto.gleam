import gleam/bit_array
import gleam/crypto

pub type CryptoError {
  KeyDerivationFailed
  EncryptionFailed
  DecryptionFailed
}

const key_size = 32

type Atom

@external(erlang, "erlang", "binary_to_atom")
fn binary_to_atom(binary: BitArray) -> Atom

@external(erlang, "crypto", "pbkdf2_hmac")
fn pbkdf2_hmac_ffi(
  hash_type: Atom,
  password: BitArray,
  salt: BitArray,
  iterations: Int,
  key_length: Int,
) -> BitArray

@external(erlang, "crypto", "crypto_one_time_aead")
fn crypto_one_time_aead_encrypt(
  cipher: Atom,
  key: BitArray,
  iv: BitArray,
  plaintext: BitArray,
  aad: BitArray,
  encrypt: Bool,
) -> #(BitArray, BitArray)

@external(erlang, "crypto", "crypto_one_time_aead")
fn crypto_one_time_aead_decrypt_ffi(
  cipher: Atom,
  key: BitArray,
  iv: BitArray,
  ciphertext: BitArray,
  aad: BitArray,
  tag: BitArray,
  encrypt: Bool,
) -> BitArray

pub fn derive_key(
  password: String,
  salt: BitArray,
) -> Result(BitArray, CryptoError) {
  case bit_array.byte_size(salt) {
    16 -> {
      let sha256_atom = binary_to_atom(<<"sha256":utf8>>)
      let key =
        pbkdf2_hmac_ffi(
          sha256_atom,
          bit_array.from_string(password),
          salt,
          100_000,
          key_size,
        )
      Ok(key)
    }
    _ -> Error(KeyDerivationFailed)
  }
}

pub fn encrypt(
  plaintext: BitArray,
  key: BitArray,
) -> Result(#(BitArray, BitArray), CryptoError) {
  let iv = crypto.strong_random_bytes(12)
  let aes_256_gcm_atom = binary_to_atom(<<"aes_256_gcm":utf8>>)
  let #(ciphertext, tag) =
    crypto_one_time_aead_encrypt(
      aes_256_gcm_atom,
      key,
      iv,
      plaintext,
      <<>>,
      True,
    )

  Ok(#(bit_array.append(ciphertext, tag), iv))
}

pub fn decrypt(
  ciphertext: BitArray,
  key: BitArray,
  iv: BitArray,
) -> Result(BitArray, CryptoError) {
  let ciphertext_size = bit_array.byte_size(ciphertext)
  case ciphertext_size >= 16 {
    True -> {
      let tag_start = ciphertext_size - 16
      case
        bit_array.slice(ciphertext, 0, tag_start),
        bit_array.slice(ciphertext, tag_start, 16)
      {
        Ok(cipher_only), Ok(tag) -> {
          let aes_256_gcm_atom = binary_to_atom(<<"aes_256_gcm":utf8>>)
          let plaintext =
            crypto_one_time_aead_decrypt_ffi(
              aes_256_gcm_atom,
              key,
              iv,
              cipher_only,
              <<>>,
              tag,
              False,
            )
          Ok(plaintext)
        }
        _, _ -> Error(DecryptionFailed)
      }
    }
    False -> Error(DecryptionFailed)
  }
}
