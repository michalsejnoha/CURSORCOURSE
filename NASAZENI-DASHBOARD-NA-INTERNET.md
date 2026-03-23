# Dashboard na internetu s přihlášením

Soubory:
- `app.js` – Express aplikace (přihlášení + dashboard), session v cookie (`cookie-session`, vhodné i pro Vercel)
- `server.js` – pouze lokální `app.listen` (`node server.js`)
- `api/index.js` – vstup pro **Vercel** (serverless)
- `vercel.json` – přepis cest na `/api/index`
- `login.html` – přihlašovací stránka
- `manager-dashboard-interactive.v3.html` – dashboard (načítá Chart.js z CDN → potřeba internet u prohlížeče)

**Vercel:** podrobný postup je v souboru **`VERCEL-NASAZENI.md`** (nasazení musíš dokončit ty – CLI potřebuje tvé přihlášení).

## Lokální spuštění

1. Nainstaluj Node.js 18+.
2. V této složce:

```powershell
npm install
```

3. Nastav proměnné (PowerShell):

```powershell
$env:AUTH_USER="muj_login"
$env:AUTH_PASS="moje_heslo"
$env:SESSION_SECRET="nejaky-dlouhy-nahodny-retezec-min-32-znaku"
npm start
```

4. Otevři `http://localhost:3000` – přesměruje na přihlášení, po loginu uvidíš dashboard.

## Nasazení na internet (doporučené postupy)

### A) Railway / Render / Fly.io (jednoduché)

1. Nahraj složku do Git repozitáře (bez `.env` – hesla jen v nastavení služby).
2. Vytvoř novou **Web Service** z Node aplikace, **Start command**: `npm start`.
3. V **Environment variables** nastav:
   - `AUTH_USER`, `AUTH_PASS`, `SESSION_SECRET`
   - `NODE_ENV` = `production`
4. Platforma nastaví `PORT` automaticky – server ho už používá.

**Důležité:** V produkci musí běžet přes **HTTPS** (hosting to obvykle zajistí). Cookie `secure` je zapnutá při `NODE_ENV=production`.

### B) Vlastní VPS (Ubuntu + Nginx)

1. Node + `pm2` nebo systemd pro `npm start`.
2. Nginx jako reverse proxy na `127.0.0.1:3000` s TLS (Let’s Encrypt).
3. Stejné proměnné prostředí jako výše.

### C) Rychlý test bez vlastní domény (tunel)

- [ngrok](https://ngrok.com): `ngrok http 3000` po spuštění `npm start` – dostaneš veřejnou URL (pozor na bezpečnost, použij silné heslo).

## Odhlášení

Do dashboard HTML lze přidat odkaz (volitelné):

```html
<form action="/logout" method="post" style="position:fixed;top:12px;right:12px;z-index:100;">
  <button type="submit">Odhlásit</button>
</form>
```

Nebo použij rozšíření pro odeslání POST z prohlížeče. Pokud chceš, můžeme přidat tlačítko přímo do generovaného `v3` dashboardu.

## Bezpečnost

- Změň výchozí `AUTH_USER` / `AUTH_PASS` / `SESSION_SECRET`.
- Nepoužívej stejné heslo jako jinde.
- Data v HTML jsou veřejná pro kohokoli s účtem – pro citlivější data řeš autorizaci na úrovni firmy (Azure AD, Google Workspace, atd.).
