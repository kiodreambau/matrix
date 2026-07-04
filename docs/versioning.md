# Versioning

Runtime images are pinned in `compose.yml`:

- Synapse: `matrixdotorg/synapse:v1.155.0`
- Element Web: `vectorim/element-web:v1.12.22`
- Postgres: `postgres:17.10-alpine`

Dependabot checks Docker Compose weekly and opens pull requests for image
updates. Postgres major-version updates are ignored intentionally because they
need a database migration plan and tested rollback.

Before merging a runtime update:

```bash
cp .env.example .env
docker compose -f compose.yml config --quiet
rm .env
bash -n scripts/*.sh
```

On the server after deploying:

```bash
cd /srv/dreambau/matrix
./scripts/backup.sh
./scripts/start.sh
docker compose -f compose.yml restart synapse
./scripts/healthcheck.sh
./scripts/smoke-test.sh
./scripts/check-rooms.sh
```

`scripts/deploy-to-dreambau.sh` already performs the Synapse restart after
remote deploys so refreshed database containers do not leave stale connections
inside Synapse.
