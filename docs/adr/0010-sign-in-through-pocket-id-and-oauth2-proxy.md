# 10. Sign in through Pocket ID and oauth2-proxy

Date: 2026-11-07

Pocket ID is the only identity provider. It signs in with passkeys, and its clients are declared in git. Admin UIs with weak or no login of their own sit behind one oauth2-proxy, and everyday `kubectl` access uses the same identity, so a stolen kubeconfig holds no credential. Access is limited to one admin group. Users cannot change their own account, because the cluster trusts the email address as an identity and no mail server exists to verify one. The provider runs inside the cluster it protects, so an offline certificate remains as the way in when it is down. It is not reachable from the internet, so the one public app that needs a login keeps its own.

## Rejected

- Authentik, the previous provider: a server, a worker, Redis and a database for one person, with configuration that lived mostly in the database.
- Authelia: it has no interface for managing identities.
- oauth2-proxy without an identity provider: it knows no applications and leaves no room for more users or a second factor.
- A shared password per app: no identity, no second factor and no audit.
