# 18. Keep passwords in Vaultwarden behind Pocket ID

Date: 2026-11-16

Passwords live in a self-hosted Vaultwarden, so that the vault is backed up, restored and patched like every other app and works with the Bitwarden clients. It holds the most sensitive data in the cluster and gets the narrowest exposure: internal only, no admin panel, no open registration. Sign-in goes through Pocket ID and nothing else, while the master password still decrypts the vault, so neither one alone opens it on a new device. When Pocket ID is down nobody can sign in, but the clients keep an offline copy that stays readable, and a change in git brings the direct login back. Away from home the vault is reached over the tailnet.

## Rejected

- A hosted password manager: the vault would sit outside the backups and the restore drills.
- Forward-auth in front of it: the Bitwarden clients call the API directly and cannot follow the redirect.
- Keeping the email and master password login beside Pocket ID: it would bypass the passkey and the group restriction.
