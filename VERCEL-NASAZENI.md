# Nasazení na Vercel (přihlášení + dashboard)

Projekt je připravený: `vercel.json` přepíše všechny cesty na serverless funkci `api/index.js` (Express přes `serverless-http`). Session běží v **cookie** (`cookie-session`), aby to na Vercelu fungovalo.

## Co nemůže udělat nikdo za tebe

Bez **tvého** přihlášení do Vercel (prohlížeč nebo token) nasazení neproběhne. Já k tvému účtu přístup nemám.

## Postup (5 minut)

### 1) Node.js a závislosti

```powershell
cd "C:\Users\sejnoha\OneDrive - ARICOMA\Soukromé\AI\Cursor"
npm install
```

### 2) Vercel CLI

```powershell
npx vercel login
npx vercel link
```

(První nasazení zvol „Create new project“.)

### 3) Proměnné prostředí na Vercelu

V [Vercel Dashboard](https://vercel.com) → tvůj projekt → **Settings** → **Environment Variables** přidej (Production + Preview):

| Název | Příklad |
|--------|---------|
| `AUTH_USER` | tvůj login |
| `AUTH_PASS` | silné heslo |
| `SESSION_SECRET` | dlouhý náhodný řetězec (min. 32 znaků) |
| `NODE_ENV` | `production` |

Ulož a znovu nasaď (Deploy), aby se proměnné načetly.

### 4) Nasazení

```powershell
npx vercel --prod
```

Po dokončení dostaneš URL typu `https://tvuj-projekt.vercel.app`.

### 5) Ověření

Otevři URL → přesměruje na přihlášení → po loginu se zobrazí dashboard (Chart.js stáhne z CDN).

## Poznámky

- Soubor `manager-dashboard-interactive.v3.html` musí být v **kořeni** stejné složky jako `app.js` (už tam je).
- **Odhlásit** je vpravo nahoře (vkládá server).
- Pokud by rewrite nefungoval, v `vercel.json` zkus změnit `destination` na `/api` (záleží na verzi Vercelu).

## CI s tokenem (volitelné)

```powershell
$env:VERCEL_TOKEN="tvuj_token_z_vercel_settings_tokens"
npx vercel --prod --token $env:VERCEL_TOKEN --yes
```

Token nikomu neposílej a neukládej do Gitu.
