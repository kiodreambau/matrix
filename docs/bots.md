# Hermes And OpenClaw In Matrix

Hermes and OpenClaw should be separate Matrix identities, not shared admin
tokens.

Recommended users:

- `@hermes:dreambau.com`
- `@openclaw:dreambau.com`

Provision them on the server with:

```bash
cd /srv/dreambau/matrix
./scripts/provision-bots.sh
```

This creates:

- `data/users/hermes.env`
- `data/users/openclaw.env`
- `data/bots/hermes.env`
- `data/bots/openclaw.env`

The bot files contain `MATRIX_USER_ID`, `MATRIX_PASSWORD`, and
`MATRIX_ACCESS_TOKEN`. Keep them server-side and copy each file only into its
matching runtime.

Recommended shape:

- One access token per bot.
- Invite-only control rooms.
- Clear display names and avatars.
- No shared runtime between Hermes and OpenClaw.
- Keep bot config in `kiodreambau/kiohermes` and `kiodreambau/kioclaw`, not in
  this infrastructure repo.

Suggested runtime environment variables:

```bash
MATRIX_HOMESERVER_URL=https://matrix.dreambau.com
MATRIX_SERVER_NAME=dreambau.com
MATRIX_USER_ID=@hermes:dreambau.com
MATRIX_ACCESS_TOKEN=...
```

Use the corresponding `@openclaw:dreambau.com` values for OpenClaw.

Default control rooms are created by:

```bash
cd /srv/dreambau/matrix
./scripts/provision-rooms.sh
```

Use `data/rooms/default.env` to find the `HERMES_TASKS_ROOM_ID` and
`OPENCLAW_TASKS_ROOM_ID` values for the bot runtimes.
