# 16. Boot nodes through Secure Boot and unlock LUKS with the TPM

Date: 2026-11-13

The nodes stand in a home without physical access control, and a removed disk used to expose the host keys that decrypt every host secret. Each root is now encrypted, and the nodes boot through Secure Boot with images signed by keys made for this estate. The TPM unlocks the disk without a PIN, because the nodes must return from a power cut with nobody present. The enrolment policy releases the key only for the expected firmware and Secure Boot state, and only before any encrypted volume has been opened, so that a substituted disk cannot obtain it. The kernel is not part of that policy, since Secure Boot checks its signature. A firmware change stops at a prompt for a recovery key held offline. The router has no TPM and stays unencrypted. No firmware password is set, so the firmware is checked before a recovery key is typed.

## Rejected

- Plain disks: a stolen disk gives up every host secret.
- A TPM PIN or a passphrase: an unattended node would not restart.
- Measured boot through `systemd-pcrlock`: the TPM in these machines lacks a command it needs.
- Binding the key to the exact boot image: every rebuild would break the unlock.
