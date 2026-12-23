# 4. Keep a stable cluster CA under an offline root

Date: 2026-11-07

The cluster's certificate authorities chain to a root created once and kept only on an encrypted offline medium. K3s would otherwise create a new CA with every new datastore, while the join tokens in git pin the CA; after the first wipe both agents refused to join for that reason. The tokens now pin the root, so a wiped server comes back trusted with nothing changed in git. The root key never reaches a host. The authorities below it are encrypted in the repository, are installed only before the first K3s start, and can be issued again from the root without breaking the tokens. Losing the root means a new root and new tokens at the next issue.

## Rejected

- Letting K3s generate its CA and pinning the token again after every rebuild: a rebuild would no longer work from git alone.
- A short token that pins nothing: agents would join without checking which server they talk to.
