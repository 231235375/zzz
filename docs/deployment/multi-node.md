# Multi-node Nobe API deployment

This deployment runs one Nobe API container on each application server. All nodes use the same external PostgreSQL database and Redis instance, while a load balancer distributes HTTP traffic between healthy nodes.

## Architecture

```text
Clients
  |
HTTPS load balancer (Nginx / HAProxy / cloud LB)
  |----------------------+------------------|
  |                      |                  |
Nobe API node 1      Nobe API node 2     Nobe API node 3
  |                      |                  |
  +----------------------+------------------+
                         |
              Shared PostgreSQL + Redis
```

The regular `docker-compose.yml` remains the single-server bundle that runs PostgreSQL, Redis, and Nobe together. For multi-node deployments, use `docker-compose.cluster.yml`; it starts only Nobe and does not create local database or Redis containers.

## Requirements

- One PostgreSQL database shared by all API nodes.
- One Redis deployment shared by all API nodes.
- A load balancer with health checks against `GET /health`.
- The same Nobe release/commit and configuration secrets on every API node.
- Network access from every API node to PostgreSQL and Redis. Do not expose either datastore publicly.

## Configure each API node

On every API server, clone the same commit into `/www/wwwroot/nobe`:

```bash
git clone https://github.com/231235375/zzz.git /www/wwwroot/nobe
cd /www/wwwroot/nobe
cp .env.cluster.example .env.cluster
```

Edit `.env.cluster`. Set the external connection URLs and generate two independent secrets. For example:

```bash
openssl rand -hex 48
openssl rand -hex 48
```

Use the first value for `NOBE_JWT_SECRET` and the second for `NOBE_PROVIDER_KEY_SECRET`. **Copy the exact same values** to every API node. The database URL, Redis URL, admin bootstrap username/email/password, and Redis key prefix (currently fixed to `nobe`) must also be consistent.

Encode the initial admin password without a trailing newline:

```bash
printf %s 'replace-with-your-admin-password' | base64 -w0
```

Set the resulting value as `NOBE_ADMIN_PASSWORD_B64`. Protect `.env.cluster` because it contains production secrets:

```bash
chmod 600 .env.cluster
```

If a node is behind a local Nginx/HAProxy instance, keep `NOBE_BIND_ADDRESS=127.0.0.1`. If a central load balancer connects directly to the node, set `NOBE_BIND_ADDRESS=0.0.0.0` and allow port 5555 only from the load balancer addresses in the server firewall.

## Start the cluster safely

Start the first API node first. Its container runs the database migration command before starting the API:

```bash
docker compose --env-file .env.cluster -f docker-compose.cluster.yml up -d --build
docker compose --env-file .env.cluster -f docker-compose.cluster.yml logs -f nobe
```

Verify `http://127.0.0.1:5555/health` returns success. Then start the remaining nodes with the same commands and the same application commit and shared configuration.

Check a node with:

```bash
docker compose --env-file .env.cluster -f docker-compose.cluster.yml ps
curl -fsS http://127.0.0.1:5555/health
```

## Nginx load-balancer example

Place this in the Nginx configuration on the load-balancer host. Replace the private addresses with the API node addresses. If Nginx runs on each API node, use `127.0.0.1:5555` as the only upstream instead.

```nginx
upstream nobe_api {
    least_conn;
    server 10.0.0.11:5555 max_fails=3 fail_timeout=10s;
    server 10.0.0.12:5555 max_fails=3 fail_timeout=10s;
    server 10.0.0.13:5555 max_fails=3 fail_timeout=10s;
    keepalive 64;
}

server {
    listen 443 ssl;
    http2 on;
    server_name api.example.com;

    # Configure ssl_certificate and ssl_certificate_key for your certificate.

    location / {
        proxy_pass http://nobe_api;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_buffering off;
        proxy_read_timeout 3600s;
        proxy_send_timeout 3600s;
    }
}
```

Configure the load balancer's active health check to request `GET /health` and remove unhealthy nodes. Keep streaming responses unbuffered and use long read/send timeouts for model streams.

## Multi-node coordination and operational notes

- Authentication uses signed tokens; keep the JWT secret identical across nodes so a token is accepted regardless of which node receives the request.
- OAuth/authentication tickets, captcha state, RBAC/cache data, provider cooldowns, and proxy scheduling snapshots use shared Redis.
- Business data, billing, request records, and scheduler state use shared PostgreSQL.
- The scheduler uses database-backed due-task claims/leases and PostgreSQL advisory transaction locks. Multiple API nodes may run the scheduler loop, but a task claim/lock is coordinated through the shared database so the same task is not intentionally executed concurrently by multiple nodes.
- Do not give each node a separate PostgreSQL database or Redis instance. Do not use different Redis prefixes or encryption/JWT secrets.
- Keep all nodes on the same application version during a rolling deployment. Upgrade one node at a time, wait for it to become healthy, then continue to the next.
- The load balancer should stop sending new requests to a node before it is restarted. Long-running streams may be interrupted during node restarts; allow connection draining where supported.
- This is API-node high availability, not automatic PostgreSQL/Redis high availability. Use managed HA PostgreSQL/Redis or configure their own replication, failover, backups, and monitoring.
- The sample Compose file builds from source independently on each node. For repeatable production rollouts, build one immutable image per commit and distribute the same image to every node.

## Update one node at a time

On each API node, drain it from the load balancer, then run:

```bash
cd /www/wwwroot/nobe
git pull --ff-only
docker compose --env-file .env.cluster -f docker-compose.cluster.yml up -d --build
curl -fsS http://127.0.0.1:5555/health
```

Return the node to the load balancer only after the health check succeeds. Repeat for the other nodes. Do not run `docker compose down -v`.
