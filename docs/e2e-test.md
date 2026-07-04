# End-To-End Test Checklist

Run these after DNS and TLS are live.

## Automated Smoke Test

On the Dreambau server:

```bash
cd /srv/dreambau/matrix
./scripts/smoke-test.sh
```

This creates two fresh local smoke-test accounts, logs them in through
`https://matrix.dreambau.com`, creates a private room, joins the second user,
and checks for the Matrix room encryption state. The generated credentials are
stored in `data/smoke-test.env` on the server for audit/debugging. This does not
replace the manual Element device-verification test.

## Server Discovery

After DNS records are saved:

```bash
./scripts/finalize-dns.sh
```

Run the public readiness check:

```bash
./scripts/check-public-readiness.sh
```

This checks DNS, Synapse HTTPS, Element Web, the optional `element` alias, and
the two root `.well-known` discovery endpoints.

```bash
curl -i https://dreambau.com/.well-known/matrix/server
curl -i https://dreambau.com/.well-known/matrix/client
curl -i https://matrix.dreambau.com/_matrix/client/versions
```

Expected:

- HTTP 200 for all commands.
- `m.server` points to `matrix.dreambau.com:443`.
- `m.homeserver.base_url` points to `https://matrix.dreambau.com`.

## Account And E2EE

1. Log into Element Web at `https://chat.dreambau.com`.
2. Log into a mobile Element client with the same homeserver.
3. Create a private room.
4. Verify room encryption is enabled. Synapse defaults newly-created private
   rooms to encryption after `encryption_enabled_by_default_for_room_type:
   invite` is active.
5. Send text and a small file.
6. Verify the second device can read after key verification or key backup setup.
7. Invite a second normal test user and repeat.

## Federation

1. Invite an external Matrix user into a test room.
2. Send messages both ways.
3. Check federation discovery with a public federation tester.

## Bot Smoke Test

Planned bot users:

- `@hermes:dreambau.com`
- `@openclaw:dreambau.com`

Each bot should have its own token, own room membership, and own runtime.
