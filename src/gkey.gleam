import gkey/record
import gkey/ui
import gkey/vault
import gleam/io
import gleam/list
import gleam/option.{type Option, None, Some}

pub fn main() -> Nil {
  run_loop(None, False)
}

fn run_loop(current_vault: Option(vault.Vault), signed_in: Bool) -> Nil {
  io.println("\n1. Create vault")
  io.println("2. Sign in")
  io.println("3. Add password")
  io.println("4. Fetch password")
  io.println("q. Quit")

  let choice = ui.prompt("> ")

  case choice {
    "1" -> handle_create_vault()
    "2" -> handle_sign_in()
    "3" -> handle_add_password(current_vault, signed_in)
    "4" -> handle_fetch_password(current_vault, signed_in)
    "q" -> {
      io.println("Goodbye!")
      Nil
    }
    _ -> {
      io.println("Invalid option.")
      run_loop(current_vault, signed_in)
    }
  }
}

fn handle_create_vault() -> Nil {
  let name = ui.prompt("Vault name: ")
  let pw1 = ui.read_password("Master password: ")
  let pw2 = ui.read_password("Confirm password: ")

  case pw1 == pw2 {
    False -> {
      io.println("Error: Passwords do not match")
      run_loop(None, False)
    }
    True -> {
      case vault.create_vault(name, pw1) {
        Ok(v) -> {
          io.println("Vault created and signed in.")
          run_loop(Some(v), True)
        }
        Error(e) -> {
          io.println("Error creating vault: " <> vault_error_to_string(e))
          run_loop(None, False)
        }
      }
    }
  }
}

fn handle_sign_in() -> Nil {
  let name = ui.prompt("Vault name: ")
  let pw = ui.read_password("Master password: ")

  case vault.open_vault(name, pw) {
    Ok(v) -> {
      io.println("Signed in successfully.")
      run_loop(Some(v), True)
    }
    Error(e) -> {
      io.println("Error: " <> vault_error_to_string(e))
      run_loop(None, False)
    }
  }
}

fn handle_add_password(
  current_vault: Option(vault.Vault),
  signed_in: Bool,
) -> Nil {
  case signed_in, current_vault {
    False, _ | _, None -> {
      io.println("Error: Not signed in")
      run_loop(current_vault, signed_in)
    }
    True, Some(v) -> {
      let record_name = ui.prompt("Record name: ")
      let username = ui.prompt("Username: ")
      let password = ui.read_password("Password: ")

      let new_record =
        record.PasswordRecord(
          name: record_name,
          username: username,
          password: password,
        )

      let updated_vault = vault.Vault(..v, records: [new_record, ..v.records])

      case vault.save_vault(updated_vault) {
        Ok(_) -> {
          io.println("Record added and vault saved.")
          run_loop(Some(updated_vault), True)
        }
        Error(e) -> {
          io.println("Error saving vault: " <> vault_error_to_string(e))
          run_loop(Some(v), True)
        }
      }
    }
  }
}

fn handle_fetch_password(
  current_vault: Option(vault.Vault),
  signed_in: Bool,
) -> Nil {
  case signed_in, current_vault {
    False, _ | _, None -> {
      io.println("Error: Not signed in")
      run_loop(current_vault, signed_in)
    }
    True, Some(v) -> {
      let name = ui.prompt("Record name: ")

      let found =
        list.find(v.records, fn(r: record.PasswordRecord) { r.name == name })

      case found {
        Ok(r) -> {
          io.println("Username: " <> r.username)
          io.println("Password: " <> r.password)
        }
        Error(_) -> io.println("Record not found.")
      }

      run_loop(Some(v), True)
    }
  }
}

fn vault_error_to_string(error: vault.VaultError) -> String {
  case error {
    vault.FileError(_) -> "File error"
    vault.CryptoError(_) -> "Decryption failed (wrong password?)"
    vault.InvalidVaultFile -> "Invalid vault file"
    vault.SerializationError -> "Serialization error"
  }
}
