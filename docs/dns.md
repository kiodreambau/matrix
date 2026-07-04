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

This repo includes a separate K3s route for option 2 in
`k8s/dreambau-root-discovery.yaml`. Apply it only after the apex DNS decision:

```bash
./scripts/apply-root-discovery.sh
```

It serves the two Matrix discovery JSON files from `dreambau.com` and redirects
all other apex requests to `https://www.dreambau.com`.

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

Do not use `_matrix-fed._tcp.dreambau.com` SRV as a shortcut for the current
setup. Matrix federation SRV fallback still requires the contacted server to
present a valid TLS certificate for the original server name, `dreambau.com`.
The current Synapse route correctly presents a certificate for
`matrix.dreambau.com`. The clean path remains `.well-known/matrix/server`, which
delegates federation to `matrix.dreambau.com:443`.

Current Dreambau deployment status:

- `matrix.dreambau.com` points to `46.225.160.119`.
- `chat.dreambau.com` points to `46.225.160.119`.
- `element.dreambau.com` still needs an A record to `46.225.160.119` if the
  alias should be live.
- `dreambau.com` still needs a conscious apex decision before Matrix discovery
  is complete for `@user:dreambau.com` federation and simple mobile login.

## Finalization After DNS Changes

After Squarespace DNS can be edited, set:

| Name | Type | Value |
| --- | --- | --- |
| `element` | A | `46.225.160.119` |
| `@` / apex `dreambau.com` | A | `46.225.160.119`, if this server should serve Matrix discovery and redirect apex traffic to `www.dreambau.com` |

Then run:

```bash
cd /srv/dreambau/matrix
./scripts/finalize-dns.sh
```

The script waits for DNS propagation, applies the normal Matrix routes, applies
root Matrix discovery, waits for cert-manager certificates, and runs the public
readiness check.
