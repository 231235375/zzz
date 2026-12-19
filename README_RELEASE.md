# Nobe Release Package

This package contains the Nobe backend binary with embedded frontend assets.

## Contents

- `bin/hook_backend`: Nobe API server and embedded web UI.
- `bin/generate_password_hash`: helper for generating the initial admin password hash.
- `config/config.example.yaml`: binary deployment configuration template.
- `LICENSE`: MIT license.

## Runtime Requirements

Binary packages do not start PostgreSQL or Redis. Provide both services before running Nobe.

Docker Compose Source Build remains the recommended first deployment path when you want Nobe, PostgreSQL, and Redis managed together.

## Install From GitHub Release

```bash
curl -fsSL https://github.com/zzispp/Nobe/releases/latest/download/install.sh | sudo bash
```

To install a specific version:

```bash
curl -fsSL https://github.com/zzispp/Nobe/releases/download/v0.1.0/install.sh | sudo bash -s -- --version v0.1.0
```

The installer downloads the platform package, verifies it against `SHA256SUMS`, installs it under `/opt/nobe/releases/<version>`, updates `/opt/nobe/current`, and creates `/etc/nobe/config.yaml` when it does not already exist.

## Configure

Edit `/etc/nobe/config.yaml` after installation.

Generate an admin password hash:

```bash
/opt/nobe/current/bin/generate_password_hash "your-password"
```

Set these values before starting Nobe:

- `database.url`
- `redis.url`
- `jwt.secret`
- `security.provider_key_secret`
- `admin.username`
- `admin.email`
- `admin.password_hash`

## Run

```bash
/opt/nobe/current/bin/hook_backend --config /etc/nobe/config.yaml migration up
/opt/nobe/current/bin/hook_backend --config /etc/nobe/config.yaml
```
