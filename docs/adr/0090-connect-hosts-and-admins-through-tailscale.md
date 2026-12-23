# 90. Connect hosts and admins through Tailscale

Date: 2026-06-15

Hosts and admin devices reach each other over Tailscale, although its control plane is a hosted service run by a third party. Its servers coordinate the network but are not meant to carry the traffic between devices, and in return no peer list or public home endpoint has to be maintained by hand. The router offers the server network to the tailnet, and every node is also a member itself, so the nodes stay reachable when Tailscale on the router fails. The access policy is kept in git and pasted into the admin console. Signing devices, which limits how far the hosted service has to be trusted, is decided in [0017](0017-lock-the-tailnet-to-signed-devices.md).

## Rejected

- A self-hosted WireGuard hub, the earlier setup: every peer was a manual entry, and the home line had to be a fixed public endpoint.
- Headscale or NetBird: another control plane to run and patch, which is the work this decision removes.
- ZeroTier: it routes through its own root servers and is less declarative.
