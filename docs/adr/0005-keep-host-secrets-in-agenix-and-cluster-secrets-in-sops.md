# 5. Keep host secrets in agenix and cluster secrets in SOPS

Date: 2026-11-07

Two tools hold secrets because their consumers run at different times. A host needs its join token, tailnet key and backup credentials before Kubernetes exists, so agenix encrypts them to each machine's SSH host key in this repository. The cluster needs Secrets that Flux can apply, so SOPS files live in a separate private repository that Flux decrypts. This repository is public, and ciphertext published once cannot be recalled when a key leaks or a cipher ages. The one exception is the deploy key that lets Flux read the private repository. Decryption rests on two keys, one in the Secure Enclave of the admin Mac and one held offline and in the cluster.

## Rejected

- Sealed Secrets: it covers cluster secrets only, so hosts would still need a second tool.
- Vault: a service to run, secure and keep available, which one operator does not need.
- Cluster ciphertext in this public repository: every secret ever committed becomes readable the moment the key is exposed.
- Making this repository private: it exists to be read.
