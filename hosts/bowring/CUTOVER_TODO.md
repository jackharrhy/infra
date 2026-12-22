# `bowring` Cutover & Consolidation Checklist

Everything required before cutting public DNS from `mug` (DigitalOcean) -> `bowring` (OVH) and destroying `mug`.

## 1. Finish Porting into `harrhy` (`@harrhy/hub` on `workerd`)
- [ ] **`plow.harrhy.xyz`** (`PlowOrb`) — finish active port from `where-the-plow`
- [ ] **`siliconharbour.dev`** (`HarbourOrb`) — finish absorbing Silicon Harbour + TechNL importers & MCP parity into Hub
- [ ] **`andrewgossecomposer.com`** — serve cleanly via `@harrhy/teacms` in Hub + move `api.andrewgossecomposer.com` media to R2/Hub assets (retires last non-Hub container from `mug`)
- [ ] **Auth (`auth.harrhy.xyz`)** — verify Hub-owned invisible `*.harrhy.xyz` ATProto/Spaces accounts cover existing users so ZITADEL (`auth.jackharrhy.dev`) can be retired cleanly
- [ ] **Home-cooked RSS** — add RSS reader to `@harrhy/hub` (allows retiring `miniflux` + `miniflux_db` on `newport`)

## 2. `newport` Cleanup & Simplification
- [ ] Replace 14-container Jellyfin/`*arr`/music stack with **`nexxeln/torrential`** (Tailscale-only)
- [ ] Remove ZITADEL (`jack-auth-db`, `jack-auth-api`, `jack-auth-ui`) and all 7 `oauth2-proxy` sidecars (already removed in `infra-v2/hosts/newport/compose.yml`)
- [ ] Progressively absorb queued `legacy/` side-apps into `@harrhy/hub` (`artbin`, `ref`, `marky`, `sluggers`, `steve`, `stickertrade`, `rotund`) and delete each domain from `hosts/bowring/Caddyfile` as it moves
- [ ] Later: migrate `stackcoin.world`

## 3. Go-Live on `bowring`
- [ ] Run `hosts/bowring/bootstrap.sh` (2G swap, Caddy, Tailscale, UFW — zero Docker)
- [ ] Join `bowring` to Tailscale (`sudo tailscale up`) and verify connectivity to `newport` (`100.123.66.70`)
- [ ] Deploy `@harrhy/hub` (`:4200`) and `@harrhy/telemetry` (`:4220`) via `hosts/bowring/systemd/*.service`
- [ ] Install `hosts/bowring/Caddyfile` to `/etc/caddy/Caddyfile` and reload Caddy
- [ ] Update DNS (`dns/` octoDNS) from `142.93.144.29` (`mug`) -> `51.222.138.167` (`bowring`) + add `*.harrhy.xyz` records
- [ ] Verify live TLS + 301 redirects + `newport` proxied routes
- [ ] **Destroy `mug` droplet on DigitalOcean** (saves ~\$17/mo!)
