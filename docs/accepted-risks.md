# Accepted risks

Known weaknesses that stay as they are, each with the reason or the condition that would change it. Risks tied to a recovery procedure are in the [disaster recovery runbook](disaster-recovery.md#known-gaps): unencrypted etcd snapshots, signing keys that never prompt, the reach of a stolen R2 token and the single API server.

## Network

- `vlan20` is a trusted interface on the router (`modules/router/firewall.nix`), so a device on VLAN 20 reaches every router port and is forwarded like a node. DHCP serves the three node reservations only, so a rogue device needs a static address and a switch port on VLAN 20. Per-port rules could break node traffic and are not worth that risk.
- The router forwards home-LAN traffic to the service VIP on ports 80 and 443. A home-LAN device that adds its own route through the router therefore reaches every internal login page. The login of each app, or forward-auth, is the gate.
- Tailscale accepts all traffic from `tailscale0` before the NixOS firewall sees it, so the tailnet policy in `tailscale/policy.hujson` is the only filter for what listens on a node.
- MetalLB runs frr-k8s, and with it FRR, on every node without any BGP or BFD peer.
- A device in the untrusted zone can bypass AdGuard with DNS-over-HTTPS to a hardcoded address, because the router blocks only DNS and DNS-over-TLS by port.
- Casting and discovery from the home LAN to the TV do not work, because the untrusted zone is isolated from the home LAN.

## Identity and access

- Membership in the Pocket ID group `admins` amounts to reading every Secret. The Flux web UI role reads no Secret directly, but it can create Jobs and CronJobs and patch workloads in every namespace, and a pod can mount any Secret of its namespace.
- The refresh token that `kubectl oidc-login` caches on the Mac keeps issuing cluster-admin tokens until it expires.
- Traefik can read every Secret in the namespaces it serves. That includes the static API key of Pocket ID, so code execution in Traefik could create an administrator. Traefik is reachable only through the Cloudflare tunnel, the home LAN and the tailnet, and Renovate proposes its updates.
- Traefik can also read the Prometheus service account token in `monitoring`, which never expires. The token reads metrics, nodes, pods and services, and no Secrets.
- Port 9500 of longhorn-manager serves the whole Longhorn API without a login, not only metrics. The network policy admits the Prometheus pods, so a compromised Prometheus controls the volumes.
- The registry at `registry.syslabs.dev` answers anonymous reads. It holds copies of public images, and no user can push. Traefik sees every client as the node that holds the service VIP, so an address allow list cannot restrict it. Closing it needs an access policy in zot and registry credentials on every node.

## Data

- The git history of this public repository holds SOPS ciphertext encrypted to retired keys. The credentials behind it were rotated in November 2026.
- The `paperless-gpt` volume is not encrypted. It holds the change history of titles, tags and correspondents, has no off-site backup, and moves to `longhorn-encrypted` the next time it is recreated.
- Pocket ID, Paperless, Open WebUI, LiteLLM and Crinkle encrypt their Postgres connections but do not verify the server certificate. CloudNativePG rotates its CA with the 90-day certificates, so the CA cannot be pinned in git. Vaultwarden has not been checked.
- ntfy sends the ID of every message and a hash of the topic address to `ntfy.sh`, which wakes the iPhone app through Apple push. The content of a message stays in the cluster.

## Supply chain

- Flux verifies no commit signature. The protection is the GitHub ruleset that requires signed commits, which a repository admin can bypass.
- Charts are pinned by version and their signatures are not verified. A chart published again under the same version would apply its templates on the next reconcile. The images inside stay pinned by digest.
- The repository has one maintainer, so `main` requires no approval and `ci-gate` is the gate. The Scorecard alerts for code review, branch protection, fuzzing and the CII badge are dismissed on GitHub for that reason. The dismissals cite ADR 0014, a deleted record that this section replaces.
- Open WebUI v0.13.4 was accepted with PyJWT 2.13.0 (CVE-2026-102268) and Authlib 1.7.2 (CVE-2026-96760). Cloudflare Access admits one GitHub identity before a public request reaches the app, and on the LAN and the tailnet its own login is the gate. The acceptance was made for v0.13.4 and has not been rechecked for a later version. It ends with the first release that ships fixed versions of both libraries.
