# CURSORCOURSE

**Nevíš kde začít nebo „nejde to“?** Otevři soubor **[JAK-NA-TO-KROK-ZA-KROKEM.md](./JAK-NA-TO-KROK-ZA-KROKEM.md)** (dashboard bez instalací, GitHub, Vercel).

---

Materiály z práce v Cursoru: čištění CSV feedbacku, interaktivní manažerský dashboard a jednoduchý server s přihlášením (lokálně / Vercel).

## Co je ve složce

| Soubor / složka | Popis |
|-----------------|--------|
| `messy-feedback.csv` | Původní „špinavá“ data |
| `messy-feedback.cleaned.csv` | Vyčištěná data |
| `manager-dashboard-interactive.v3.html` | Interaktivní dashboard (filtry, grafy – Chart.js z CDN) |
| `build_manager_dashboard_interactive.ps1` | Generátor `v3` HTML z vyčištěného CSV |
| `app.js`, `server.js`, `api/index.js` | Express + přihlášení (cookie session), vstup pro Vercel |
| `login.html` | Přihlašovací stránka |
| `vercel.json` | Konfigurace pro [Vercel](https://vercel.com) |
| `.github/workflows/deploy-vercel.yml` | GitHub Actions – deploy na Vercel po pushi na `main` (po nastavení secrets) |
| `VERCEL-NASAZENI.md` | Návod nasazení na Vercel + secrets pro Actions |
| `clean_messy_feedback.ps1` | Čištění CSV → `messy-feedback.cleaned.csv` |

## Lokální dashboard bez serveru

Otevři v prohlížeči `manager-dashboard-interactive.v3.html` (dvojklik nebo přetáhni do Chrome/Edge).

## Lokálně s přihlášením

```bash
npm install
set AUTH_USER=tvuj_login
set AUTH_PASS=heslo
set SESSION_SECRET=dlouhy-nahodny-retezec
npm start
```

Pak `http://localhost:3000`.

## Propojení s GitHubem

Repozitář: **https://github.com/michalsejnoha/CURSORCOURSE.git** (zatím může být prázdný).

**Podrobný návod (push krok za krokem, token, chyby):** [PUSH-NA-GITHUB.md](./PUSH-NA-GITHUB.md)

Na počítači potřebuješ [Git](https://git-scm.com/download/win). V kořeni projektu:

```bash
git init
git branch -M main
git remote add origin https://github.com/michalsejnoha/CURSORCOURSE.git
git add .
git commit -m "Initial commit: dashboard, CSV cleanup, Vercel-ready server"
git push -u origin main
```

**Neposílej do Gitu hesla** – soubor `.env` je v `.gitignore`. Na Vercelu nastav `AUTH_USER`, `AUTH_PASS`, `SESSION_SECRET` jen v nastavení projektu.

**Automatický deploy:** po přidání secrets `VERCEL_TOKEN`, `VERCEL_ORG_ID`, `VERCEL_PROJECT_ID` na GitHubu (viz **`VERCEL-NASAZENI.md`**) stačí push na `main` a workflow nasadí produkci na Vercel.

## Licence / data

CSV obsahuje fiktivní / ukázková data k cvičení.
