# 91. Sign in through Pocket ID, and through Google for Crinkle

Date: 2026-12-26

Pocket ID is the identity provider for everything that administers the cluster. It signs in with passkeys, its clients are declared in git, and access is limited to one admin group. Admin UIs with weak or no login of their own sit behind one oauth2-proxy, and everyday `kubectl` access uses the same identity, so a stolen kubeconfig holds no credential. Users cannot change their own account, because the cluster trusts the email address as an identity and no mail server exists to verify one. The provider runs inside the cluster it protects, so an offline certificate remains as the way in when it is down.

Pocket ID stays unreachable from the internet, so public apps bring their own sign-in. Crinkle is used by two people on their phones, so it signs in through Google and admits only the addresses on an encrypted allowlist. That identity opens nothing else in the cluster. The price is that whoever loses their Google account loses Crinkle, and that Google sees each sign-in.

## Rejected

- Publishing Pocket ID for Crinkle: the login that guards the cluster would face the internet.
- Passwords in Crinkle: they need storage, resets and a mail server.
- Sign in with Apple: it needs a paid membership.
- Authentik, the previous provider: a server, a worker, Redis and a database for one person.
- Authelia: it has no interface for managing identities.
- oauth2-proxy without an identity provider: it leaves no room for more users or a second factor.
- A shared password per app: no identity, no second factor and no audit.
