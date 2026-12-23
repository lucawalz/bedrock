# 11. Serve through Traefik and a Cloudflare tunnel

Date: 2026-11-07

Public traffic reaches the cluster only through an outbound Cloudflare tunnel, so no port is open at home and the home address stays hidden. The hosts it serves are a short list in git, and everything else is refused. The price is that Cloudflare terminates public TLS and can read that traffic, and that its DNS records and access rules live in a dashboard outside git. Everything private stays on the internal ingress, Traefik, where the router's DNS answers internal names with one address and a single wildcard certificate, issued through DNS, covers them. An internal host therefore needs neither a public record nor an open port. Admin UIs are never routed through the tunnel.

## Rejected

- Forwarding a port: it publishes the home address and makes the home line the perimeter.
- A rented server as the public front: another machine to run and pay for.
- Terraform for the DNS records and access rules: a second tool with its own state for a handful of stable records.
- Certificates validated over HTTP: they need an open port and cannot be wildcards.
