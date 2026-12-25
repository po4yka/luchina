---
name: secure-local-storage
description: Use when changing Vault, encrypted SwiftData snapshots, Keychain access, session locking, migration or recovery from failed reads and writes. Use ios-privacy for data leaving the app.
license: GPL-3.0-or-later
---

# Preserve the local plan

Follow `Vault.open`, `readKey`, `read`, `write` and `Session` in
`Luchina/Data/Vault.swift`. Identify the last durable plan before each operation.

- Check that the protected directory is excluded from backup and that SwiftData
  stores one encrypted payload with CloudKit and autosave disabled.
- Allow key creation only when the store is empty and Keychain returns
  `errSecItemNotFound`. Preserve user presence and the device-only passcode policy.
  Cancellation, denied access and an inaccessible existing key must not initialize a new plan.
- Check authenticated decryption before decoding. Test a changed payload, a wrong
  temporary key, duplicate rows and an unreadable schema. Preserve the original bytes
  on failure. Never replace an unreadable snapshot with an empty household.
- Save the candidate before publishing it to the session. On failure, verify rollback
  and reopen the store to compare with the last successful plan.
- Lock while unlock is pending. Check that the generation guard rejects the old result
  and that the UI releases private state. Test migration with a synthetic old snapshot.

Use temporary keys and synthetic data. Never log secrets or remove user keys.
Report in-memory tests separately from physical iPhone checks for authentication,
file protection, backup exclusion and lock transitions.
