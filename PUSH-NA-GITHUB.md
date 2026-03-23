# Push na GitHub (CURSORCOURSE)

**Repozitář:** https://github.com/michalsejnoha/CURSORCOURSE  

---

## Krok 1 – Nainstaluj Git (povinné)

1. Stáhni: https://git-scm.com/download/win  
2. Nainstaluj (klikání Next je v pořádku).  
3. **Úplně zavři Cursor** a znovu ho otevři (nebo aspoň nový terminál).  
4. Ověř v terminálu:
   ```powershell
   git --version
   ```
   Musí vypsat něco jako `git version 2.x.x`.

> Bez tohoto kroku příkaz `git` „nejde“ – Windows ho prostě nezná.

---

## Krok 2 – Otevři terminál ve složce projektu

Ve složce kde máš `README.md` a `manager-dashboard-interactive.v3.html`:

```powershell
cd "C:\Users\sejnoha\OneDrive - ARICOMA\Soukromé\AI\Cursor"
```

(Pokud máš projekt jinde, změň cestu.)

---

## Krok 3 – První push (prázdný repozitář na GitHubu)

Zkopíruj příkazy **po jednom** (Enter po každém):

```powershell
git init
git branch -M main
git remote add origin https://github.com/michalsejnoha/CURSORCOURSE.git
git add .
git status
git commit -m "Prvni commit: dashboard a skripty"
git push -u origin main
```

### Když napíše: `remote origin already exists`

```powershell
git remote remove origin
git remote add origin https://github.com/michalsejnoha/CURSORCOURSE.git
git push -u origin main
```

### Když napíše: `nothing to commit`

Už máš commitnuté – zkus jen:
```powershell
git push -u origin main
```

---

## Krok 4 – Přihlášení při `git push`

GitHub **nepřijímá klasické heslo** k účtu u HTTPS push.

- Obvykle vyskočí **okno prohlížeče** (Git Credential Manager) → přihlas se GitHubem.  
- Nebo tě to vyzve k **Personal Access Token**:
  1. GitHub → **Settings** → **Developer settings** → **Personal access tokens**  
  2. **Generate new token** → zaškrtni **repo**  
  3. Token zkopíruj; při `git push` jako **heslo** vložíš **token** (ne heslo k účtu).

---

## Jednodušší varianta: GitHub Desktop (bez `git` v příkazové řádce)

1. https://desktop.github.com → nainstaluj.  
2. Přihlas se účtem **michalsejnoha**.  
3. **File → Add local repository** → vyber složku `Cursor`.  
4. Pokud řekne „není to repo“ → **create a repository** v té složce.  
5. Napiš commit message → **Commit to main**.  
6. **Publish repository** → owner **michalsejnoha**, name **CURSORCOURSE**, zaškrtni že je to na GitHubu.  

Hotovo – to je totéž co `git push`.

---

## Bezpečnost

Soubor **`.env`** (hesla) je v **`.gitignore`** – do Gitu by se neměl dostat.  
Na GitHub nepatří skutečná hesla z produkce.
