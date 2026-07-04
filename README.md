# Dreambau Matrix

Production Matrix homeserver and Element Web PWA deployment for `dreambau.com`.

The Matrix server name is `dreambau.com`, so users become `@name:dreambau.com`.
Synapse is served at `matrix.dreambau.com`, and Element Web is served at
`chat.dreambau.com` or `element.dreambau.com`.

## Architecture

- Synapse: `matrixdotorg/synapse:v1.155.0`
- Database: `postgres:17.10-alpine`
- Web client: `vectorim/element-web:v1.12.22`
- Reverse proxy on the Dreambau server: existing K3s Traefik
- Public Matrix API: `https://matrix.dreambau.com`
- Element PWA: `https://chat.dreambau.com`
- Matrix discovery: `https://dreambau.com/.well-known/matrix/*`

Containers bind to localhost plus the K3s node interface. Traefik owns public
ports `80` and `443`.

## Server Bootstrap

Run this on the deployment host in `/srv/dreambau/matrix`:

```bash
./scripts/bootstrap-server.sh
./scripts/start.sh
./scripts/register-admin.sh
./scripts/register-user.sh alice "Alice"
./scripts/provision-bots.sh
./scripts/healthcheck.sh
./scripts/smoke-test.sh
./scripts/install-backup-cron.sh
```

`bootstrap-server.sh` creates `.env` on first run, generates secrets, renders
Synapse and Element config, and generates the Synapse signing key if needed.

Do not commit `.env` or `data/`.

Normal user credentials are stored under `data/users/*.env` on the server.
Hermes/OpenClaw bot credentials are copied to `data/bots/*.env` for the bot
runtimes. These files contain passwords and access tokens.

## Local Deploy From This Machine

```bash
./scripts/deploy-to-dreambau.sh
```

This syncs the repo to `dreambau:/srv/dreambau/matrix` and starts the stack.

## DNS

See `docs/dns.md`.

Short version:

- `matrix.dreambau.com` -> Dreambau server IPv4
- `chat.dreambau.com` -> Dreambau server IPv4
- optional `element.dreambau.com` -> Dreambau server IPv4
- `dreambau.com` -> Dreambau server IPv4 when this repo is responsible for
  Matrix discovery and apex-to-www redirect
- `dreambau.com/.well-known/matrix/client` -> `https://matrix.dreambau.com`
- `dreambau.com/.well-known/matrix/server` -> `matrix.dreambau.com:443`

If the apex website remains hosted outside this server, the `.well-known` paths
must be served by the website host or by a DNS/proxy layer such as Cloudflare.

## Tests

See `docs/e2e-test.md`.

The deployment is not complete until:

- Matrix client versions endpoint answers over HTTPS.
- `./scripts/smoke-test.sh` passes on the server.
- Both `.well-known` endpoints answer over HTTPS from `dreambau.com`.
- An admin and a normal user can log in.
- An encrypted room works across Web/PWA and a mobile Element client.
- Federation discovery passes for `dreambau.com`.

## Updates

Runtime versions are pinned in `compose.yml`; see `docs/versioning.md`.
Dependabot is configured to open weekly Docker Compose update PRs.

## Public Routing On The Dreambau Server

The Dreambau server already runs K3s with Traefik on public ports 80/443.
Therefore this repo keeps Synapse/Postgres/Element in Docker Compose and exposes
Synapse/Element only on localhost plus the K3s node interface `10.42.0.1`.

Apply public routing with:

```bash
./scripts/apply-k8s.sh
```

When local `kubectl` is unavailable, the script applies the manifest through
`DREAMBAU_SSH_HOST` and defaults to `dreambau-root`.

Root Matrix discovery for `dreambau.com` is intentionally separate. Apply it
only after the apex DNS decision is made:

```bash
./scripts/apply-root-discovery.sh
```

DNS for `matrix.dreambau.com`, `chat.dreambau.com`, optionally
`element.dreambau.com`, and `dreambau.com` if using the included discovery
route, must point to `46.225.160.119` before cert-manager can issue TLS
certificates.
