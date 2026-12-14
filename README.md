# stualert

Status: Läuft lokal; Remote-Zugriff wird über vServer abgesichert.

## Überblick

- Der Service läuft auf einem Raspberry Pi im (Gäste-)WLAN am Sportplatz.
- Externer Zugriff erfolgt **nur über den vServer** (Traefik + HTTPS + Basic Auth).
- Der Pi wird **nicht** ins Internet freigegeben. Stattdessen wird ein **WireGuard-Tunnel** vServer ↔ Pi aufgebaut.
- Zusätzlich schützt die App auf dem Pi UI + API per **Basic Auth** (mit Bypass für WireGuard-CIDR, damit extern nur 1× Passwortabfrage erscheint).

## Doku (alle Schritte außerhalb des Codes)

- Architektur/Entscheidungen: docs/remote-access-architecture.md
- vServer (DNS, TLS, WireGuard, Traefik+Labels, Portainer): docs/vserver-setup.md
- Pi (WireGuard-Client, App-Container, Firewall/Ports): docs/pi-setup.md
- Lokales HTTPS – Optionen & Aufwand: docs/local-https-options.md
- Passwörter/Secrets (Traefik BasicAuth + App BasicAuth): docs/secrets-and-passwords.md

## Konfiguration

- Beispiel: .env.example
- Basic Auth (App): `BASIC_AUTH_USER`, `BASIC_AUTH_PASSWORD`, optional `AUTH_BYPASS_CIDRS`

## Dev

- `npm run dev` (braucht eine lokale `.env` Datei für den Server-Teil)
- `npm run type-check`
- `npm run build`

## Release und Deploy

Deployt wird nur über ein GitHub-Release. Ein Push oder Merge auf `main` deployt nichts.

1. Release anlegen, Tag ohne `v`, z. B. `1.4.0`. Die Version kommt nur aus dem Tag (`APP_VERSION`
   im Image, OCI-Label).
2. Der Workflow `Deploy` (`.github/workflows/deploy.yml`) baut je nativ:
   - arm64 für den Raspberry Pi: `registry.der-taenzer.net/tnz/stualert:<version>` und `:latest`
   - amd64: `:<version>-amd64` und `:amd64`

   Vor dem Push prüft er, ob Node die gebauten Module laden kann (der Server selbst startet erst
   mit Husqvarna-Zugangsdaten). Ein Pre-Release bekommt nur seinen Versions-Tag. Das Mock-Image
   `husqvarna-ws-mock` nur per „Run workflow“ mit `build_ws_mock`.
3. Watchtower auf dem Pi zieht `:latest` und startet den Container neu (Label
   `com.centurylinklabs.watchtower.enable` im Image).

Renovate-Updates werden automatisch gemergt. Der Workflow `Bot-Release` legt danach jede Nacht ein
Patch-Release an und deployt es, wenn seit dem letzten Release nur Renovate-Commits dazugekommen
sind. Sonst öffnet er ein Issue.

Secrets: `REGISTRY_USER`, `REGISTRY_PASSWORD`.

**Rollback:** Jede Version bleibt in der Registry. Den Container auf dem Pi auf
`registry.der-taenzer.net/tnz/stualert:<alte Version>` setzen, oder die alte Version per `Deploy` →
„Run workflow“ neu bauen.
