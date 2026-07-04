# Hermes And OpenClaw In Matrix

Hermes and OpenClaw should be separate Matrix identities, not shared admin
tokens.

Recommended users:

- `@hermes:dreambau.com`
- `@openclaw:dreambau.com`

Recommended shape:

- One access token per bot.
- Invite-only control rooms.
- Clear display names and avatars.
- No shared runtime between Hermes and OpenClaw.
- Keep bot config in `kiodreambau/kiohermes` and `kiodreambau/kioclaw`, not in
  this infrastructure repo.

