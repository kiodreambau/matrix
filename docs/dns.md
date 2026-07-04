# DNS And Discovery

Matrix identity should remain `dreambau.com`.

Required records:

| Name | Type | Value |
| --- | --- | --- |
| `matrix.dreambau.com` | A | Dreambau server IPv4 |
| `chat.dreambau.com` | A | Dreambau server IPv4 |
| `element.dreambau.com` | A | Dreambau server IPv4, optional alias |
| `dreambau.com` | A | Dreambau server IPv4, if this repo serves Matrix discovery and redirects the apex website to `www.dreambau.com` |

Required HTTP discovery on `https://dreambau.com`:

`/.well-known/matrix/server`

```json
{"m.server":"matrix.dreambau.com:443"}
```

`/.well-known/matrix/client`

```json
{"m.homeserver":{"base_url":"https://matrix.dreambau.com"}}
```

Both discovery responses need:

```text
Access-Control-Allow-Origin: *
Content-Type: application/json
```

This repo includes a K3s route for option 2. It serves the two Matrix discovery
JSON files from `dreambau.com` and redirects all other apex requests to
`https://www.dreambau.com`.

If Squarespace/Webflow can serve arbitrary `.well-known/matrix/*` JSON files,
you can keep the apex website hosted there and add the JSON responses at the
website host instead. Otherwise use one of these options:

1. Put Cloudflare in front of `dreambau.com` and answer only the two
   `.well-known` routes with a Worker while proxying the website normally.
2. Point `dreambau.com` to the Dreambau server and reverse proxy the existing
   website or redirect to `www.dreambau.com` for all routes except
   `.well-known/matrix/*`.
3. Accept manual mobile setup by entering `https://matrix.dreambau.com` as the
   custom homeserver, but this is worse for family onboarding.
