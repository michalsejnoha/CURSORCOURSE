# Nasazení na Vercel (přihlášení + dashboard)

Projekt je připravený: `vercel.json` přepíše všechny cesty na serverless funkci `api/index.js` (Express přes `serverless-http`). Session běží v **cookie** (`cookie-session`), aby to na Vercelu fungovalo.

## Co nemůže udělat nikdo za tebe

Bez **tvého** přihlášení do Vercel (prohlížeč nebo token) nasazení neproběhne. Já k tvému účtu přístup nemám.

---

## GitHub Actions – automatický deploy po každém `git push` na `main`

V repozitáři je workflow **`.github/workflows/deploy-vercel.yml`**. Po nastavení secrets na GitHubu se při každém pushi do větve **`main`** spustí deploy na Vercel.

### Jednorázově na Vercelu

1. Vytvoř projekt (např. **Import** repa `CURSORCOURSE` z GitHubu) – ať už existuje **Project** a aspoň jeden úspěšný deploy.
2. V projektu nastav **Environment Variables** (`AUTH_USER`, `AUTH_PASS`, `SESSION_SECRET`, `NODE_ENV`) – viz tabulka níže v dokumentu.
3. Vytvoř **token**: [Vercel → Account Settings → Tokens](https://vercel.com/account/tokens) → **Create** (např. název `github-actions-cursorcourse`). Token **ukopíruj** – znovu ho neuvidíš.

### Jednorázově na GitHubu (Secrets)

V repozitáři **GitHub** → **Settings** → **Secrets and variables** → **Actions** → **New repository secret**:

| Secret (název přesně takto) | Kde hodnotu vzít |
|-----------------------------|------------------|
| `VERCEL_TOKEN` | Token z Vercelu (krok výše) |
| `VERCEL_ORG_ID` | Viz níže |
| `VERCEL_PROJECT_ID` | Viz níže |

**Kde vzít `VERCEL_ORG_ID` a `VERCEL_PROJECT_ID`:**

- **A) Po `vercel link` na PC** (složka projektu):
  ```powershell
  npx vercel link
  ```
  Pak otevři soubor **`.vercel/project.json`** – uvnitř jsou `orgId` a `projectId` (tyto hodnoty vlož jako secrets). Soubor `.vercel/` **nepushuj do Gitu** (můžeš ho mít v `.gitignore`).
- **B) Z dashboardu Vercelu** → tvůj **Project** → **Settings** → **General** → **Project ID**. **Team / Personal** ID někdy najdeš v URL týmu nebo v **Team Settings**.

### Dokončení

1. Commitni a pushni workflow do `main` (soubor už může být v repu).
2. Na GitHubu otevři záložku **Actions** – měl by se spustit workflow **Deploy to Vercel**.
3. Případné chyby uvidíš v logu jobu (červený křížek u runu).

> **Poznámka:** Pokud už máš na Vercelu zapojený stejný GitHub rep přes „Git Integration“, můžeš mít **dva** deploye při jednom pushi (Vercel native + Actions). V takovém případě jednu z variant vypni – nebo nech jen Actions a na Vercelu u projektu odpoj Git a používej jen token + tento workflow.

---

## Doporučený postup: Import z GitHubu (máš už push na GitHub)

1. Jdi na [vercel.com](https://vercel.com) → **Sign up** / **Log in** → ideálně **Continue with GitHub** (aby Vercel viděl repozitáře).
2. **Add New…** → **Project** → **Import** repozitář **`michalsejnoha/CURSORCOURSE`**.
3. Nastavení deploye nech výchozí (root projektu, bez vlastního Build Commandu – stačí to, co je v repu).
4. Klikni **Deploy** (první build může proběhnout i bez env proměnných – login pak nebude fungovat správně, to opravíš v kroku 5).
5. Po deployi: **Project** → **Settings** → **Environment Variables** → přidej tabulku níže pro **Production** (a volitelně **Preview**).
6. **Deployments** → u posledního deploymentu **⋯** → **Redeploy** (aby se načetly nové proměnné).

### Povinné proměnné prostředí

| Název | Co tam dát |
|--------|------------|
| `AUTH_USER` | uživatelské jméno pro přihlášení na web |
| `AUTH_PASS` | silné heslo |
| `SESSION_SECRET` | dlouhý náhodný řetězec (min. 32 znaků) – podpis cookie |
| `NODE_ENV` | `production` |

7. Otevři URL projektu (např. `https://cursorcourse-xxx.vercel.app`) → měla by se zobrazit **přihlašovací stránka** → po úspěchu **dashboard** + tlačítko **Odhlásit**.

---

## Alternativa: Vercel CLI (bez importu v prohlížeči)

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

Stejná tabulka jako výše – v [Vercel Dashboard](https://vercel.com) → tvůj projekt → **Settings** → **Environment Variables**.

Ulož a znovu nasaď (Deploy), aby se proměnné načetly.

### 4) Nasazení

```powershell
npx vercel --prod
```

Po dokončení dostaneš URL typu `https://tvuj-projekt.vercel.app`.

**Veřejná adresa projektu (produkce):** po nasazení ji najdeš v **Vercel → Project → Deployments** u zeleného **Production** (nebo **Settings → Domains**). Typicky `https://<název-projektu>.vercel.app`.

### 5) Ověření

Otevři URL → přesměruje na přihlášení → po loginu se zobrazí dashboard (Chart.js stáhne z CDN).

## Řešení: 502 Bad Gateway / „Application error“

- Na Vercelu musí být v `api/index.js` **exportovaná přímo Express aplikace** (`module.exports = app`), ne obal přes `serverless-http` (ten je pro AWS Lambda a na Vercelu často končí **502**).
- HTML soubory pro `fs.readFile` / `sendFile` musí být uvnitř balíčku funkce – v `vercel.json` je u `api/index.js` nastavené **`includeFiles`** pro dashboard a `login.html`.

Po opravě v kódu udělej nový **deploy** (push na `main` nebo **Redeploy** v dashboardu).

## Poznámky

- Soubor `manager-dashboard-interactive.v3.html` musí být v **kořeni** stejné složky jako `app.js` (už tam je).
- **Odhlásit** je vpravo nahoře (vkládá server).
- Pokud by rewrite nefungoval, v `vercel.json` zkus změnit `destination` na `/api` (záleží na verzi Vercelu).

## CI / lokální deploy jen s tokenem (volitelné)

```powershell
$env:VERCEL_TOKEN="tvuj_token_z_vercel_settings_tokens"
$env:VERCEL_ORG_ID="..."
$env:VERCEL_PROJECT_ID="..."
npx vercel deploy --prod --yes --token $env:VERCEL_TOKEN
```

Token nikomu neposílej a neukládej do Gitu.
