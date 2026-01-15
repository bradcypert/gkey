# gkey

A local-first password manager written in Gleam, converted from [pkey](https://github.com/bradcypert/pkey).

**Note:** This is a learning project. Do not use it to store sensitive passwords in production.

## Features

- Local-only password storage with encrypted vaults
- AES-256-GCM encryption using Erlang's `:crypto` module
- PBKDF2-HMAC-SHA256 key derivation (100,000 iterations)
- Simple CLI interface for managing password records

## Installation

```sh
gleam build
```

## Usage

Run the password manager:

```sh
gleam run
```

You'll be presented with a menu:
1. **Create vault** - Create a new encrypted vault with a master password
2. **Sign in** - Open an existing vault
3. **Add password** - Store a new password record (name, username, password)
4. **Fetch password** - Retrieve a stored password by name
5. **Quit** - Exit the application

Vaults are stored as `.gkvault` files in the current directory.

## Cryptography

Unlike the original D implementation which used libsodium (ChaCha20-Poly1305), this Gleam version uses:
- **AES-256-GCM** for authenticated encryption (via Erlang's `:crypto` module)
- **PBKDF2-HMAC-SHA256** for key derivation instead of Argon2
- 16-byte salt (stored with each vault)
- 12-byte IV (regenerated on each save)

## Development

```sh
gleam run   # Run the project
gleam test  # Run the tests
```
