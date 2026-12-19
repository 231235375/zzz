# Nobe brand and data migration

This document defines the one-time upgrade from the former Hook identifiers to Nobe identifiers. It is intentionally conservative: do not drop the old database, Redis keys, or migration ledger as part of an application deploy.

## Naming decisions

- Application-owned defaults and public configuration use the `NOBE_*` namespace.
- The PostgreSQL database created by a fresh deployment is named `nobe`.
- Redis application keys use the `nobe` prefix after the one-time key migration.
- Rust package, executable, source-directory, Docker service, and release-asset names use `nobe_backend` / `nobe_frontend` / `nobe` consistently.
- `seaql_migrations` remains the SeaORM migration ledger table. It is a framework-owned table name, not an application brand identifier. Renaming it without changing SeaORM's migration tracking implementation would cause migration state to be lost.
- Business tables retain their domain names. They do not contain the old brand, so renaming them would add risk without improving brand consistency.

## PostgreSQL database-name migration

PostgreSQL does not support renaming the currently connected database. The upgrade must create a new database and copy the existing database into it during a maintenance window.

1. Stop Nobe and any worker process that writes to the database.
2. Take and verify a backup of the old database before changing anything.
3. Create the new database named `nobe` with the same owner, encoding, locale, and extensions as the source database.
4. Restore the backup into `nobe`.
5. Point the Nobe configuration at the new database and run the normal migration command.
6. Start the application and verify authentication, provider keys, users, balances, request history, and scheduled jobs.
7. Keep the old database read-only until the new deployment has passed the agreed observation period. Do not drop it automatically.

Rollback: stop the new deployment and restore the previous database connection string. The old database remains unchanged throughout the migration.

Example commands (replace placeholders; do not put passwords directly on the command line):

```sh
pg_dump --format=custom --no-owner --file=/secure-backup/hook.dump "$OLD_DATABASE_URL"
createdb --maintenance-db="$ADMIN_DATABASE_URL" --owner="$DB_OWNER" nobe
pg_restore --exit-on-error --no-owner --dbname="$NOBE_DATABASE_URL" /secure-backup/hook.dump
```

The commands above are an operator-run migration procedure, not an automatic startup action. A deployment must never silently create an empty `nobe` database and continue when the old database still contains production data.

## Redis key-prefix migration

Redis keys must be moved in the same logical Redis database. The migration must:

- stop all application writers first;
- enumerate only keys matching the exact old prefix `hook:*`;
- map each key to `nobe:<suffix>`;
- refuse to overwrite a destination key that already exists;
- use an atomic rename for each key and preserve its TTL;
- report moved, skipped, and failed key counts;
- be safe to rerun after interruption;
- retain a backup/snapshot until application verification succeeds.

Do not use `FLUSHDB`, `FLUSHALL`, or wildcard deletion. If a destination key already exists, investigate the collision instead of overwriting either value. Example: `bash scripts/migrate-redis-prefix.sh` for dry run, then `bash scripts/migrate-redis-prefix.sh --apply` after stopping writers and taking a Redis backup.

## Migration-ledger and table policy

The SeaORM `seaql_migrations` ledger and its version values are part of migration bookkeeping. Keep them intact unless a dedicated, tested migration changes the migration framework's tracking table and verifies every recorded version. Current domain table names are brand-neutral and remain unchanged.

## Implementation order

1. Add tested database and Redis migration tooling with dry-run/report modes.
2. Switch fresh-install defaults and remove `HOOK_*` fallback variables.
3. Rename Rust packages, source directories, executable names, Docker service names, and release assets atomically with all references updated.
4. Run migration-preservation, backend, frontend, Docker smoke, and installer tests.
5. Publish an upgrade guide and only then merge the migration PR.

No data migration is performed automatically by application startup.
