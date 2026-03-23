# Jak na to – krok za krokem (když „nejde to“)

Nejdřív si vyber, **co přesně chceš**:

| Chci… | Jdi na sekci |
|--------|----------------|
| Jen vidět dashboard v počítači | **1** |
| Nahrát projekt na GitHub | **2** |
| Dashboard na internetu (Vercel) | **3** |

---

## 0) Nástroje (pokud terminál píše „nenalezeno“)

### Node.js (kvůli `npm` a serveru)
1. Otevři: https://nodejs.org  
2. Stáhni **LTS** verzi a nainstaluj.  
3. **Zavři a znovu otevři** PowerShell / Cursor terminál.  
4. Ověř:
   ```text
   node -v
   npm -v
   ```
   Měly by se vypsat čísla verzí.

### Git (kvůli GitHubu)
1. Otevři: https://git-scm.com/download/win  
2. Nainstaluj (výchozí volby stačí).  
3. Znovu otevři terminál.  
4. Ověř:
   ```text
   git --version
   ```

---

## 1) Dashboard jen u sebe (nejjednodušší)

1. Otevři složku projektu v Průzkumníku souborů.  
2. Najdi soubor **`manager-dashboard-interactive.v3.html`**.  
3. **Pravé tlačítko** → **Otevřít v aplikaci** → **Microsoft Edge** nebo **Chrome**.  

Žádný Git, žádný Vercel. Grafy potřebují internet (Chart.js z internetu).

---

## 2) Nahrát kód na GitHub (CURSORCOURSE)

Tvůj repozitář: https://github.com/michalsejnoha/CURSORCOURSE  

### Postup v terminálu (PowerShell)

1. Přejdi do složky projektu (uprav cestu, pokud máš jinou):
   ```powershell
   cd "C:\Users\sejnoha\OneDrive - ARICOMA\Soukromé\AI\Cursor"
   ```

2. Postupně spusť:
   ```powershell
   git init
   git branch -M main
   git remote add origin https://github.com/michalsejnoha/CURSORCOURSE.git
   git add .
   git commit -m "Prvni commit"
   git push -u origin main
   ```

3. Při **`git push`** se objeví přihlášení:
   - buď otevře okno prohlížeče (Git Credential Manager),
   - nebo GitHub požádá o **Personal Access Token** místo hesla (heslo k účtu už často nejde).

**Token na GitHubu:**  
GitHub → **Settings** → **Developer settings** → **Personal access tokens** → vytvoř token s právem na **repo**, při `git push` jako heslo vložíš token.

### Jednodušší varianta bez příkazové řádky

Nainstaluj **GitHub Desktop**: https://desktop.github.com  
- **File → Add local repository** → vyber složku `Cursor`  
- **Publish repository** → vyber `michalsejnoha/CURSORCOURSE`  

To samé udělá `push` za tebe přes klikání.

---

## 3) Dashboard na internetu (Vercel)

Až máš kód na GitHubu (sekce 2), je to nejpohodlnější:

1. Jdi na https://vercel.com a přihlas se (ideálně **Continue with GitHub**).  
2. **Add New… → Project** → importuj **`michalsejnoha/CURSORCOURSE`**.  
3. **Environment Variables** nastav (Settings projektu po deployi nebo při importu):
   - `AUTH_USER` – tvůj login  
   - `AUTH_PASS` – silné heslo  
   - `SESSION_SECRET` – dlouhý náhodný text (např. 40 znaků)  
   - `NODE_ENV` = `production`  
4. Deploy. Otevři přidělenou URL → měla by se objevit přihlašovací stránka.

Detailní poznámky: soubor **`VERCEL-NASAZENI.md`**.

---

## Když to pořád nejde

Napiš mi (nebo někomu z IT) **přesně**:

1. **Co děláš** (např. „dávám git push“).  
2. **Celou chybovou hlášku** z terminálu (zkopíruj text).  
3. Jestli máš **nainstalovaný Git a Node** (sekce 0).

Bez konkrétní chyby jen „nejde“ nedá se trefit do jednoho problému – hláška z terminálu je nejdůležitější.
