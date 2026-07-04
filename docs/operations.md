# Operations

## Users

Create normal users on the server:

```bash
cd /srv/dreambau/matrix
./scripts/register-user.sh alice "Alice"
```

Credentials and the latest access token are stored in `data/users/alice.env`.
Do not commit or paste those files.

## Bots

Provision Hermes and OpenClaw:

```bash
cd /srv/dreambau/matrix
./scripts/provision-bots.sh
```

Bot credentials are stored in `data/bots/`.

## Rooms

Create the default private rooms:

```bash
cd /srv/dreambau/matrix
./scripts/provision-rooms.sh
./scripts/check-rooms.sh
```

This creates and records:

- `Dreambau Familie`
- `Dreambau Arbeit`
- `Hermes Aufgaben`, with `@hermes:dreambau.com` invited
- `OpenClaw Aufgaben`, with `@openclaw:dreambau.com` invited

Room IDs are stored in `data/rooms/default.env`. All rooms are private and
include Matrix encryption state.

## Backups

Run a manual backup:

```bash
cd /srv/dreambau/matrix
./scripts/backup.sh
```

Install the daily 03:17 UTC cron job:

```bash
cd /srv/dreambau/matrix
sudo ./scripts/install-backup-cron.sh
```

Backups include the Synapse database dump, Synapse data, and `.env`, so treat
them as sensitive.

## Monitoring

Run the combined monitor manually:

```bash
cd /srv/dreambau/matrix
./scripts/monitor.sh
```

Install the 15-minute cron job:

```bash
cd /srv/dreambau/matrix
sudo ./scripts/install-monitor-cron.sh
```

Logs are written to `/var/log/dreambau-matrix-monitor.log`. The monitor treats
local Synapse/Element/room checks as required and reports public DNS/discovery
readiness separately until `element.dreambau.com` and root Matrix discovery are
finished.
