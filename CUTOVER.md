# Canonical Cutover & Readiness Checklist (`mug` → `bowring` + `harrhy`)

Single source of truth tracking every app, UI/admin sign-off, domain, backup, migration, and infra step required before flipping live DNS from **`mug`** (DigitalOcean, `142.93.144.29`) to **`bowring`** (OVH, `51.222.138.167`) and destroying `mug`.

---

## 1. App Readiness & Stamp of Approval (`~/repos/personal/harrhy`)

Every surface must pass **functionality**, **UI/admin polish**, and **Jack's explicit stamp of approval** before cutover.

### A. Core Hub (`@harrhy/hub` on `workerd` `:4200`)
| App / Surface | Target Domain(s) | Current Code Status | Needs Before Stamp | Stamp |
|---|---|---|---|---|
| **Personal Site / Garden + 8mb** | `harrhy.xyz` (`jackharrhy.dev/com` → 301) | Landed in Hub | Review live content, vault sync/publishing flow, 8mb routes, and `/bar` + `/urandom` fate | [ ] |
| **Where the Plow** | `plow.harrhy.xyz` (`plow.jackharrhy.dev` → 301) | Merged to `main` (`#466`, `#468`) | Merge `plow-manage-login-changelog` branch, verify live feeds + cameras + `PLOW_BUCKET` R2 | [ ] |
| **Silicon Harbour × TechNL** | `siliconharbour.dev` | `HarbourOrb` landed in Hub | **Polish admin UI & migrated `HarbourOrb` UI** (not happy with admin UX yet); verify MCP parity, TechNL `?technl=true`, Nightmail newsletters, and legacy DB import | [ ] |
| **Andrew Gosse Site** | `andrewgossecomposer.com`, `andrew.harrhy.xyz` | `ANDREW_MEDIA_BUCKET` + TeaCMS plugin | Verify site rendering, media migration from `andrewsite_strapi_uploads` (30M) + `andrewsite_tea_data` (16M), and whether `api.andrewgossecomposer.com` still needs redirects | [ ] |
| **Luke Site** | `luke.harrhy.xyz` (`luke.jackharrhy.dev` → 301) | `LUKE_MEDIA_BUCKET` + TeaCMS plugin | Review content & TeaCMS editing flow; verify data migrated from `mug` `teacms` volume | [ ] |
| **TeaCMS Operator** | `teacms.harrhy.xyz` (`teacms.jackharrhy.dev` → 301) | Landed in Hub | Review multi-site admin UX and backup/export flow | [ ] |
| **Ref (JSON Canvas 1.0)** | Hub / TeaCMS plugin (`ref.harrhy.xyz`) | Landed in Hub (`#459`–`#463`) + `.tar` importer | Import existing `newport` Ref canvases into Hub R2; retire legacy `ref-celld` on `newport` | [ ] |
| **Auth / Spaces** | `auth.harrhy.xyz` | Hub `AUTH_STORE` + invisible `*.harrhy.xyz` ATProto PDS | Verify existing users/partners migrate smoothly without breaking logins; confirm zero remaining dependencies on ZITADEL (`auth.jackharrhy.dev`) | [ ] |
| **Home-Cooked RSS** *(optional for cutover)* | `harrhy.xyz` (Hub plugin/route) | Not built yet | Build in Hub if retiring `miniflux` before cutover (otherwise keep `miniflux` proxied to `newport` temporarily) | [ ] |

### B. Telemetry (`@harrhy/telemetry` on `workerd` `:4220`)
- [ ] Review `telemetry.harrhy.xyz` UI, OTLP ingestion from Hub, and retention/budget limits
- [ ] Confirm `beszel.jackharrhy.dev` can be fully retired (no alert gaps)
- [ ] **Stamp of approval:** `@harrhy/telemetry` ready for prod

---

## 2. Domains & DNS Audit (`dns/zones/` — 14 Zones)

Verify every zone file before switching A/AAAA records to `bowring` (`51.222.138.167` / `2607:5300:205:200::c7e2`):

- [x] **`harrhy.xyz`** — Primary canonical zone (`@`, `plow`, `teacms`, `telemetry`, `auth`, `andrew`, `luke`, `ui`, plus proxied `4orm`, `artbin`, `ref`, `footbag`, and 301s for `jack.*`) *(Wave 1 flipped to `bowring` + Fastmail & Nightmail DNS live)*
- [x] **`jackharrhy.dev`** — 301 redirect apex + `plow`, `teacms`, `andrew`, `luke` → `harrhy.xyz`; keep `/bar`, `/urandom`, `8ball`, `cado`, `adam-eats`, `executor`, `md`, `miniflux`, `lil-slug-crew`, `lore` proxied to `newport` until absorbed/retired; retire `beszel`, `lists`, `auth` *(Wave 1 flipped to `bowring`)*
- [x] **`jackharrhy.com`** — 301 redirect web → `harrhy.xyz` (**do NOT touch Fastmail MX / SPF / DKIM / DMARC records!**) *(Wave 1 flipped to `bowring`)*
- [ ] **`siliconharbour.dev`** — Point to `bowring` (Hub `HarbourOrb`); preserve email/Nightmail records
- [ ] **`andrewgossecomposer.com`** — Point `@` + `www` to `bowring` (Hub TeaCMS); confirm `api.` fate
- [ ] **`rotund.org`** — Retire media subdomains (`jellyfin`, `seerr`, `sonarr`, `radarr`, `prowlarr`, `qbittorrent`, `cleanuparr`, `slskd`, `music`); keep `@` proxied to `newport` until absorbed
- [ ] **Kept `newport`-proxied domains** (re-point A/AAAA from `mug` → `bowring`, Caddy proxies over Tailscale):
  - [ ] `stackcoin.world` *(future migration target)*
  - [ ] `burger.beauty` (`big.burger.beauty`)
  - [ ] `notsca.red`
  - [ ] `steve-letter-writ.ing` *(future Hub TeaCMS plugin)*
  - [ ] `stickertrade.ca` *(future Hub absorption)*
- [ ] **Other zones to verify** (check if still pointing at `mug`, `newport`, or external):
  - [ ] `cheesetown.rocks`
  - [ ] `compscibois.com`
  - [ ] `tracks.lat`

---

## 3. Data Migration & Backup Strategy (Nothing Lost Off `mug`!)

### A. Stateful Volumes Currently on `mug` (Account for Every One Before Destroying `mug`)
| Volume / Path on `mug` | Size | Migration / Archive Decision | Done |
|---|---:|---|---|
| `volumes/siliconharbour` | 65 MB | Run `harrhy/apps/hub/scripts/migrate-harbour-legacy.ts` into `HarbourOrb` + archive raw snapshot to `stash` NAS | [ ] |
| `volumes/teacms` + `volumes/teacms_backups` | 17 MB + 114 MB | Migrate active Andrew/Luke/Jack site data into Hub `SiteOrb` + archive old backups to `stash` | [ ] |
| `volumes/andrewsite_strapi_uploads` + `andrewsite_tea_data` | 30 MB + 16 MB | Upload media to `harrhy-media-andrew` R2 bucket + archive raw copy to `stash` | [ ] |
| `volumes/garden-content` | 1.5 MB | Verify latest Garden vault is synced to Hub | [ ] |
| `volumes/plow` | 3.0 GB | Decide: archive historical plow data to `stash` NAS / `PLOW_BUCKET` R2, or start fresh on `bowring` | [ ] |
| `volumes/radio_celld_tea` | 4.4 GB | Retired — archive to `stash` NAS (or confirm safe to drop) | [ ] |
| `~/backups` + `volumes/lists_tea_backups` + misc old volumes (`burger_radio_assets`, `sluggers_super_draft`, `stackcoin`, `stickertrade`, `dunce_data`, etc.) | ~200 MB | Take one final cold tarball of `mug:~/backups` + `mug:~/infra/hosts/mug/volumes` onto `stash` NAS before destroying `mug` | [ ] |

### B. Ongoing Backups on `bowring` (New Canonical Backup Plan)
- [ ] **DO SQLite state (`/var/lib/harrhy/hub` + `/var/lib/harrhy/telemetry`):** Set up a daily systemd timer on `bowring` (using `sqlite3 .backup` or `restic`/`rsync` over Tailscale) pushing encrypted snapshots to **`stash` (Synology NAS)** and/or **Cloudflare R2** (so we can also evaluate dropping Backblaze B2 if redundant!)
- [ ] **R2 media buckets (`harrhy-media`, `harrhy-media-andrew`, `harrhy-media-luke`, `harrhy-plow`):** Verify periodic mirror or versioning strategy for critical site media (Silicon Harbour, Andrew, Luke)
- [ ] **Secrets backup:** Confirm `/etc/harrhy/{hub,telemetry}.env` are safely stored in 1Password / SOPS

---

## 4. Infrastructure & CI Setup (`bowring` + `newport`)

### A. `bowring` (OVH VPS — Pure Caddy + `workerd`, Zero Docker)
- [x] Run `hosts/bowring/bootstrap.sh` (2G swap, Caddy `v2.11.9`, standalone `workerd`, Tailscale, UFW — zero Docker, zero Node/git)
- [x] Join `bowring` to Tailscale (`100.116.49.66`, `tag:bowring`, Tailscale SSH enabled, verified `bowring` → `newport:80`)
- [x] Create Tailscale OAuth client (`tag:ci`) and add `TS_OAUTH_CLIENT_ID` + `TS_OAUTH_SECRET` to both `infra` and `harrhy` GitHub repo secrets *(ACL + SSH rules saved)*
- [x] Verify Tailscale SSH from Mac & close public port 22 (`sudo ufw delete allow 22/tcp`)
- [x] Populate `/etc/harrhy/hub.env` and `/etc/harrhy/telemetry.env` (11/11 Hub vars + `TELEMETRY_TOKEN`; injected into tmpfs `wrangler.json` via `harrhy-run`)
- [x] Copy `hosts/bowring/WORKFLOW_HARRHY_EXAMPLE.yml` into `harrhy/.github/workflows/deploy-bowring.yml` (merged in `harrhy#475`)
- [x] Test real `@harrhy/hub` + `@harrhy/telemetry` deploy on `bowring` (CI deploys in 35s; Caddyfile installed; Wave 1 HTTPS + redirects + `newport` proxy verified live)

### B. `newport` (Home Server Cleanup)
- [ ] Install & verify **`nexxeln/torrential`** (Tailscale-only)
- [ ] Deploy trimmed `hosts/newport/compose.yml` (removes 14 Jellyfin/`*arr`/music containers, ZITADEL `jack-auth-*`, 7 `oauth2-proxy` sidecars, `beszel-agent`)
- [ ] Retire `ref-celld` on `newport` once Ref canvases are imported into Hub
- [ ] Future waves: progressively absorb `artbin`, `marky`, `sluggers`, `steve`, `stickertrade`, `rotund`, `miniflux`, and `stackcoin` — deleting each domain from `hosts/bowring/Caddyfile` as it moves

---

## 5. Final Cutover & Decommission `mug`
- [x] Lower DNS TTLs on `mug`-pointed zones (`default_ttl: 3600` → `300`, synced live via `octoDNS`)
- [ ] Verify every domain in Section 2 responds cleanly on `bowring` using `curl --resolve <domain>:443:51.222.138.167`
- [ ] Apply `octoDNS` DNS switch (`142.93.144.29` → `51.222.138.167`)
- [ ] Verify live TLS certs, 301 redirects (`jackharrhy.dev/com` → `harrhy.xyz`), Silicon Harbour, Plow, Andrew, Luke, Telemetry, and `newport`-proxied apps
- [ ] Let `mug` sit idle for 48–72h (confirm zero stray traffic in Traefik logs)
- [ ] Archive final `mug` volumes tarball to `stash` NAS
- [ ] **Destroy `mug` droplet on DigitalOcean** (saves ~\$17/mo!)
- [ ] Merge PR #130 into `main`
