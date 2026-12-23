# 7. Share one CloudNativePG cluster with per-app databases

Date: 2026-11-07

All apps share one Postgres cluster run by CloudNativePG, with one instance on each node. Each app declares its own role and database in its own folder, and a login reaches only the database that carries its name. The one exception is a read-only role for the nightly dumps. A commit waits for one standby, but the primary keeps accepting writes when no standby is left, because a stopped database during routine maintenance would do more harm than a short durability gap without anyone on call. The instances replicate among themselves, so their volumes have a single replica, and a lost node's instance is replaced by hand. One cluster is one failure domain, which is the accepted price.

## Rejected

- A cluster per app: it multiplies replicas, backups and memory on three small nodes.
- One shared login: any app could read every other app's data.
- A Postgres chart with setup Jobs: roles and schemas become procedural state that nothing repairs.
- Crossplane: a second control plane beside a server that still has to be operated.
- Requiring a standby for every commit: writes to every app would stop whenever no standby is available, for example during maintenance.
- Replicated volumes under each instance: every change would be written nine times.
