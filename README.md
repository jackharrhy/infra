# infra (v2 — `bowring` + `newport`)

Minimal, Docker-free public ingress on **`bowring`** (OVH VPS: Caddy + `workerd` systemd units for `@harrhy/hub` and `@harrhy/telemetry`) paired with a trimmed **`newport`** home server over Tailscale.

> Everything from v1 (`mug`, Traefik edge, ZITADEL, Jellyfin/`*arr`, AWS SES, 45KB `cli.py`) lives safely in git history on `main`.

## Layout

- `hosts/bowring/` — Pure **Caddy + `workerd`** public edge (`Caddyfile`, `bootstrap.sh`, `systemd/*.service`, `CUTOVER_TODO.md`). Zero Docker.
- `hosts/newport/` — Trimmed home server (`compose.yml`, `adguardhome`, game servers, remaining side-apps until absorbed into `@harrhy/hub`, plus future `nexxeln/torrential`).
- `dns/` — `octoDNS` zone configs.
- `testbed/` — Local 2-VM Lima testbed (`test-bowring` + `test-newport`) + `verify.sh` end-to-end routing assertions.

## Local 2-VM Testbed

```sh
limactl start --yes --name=test-newport testbed/test-newport.yaml
limactl start --yes --name=test-bowring testbed/test-bowring.yaml
./testbed/verify.sh
```
