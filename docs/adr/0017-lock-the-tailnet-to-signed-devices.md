# 17. Lock the tailnet to signed devices

Date: 2026-11-15

A device joins the tailnet only when one of two trusted devices, the admin Mac or the iPhone, has signed it. Without the lock, a leaked auth key or a compromised Tailscale account would be enough to join, because the coordination server alone decides who is trusted, and the admin's devices may reach everything. The lock takes that decision away from the server. The price is manual work: every reinstalled host reaches nothing until it is signed, which looks like a network fault, and the secrets that can turn the lock off have to be kept offline. Tailscale support also holds one such secret as the last resort, accepted knowing that using it ends the lock for good.

## Rejected

- Leaving the lock off, the earlier choice: it avoided signing and custody of secrets, but trusted the coordination server alone.
- Device approval: it cannot be combined with the lock.
- Auth keys signed in advance: Tailscale advises against them.
