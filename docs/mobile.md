# Mobile And PWA

## PWA

Use `https://chat.dreambau.com` in Safari or Chrome and install it to the home
screen. Element Web already provides the app manifest; this repo controls the
homeserver config and branding.

The Dreambau Element Web tracking repo is:

```text
https://github.com/kiodreambau/elementweb
```

Current state: Dreambau uses the official `vectorim/element-web:v1.12.22`
container. The tracking repo records when a real fork becomes necessary.

## iOS

Phase 1: use the official Element X iOS app and select `dreambau.com`.

Until root Matrix discovery is live, use this custom homeserver instead:

```text
https://matrix.dreambau.com
```

Phase 2: fork/build Element X iOS in `kiodreambau/elementios` when custom
branding or default server behavior is needed. That requires:

- Xcode
- Apple Developer team
- Bundle ID
- signing profile
- TestFlight or developer-mode device install

The Dreambau Element iOS tracking repo is:

```text
https://github.com/kiodreambau/elementios
```
