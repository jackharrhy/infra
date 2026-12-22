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
- [ ] Run `hosts/bowring/bootstrap.sh` (2G swap, Caddy, standalone `workerd`, Tailscale, UFW — zero Docker, zero Node/git)
- [ ] Join `bowring` to Tailscale: `sudo tailscale up --ssh --advertise-tags=tag:bowring`
- [ ] Add Tailscale ACL + SSH rule allowing `tag:ci` -> `tag:bowring` (`22`, user `jack`), create a Tailscale OAuth client (`devices:core` write + `auth_keys` write, tag `tag:ci`), and add `TS_OAUTH_CLIENT_ID` + `TS_OAUTH_SECRET` to both `infra` and `harrhy` GitHub repo secrets
- [ ] Verify Tailscale SSH works, then close public port 22: `sudo ufw delete allow 22/tcp`
- [ ] Copy `hosts/bowring/WORKFLOW_HARRHY_EXAMPLE.yml` into `harrhy/.github/workflows/deploy-bowring.yml`
- [ ] Merge PR #130 (`infra` workflow pushes `Caddyfile` + systemd units + `harrhy-deploy`) and trigger `harrhy` deploy
- [ ] Update DNS (`dns/` octoDNS) from `142.93.144.29` (`mug`) -> `51.222.138.167` (`bowring`) + add `*.harrhy.xyz` records
- [ ] Verify live TLS + 301 redirects + `newport` proxied routes
- [ ] **Destroy `mug` droplet on DigitalOcean** (saves ~\$17/mo!)
