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
