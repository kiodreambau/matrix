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
