# 12. Back up off-site to Cloudflare R2 and test restores

Date: 2026-11-07

Replicas protect against a lost node, not against a lost house or a mistaken delete, so Postgres, encrypted volumes and etcd are each copied to their own R2 bucket by their own tool with their own credentials. Data that can be fetched again is not backed up. Postgres is stored twice: as a continuous archive for recovery to any moment, and as nightly dumps encrypted to a key that exists only offline. Cloudflare sees the key of the archive but not the key of the dumps. Recent dumps and etcd snapshots are locked against deletion. The other backups cannot be, because their tools rewrite objects, so a monthly offline copy covers what a stolen credential could erase. A backup counts only once it has been restored, so restores are rehearsed.

## Rejected

- Velero: it had carried manifests but never the volume contents.
- A NAS in the rack: deferred on cost, and it would stand in the same house.
- A local disk: it is lost together with the building.
- One shared bucket: retention and credentials of all backups would be tied together.
- A cheaper provider: the saving is small against the risk of a migration.
- age for the dumps: no maintained image ships it together with the database tools.
