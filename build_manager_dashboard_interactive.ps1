param(
  [string]$InputPath = "",
  [string]$OutputHtml = ""
)

if ([string]::IsNullOrWhiteSpace($InputPath)) {
  $InputPath = Join-Path $PSScriptRoot 'messy-feedback.cleaned.csv'
}
if ([string]::IsNullOrWhiteSpace($OutputHtml)) {
  $OutputHtml = Join-Path $PSScriptRoot 'manager-dashboard-interactive.html'
}

function To-IntOrNull([string]$s) {
  if ([string]::IsNullOrWhiteSpace($s)) { return $null }
  $t = $s.Trim()
  if ($t -notmatch '^\d+$') { return $null }
  try { return [int]$t } catch { return $null }
}

if (-not (Test-Path -LiteralPath $InputPath)) {
  throw "Input CSV not found: $InputPath"
}

$rows = Import-Csv -LiteralPath $InputPath -Encoding UTF8

# Slim rows for client-side filtering.
$rowsSlim = foreach ($r in $rows) {
  $date = [string]$r.datum
  $cat = [string]$r.kategorie
  $lang = [string]$r.jazyk
  $rating = To-IntOrNull ([string]$r.hodnoceni)
  $comment = [string]$r.komentar

  [pscustomobject]@{
    datum = $date
    kategorie = $cat
    jazyk = $lang
    rating = $rating
    komentar = $comment
  }
}

$rowsJson = $rowsSlim | ConvertTo-Json -Depth 4 -Compress

$html = @'
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Manager dashboard (interactive)</title>
  <script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.1/dist/chart.umd.min.js"></script>
  <style>
    :root { --bg: #ffffff; --card:#ffffff; --text:#0f172a; --muted:#475569; --border:#e2e8f0; }
    body { margin: 0; font-family: system-ui, -apple-system, Segoe UI, Roboto, Arial, sans-serif; background: var(--bg); color: var(--text); }
    .wrap { max-width: 1200px; margin: 0 auto; padding: 18px; }
    h1 { margin: 0 0 10px 0; font-size: 20px; font-weight: 800; }
    .sub { color: var(--muted); font-size: 12px; margin-bottom: 14px; }
    .kpis { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 12px; margin-bottom: 12px; }
    .card { background: var(--card); border: 1px solid var(--border); border-radius: 12px; padding: 12px; }
    .kpi-title { color: var(--muted); font-size: 12px; margin-bottom: 6px; }
    .kpi-value { font-size: 18px; font-weight: 900; }
    .controls { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; margin-bottom: 12px; }
    .control { display: flex; flex-direction: column; gap: 6px; }
    label { color: var(--muted); font-size: 12px; }
    select, input { background: #ffffff; color: var(--text); border: 1px solid var(--border); border-radius: 10px; padding: 8px 10px; outline: none; }
    input[type="date"] { padding: 8px 10px; }
    select[multiple] { min-height: 90px; }
    .btnRow { display: flex; gap: 10px; align-items: center; }
    button { background: #e2e8f0; border: 1px solid var(--border); color: var(--text); padding: 9px 12px; border-radius: 10px; cursor: pointer; }
    button:hover { filter: brightness(1.08); }
    .ms { position: relative; width: 100%; }
    .ms-btn { width: 100%; text-align: left; }
    .ms-panel { position: absolute; top: calc(100% + 6px); left: 0; right: 0; background: #ffffff; border: 1px solid var(--border); border-radius: 10px; padding: 0; max-height: 260px; display: none; flex-direction: column; z-index: 50; box-shadow: 0 8px 24px rgba(15,23,42,0.08); }
    .ms-panel.open { display: flex; }
    .ms-panel-bar { flex: 0 0 auto; display: flex; justify-content: flex-end; align-items: center; padding: 6px 8px; border-bottom: 1px solid var(--border); background: #f8fafc; border-radius: 10px 10px 0 0; }
    .ms-clear-local { font-size: 12px; padding: 4px 10px; border-radius: 8px; background: #ffffff; border: 1px solid var(--border); color: var(--muted); cursor: pointer; }
    .ms-clear-local:hover { background: #f1f5f9; color: var(--text); }
    .ms-options { flex: 1; overflow: auto; padding: 8px; min-height: 0; }
    .ms-item { display: flex; align-items: center; gap: 8px; padding: 4px 6px; border-radius: 8px; }
    .ms-item:hover { background: rgba(15,23,42,0.04); }
    .grid { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px; }
    canvas { background: transparent; }
    .full { grid-column: 1 / -1; }
    .note { color: var(--muted); font-size: 12px; margin-top: 8px; }
    table { width: 100%; border-collapse: collapse; }
    th, td { text-align: left; padding: 8px; border-bottom: 1px solid var(--border); }
    th { color: var(--muted); font-weight: 700; font-size: 12px; }
    td { font-size: 13px; }
    .pill { display: inline-block; padding: 2px 8px; border: 1px solid var(--border); border-radius: 999px; color: var(--muted); font-size: 12px; }
  </style>
</head>
<body>
  <div class="wrap">
    <h1>Manager dashboard (interactive)</h1>
    <div class="sub">Filters recompute KPIs and charts from `messy-feedback.cleaned.csv`.</div>

    <div class="kpis">
      <div class="card"><div class="kpi-title">Total rows</div><div class="kpi-value" id="kpiTotal">-</div></div>
      <div class="card"><div class="kpi-title">Missing date</div><div class="kpi-value" id="kpiMissingDate">-</div></div>
      <div class="card"><div class="kpi-title">Missing rating</div><div class="kpi-value" id="kpiMissingRating">-</div></div>
      <div class="card"><div class="kpi-title">Avg rating (1..10)</div><div class="kpi-value" id="kpiAvgRating">-</div></div>
    </div>

    <div class="controls">
      <div class="card control">
        <label>Categories (multi-select)</label>
        <div class="ms" id="msCategories">
          <button type="button" class="ms-btn" id="msCategoriesBtn">All</button>
          <div class="ms-panel" id="msCategoriesPanel">
            <div class="ms-panel-bar">
              <button type="button" class="ms-clear-local" id="msCategoriesClear" title="Clear category selection">Clear</button>
            </div>
            <div class="ms-options" id="msCategoriesOptions"></div>
          </div>
        </div>
      </div>
      <div class="card control">
        <label>Languages (multi-select)</label>
        <div class="ms" id="msLanguages">
          <button type="button" class="ms-btn" id="msLanguagesBtn">All</button>
          <div class="ms-panel" id="msLanguagesPanel">
            <div class="ms-panel-bar">
              <button type="button" class="ms-clear-local" id="msLanguagesClear" title="Clear language selection">Clear</button>
            </div>
            <div class="ms-options" id="msLanguagesOptions"></div>
          </div>
        </div>
      </div>
      <div class="card control">
        <label>Date range</label>
        <div style="display:flex; gap:10px;">
          <div style="flex:1;">
            <input id="filterStartDate" type="date" />
          </div>
          <div style="flex:1;">
            <input id="filterEndDate" type="date" />
          </div>
        </div>
      </div>
      <div class="card control">
        <label>Rating range (1..10)</label>
        <div style="display:flex; gap:10px;">
          <div style="flex:1;">
            <input id="filterRatingMin" type="number" min="1" max="10" placeholder="min" />
          </div>
          <div style="flex:1;">
            <input id="filterRatingMax" type="number" min="1" max="10" placeholder="max" />
          </div>
        </div>
      </div>
      <div class="card control full">
        <label for="filterQuery">Search in comment (optional)</label>
        <div style="display:flex; gap:10px; align-items:center;">
          <input id="filterQuery" type="text" placeholder="e.g. doruceni, support, price..." style="flex: 1; min-width: 240px;" />
          <div class="btnRow">
            <button id="clearBtn" type="button">Clear filters</button>
          </div>
        </div>
      </div>
    </div>

    <div class="grid">
      <div class="card"><div class="pill">Language share</div><div style="height:260px; margin-top:10px;"><canvas id="chartLang"></canvas></div></div>
      <div class="card"><div class="pill">Ratings histogram</div><div style="height:260px; margin-top:10px;"><canvas id="chartHist"></canvas></div></div>
      <div class="card"><div class="pill">Counts by category</div><div style="height:260px; margin-top:10px;"><canvas id="chartCatCount"></canvas></div></div>
      <div class="card"><div class="pill">Avg rating by category</div><div style="height:260px; margin-top:10px;"><canvas id="chartCatAvg"></canvas></div></div>
      <div class="card full"><div class="pill">Trend over time</div><div class="grid" style="grid-template-columns:1fr 1fr; gap:12px; margin-top:10px;">
        <div style="height:260px;"><canvas id="chartMonthlyCount"></canvas></div>
        <div style="height:260px;"><canvas id="chartMonthlyAvg"></canvas></div>
      </div></div>

      <div class="card full">
        <div class="pill">Category summary (top 10)</div>
        <div style="margin-top:10px; overflow:auto;">
          <table>
            <thead><tr><th>Category</th><th>Avg rating</th><th>Count</th></tr></thead>
            <tbody id="catTableBody"></tbody>
          </table>
        </div>
        <div class="note">Charts ignore rows with missing rating for rating-based metrics.</div>
      </div>
    </div>
  </div>

  <script>
    const ROWS = __ROWS_JSON__;
    const $ = (id) => document.getElementById(id);

    function uniq(arr) {
      return Array.from(new Set(arr));
    }

    function getMultiSelectedValues(optionsContainerId) {
      const root = $(optionsContainerId);
      const checked = Array.from(root.querySelectorAll('input[type="checkbox"]:checked')).map(cb => cb.value);
      return checked;
    }

    function updateMsButtonLabel(optionsContainerId, btnId) {
      const selected = getMultiSelectedValues(optionsContainerId);
      const btn = $(btnId);
      if (selected.length === 0) btn.textContent = 'All';
      else btn.textContent = selected.length + ' selected';
    }

    function toNumOrNull(v) {
      if (v === null || v === undefined) return null;
      if (typeof v === 'number') return Number.isFinite(v) ? v : null;
      const s = String(v).trim();
      if (!s) return null;
      const n = Number(s);
      return Number.isFinite(n) ? n : null;
    }

    function parseISODateOrNull(s) {
      if (!s) return null;
      const t = String(s).trim();
      if (!t) return null;
      // ISO yyyy-MM-dd compares lexicographically too, but parse for safety.
      const d = new Date(t + 'T00:00:00');
      return Number.isNaN(d.getTime()) ? null : d;
    }

    function filterRows() {
      const catSel = getMultiSelectedValues('msCategoriesOptions');
      const langSel = getMultiSelectedValues('msLanguagesOptions');

      const startDate = $('filterStartDate').value; // yyyy-MM-dd or ''
      const endDate = $('filterEndDate').value;
      const ratingMin = toNumOrNull($('filterRatingMin').value);
      const ratingMax = toNumOrNull($('filterRatingMax').value);
      const q = String($('filterQuery').value || '').trim().toLowerCase();

      const catsAll = catSel.length === 0;
      const langsAll = langSel.length === 0;

      return ROWS.filter(r => {
        const cat = r.kategorie || '(nezadaná)';
        const lang = r.jazyk || '(nezadaný)';
        const date = r.datum || '';
        const rating = r.rating;
        const comment = r.komentar || '';

        if (!catsAll && !catSel.includes(cat)) return false;
        if (!langsAll && !langSel.includes(lang)) return false;

        if (startDate) {
          if (!date) return false;
          if (date < startDate) return false;
        }
        if (endDate) {
          if (!date) return false;
          if (date > endDate) return false;
        }

        if (ratingMin !== null) {
          if (rating === null || rating === undefined) return false;
          if (rating < ratingMin) return false;
        }
        if (ratingMax !== null) {
          if (rating === null || rating === undefined) return false;
          if (rating > ratingMax) return false;
        }

        if (q) {
          if (!comment.toLowerCase().includes(q)) return false;
        }

        return true;
      });
    }

    function groupBy(arr, keyFn) {
      const out = new Map();
      for (const x of arr) {
        const k = keyFn(x);
        out.set(k, (out.get(k) || 0) + 1);
      }
      return out;
    }

    function groupAvgBy(arr, keyFn) {
      const sum = new Map();
      const cnt = new Map();
      for (const x of arr) {
        const k = keyFn(x);
        if (x.rating === null || x.rating === undefined) continue;
        sum.set(k, (sum.get(k) || 0) + x.rating);
        cnt.set(k, (cnt.get(k) || 0) + 1);
      }
      const res = [];
      for (const [k, n] of cnt.entries()) {
        res.push({ kategorie: k, avgRating: sum.get(k) / n, count: n });
      }
      return res;
    }

    function initSelects() {
      const cats = uniq(ROWS.map(r => r.kategorie || '(nezadaná)')).sort();
      const langs = uniq(ROWS.map(r => r.jazyk || '(nezadaný)')).sort();

      const catPanel = $('msCategoriesPanel');
      const langPanel = $('msLanguagesPanel');
      const catOpts = $('msCategoriesOptions');
      const langOpts = $('msLanguagesOptions');
      const catBtn = $('msCategoriesBtn');
      const langBtn = $('msLanguagesBtn');

      catOpts.innerHTML = '';
      langOpts.innerHTML = '';

      for (const c of cats) {
        const label = document.createElement('label');
        label.className = 'ms-item';

        const cb = document.createElement('input');
        cb.type = 'checkbox';
        cb.value = c;
        cb.addEventListener('change', () => {
          updateMsButtonLabel('msCategoriesOptions', 'msCategoriesBtn');
          recompute();
        });

        label.appendChild(cb);
        label.appendChild(document.createTextNode(c));
        catOpts.appendChild(label);
      }

      for (const l of langs) {
        const label = document.createElement('label');
        label.className = 'ms-item';

        const cb = document.createElement('input');
        cb.type = 'checkbox';
        cb.value = l;
        cb.addEventListener('change', () => {
          updateMsButtonLabel('msLanguagesOptions', 'msLanguagesBtn');
          recompute();
        });

        label.appendChild(cb);
        label.appendChild(document.createTextNode(l));
        langOpts.appendChild(label);
      }

      // Default: none checked => means "all".
      updateMsButtonLabel('msCategoriesOptions', 'msCategoriesBtn');
      updateMsButtonLabel('msLanguagesOptions', 'msLanguagesBtn');

      // Toggle dropdown panels.
      catBtn.addEventListener('click', (e) => {
        e.stopPropagation();
        catPanel.classList.toggle('open');
      });
      langBtn.addEventListener('click', (e) => {
        e.stopPropagation();
        langPanel.classList.toggle('open');
      });

      $('msCategoriesClear').addEventListener('click', (e) => {
        e.stopPropagation();
        for (const cb of Array.from(catOpts.querySelectorAll('input[type="checkbox"]'))) cb.checked = false;
        updateMsButtonLabel('msCategoriesOptions', 'msCategoriesBtn');
        recompute();
      });
      $('msLanguagesClear').addEventListener('click', (e) => {
        e.stopPropagation();
        for (const cb of Array.from(langOpts.querySelectorAll('input[type="checkbox"]'))) cb.checked = false;
        updateMsButtonLabel('msLanguagesOptions', 'msLanguagesBtn');
        recompute();
      });

      catPanel.addEventListener('click', (e) => e.stopPropagation());
      langPanel.addEventListener('click', (e) => e.stopPropagation());

      document.addEventListener('click', () => {
        catPanel.classList.remove('open');
        langPanel.classList.remove('open');
      });
    }

    function updateKpis(filt) {
      const total = filt.length;
      const missingDate = filt.filter(r => !r.datum).length;
      const missingRating = filt.filter(r => r.rating === null || r.rating === undefined).length;

      const ratingVals = filt.map(r => r.rating).filter(v => v !== null && v !== undefined);
      const avg = ratingVals.length ? (ratingVals.reduce((a,b)=>a+b,0) / ratingVals.length) : null;

      $('kpiTotal').textContent = total;
      $('kpiMissingDate').textContent = missingDate;
      $('kpiMissingRating').textContent = missingRating;
      $('kpiAvgRating').textContent = avg === null ? '-' : avg.toFixed(2);
    }

    let chartLang = null;
    let chartHist = null;
    let chartCatCount = null;
    let chartCatAvg = null;
    let chartMonthlyCount = null;
    let chartMonthlyAvg = null;

    function ensureCharts() {
      const colors = ['#60a5fa','#34d399','#fbbf24','#f472b6','#a78bfa','#22c55e','#fb7185','#38bdf8'];

      if (!chartLang) {
        chartLang = new Chart($('chartLang'), {
          type: 'doughnut',
          data: { labels: [], datasets: [{ data: [], backgroundColor: [] }] },
          options: { responsive: true, plugins: { legend: { position: 'bottom' } } }
        });
      }

      if (!chartHist) {
        chartHist = new Chart($('chartHist'), {
          type: 'bar',
          data: { labels: [], datasets: [{ label: 'Count', data: [], backgroundColor: '#fbbf24' }] },
          options: {
            responsive: true,
            scales: { y: { beginAtZero: true, grid: { color: 'rgba(15,23,42,0.12)' }, ticks: { color: '#475569' } },
                      x: { grid: { color: 'rgba(15,23,42,0.0)' }, ticks: { color: '#475569' } } },
            plugins: { legend: { display: false } }
          }
        });
      }

      if (!chartCatCount) {
        chartCatCount = new Chart($('chartCatCount'), {
          type: 'bar',
          data: { labels: [], datasets: [{ label: 'Count', data: [], backgroundColor: '#60a5fa' }] },
          options: {
            responsive: true,
            scales: { y: { beginAtZero: true, grid: { color: 'rgba(15,23,42,0.12)' }, ticks: { color: '#475569' } },
                      x: { grid: { color: 'rgba(15,23,42,0.0)' }, ticks: { color: '#475569' } } },
            plugins: { legend: { display: false } }
          }
        });
      }

      if (!chartCatAvg) {
        chartCatAvg = new Chart($('chartCatAvg'), {
          type: 'bar',
          data: { labels: [], datasets: [{ label: 'Avg rating', data: [], backgroundColor: '#34d399' }] },
          options: {
            responsive: true,
            scales: { y: { min: 0, max: 10, beginAtZero: true, grid: { color: 'rgba(15,23,42,0.12)' }, ticks: { color: '#475569' } },
                      x: { grid: { color: 'rgba(15,23,42,0.0)' }, ticks: { color: '#475569' } } },
            plugins: { legend: { display: false } }
          }
        });
      }

      if (!chartMonthlyCount) {
        chartMonthlyCount = new Chart($('chartMonthlyCount'), {
          type: 'line',
          data: { labels: [], datasets: [{
            label: 'Monthly count',
            data: [],
            borderColor: '#60a5fa',
            backgroundColor: 'rgba(96,165,250,0.15)',
            tension: 0.25,
            fill: true
          }]},
          options: {
            responsive: true,
            scales: { y: { beginAtZero: true, grid: { color: 'rgba(15,23,42,0.12)' }, ticks: { color: '#475569' } },
                      x: { grid: { color: 'rgba(15,23,42,0.0)' }, ticks: { color: '#475569' } } },
            plugins: { legend: { display: false } }
          }
        });
      }

      if (!chartMonthlyAvg) {
        chartMonthlyAvg = new Chart($('chartMonthlyAvg'), {
          type: 'line',
          data: { labels: [], datasets: [{
            label: 'Monthly avg rating',
            data: [],
            borderColor: '#fbbf24',
            backgroundColor: 'rgba(251,191,36,0.18)',
            tension: 0.25,
            fill: true,
            spanGaps: true
          }]},
          options: {
            responsive: true,
            scales: { y: { min: 0, max: 10, grid: { color: 'rgba(15,23,42,0.12)' }, ticks: { color: '#475569' } },
                      x: { grid: { color: 'rgba(15,23,42,0.0)' }, ticks: { color: '#475569' } } },
            plugins: { legend: { display: false } }
          }
        });
      }
    }

    function recompute() {
      const filt = filterRows();
      updateKpis(filt);
      ensureCharts();

      // Lang share
      const langCounts = groupBy(filt, r => r.jazyk || '(nezadaný)');
      const langLabels = Array.from(langCounts.keys()).sort();
      // keep consistent order by count desc:
      const langSorted = Array.from(langCounts.entries()).sort((a,b)=>b[1]-a[1]);
      const langLabels2 = langSorted.map(x => x[0]);
      const langVals2 = langSorted.map(x => x[1]);

      chartLang.data.labels = langLabels2;
      chartLang.data.datasets[0].data = langVals2;
      const colors = ['#60a5fa','#34d399','#fbbf24','#f472b6','#a78bfa','#22c55e','#fb7185','#38bdf8'];
      chartLang.data.datasets[0].backgroundColor = langLabels2.map((_, i) => colors[i % colors.length]);
      chartLang.update();

      // Rating histogram 1..10
      const hist = new Array(10).fill(0);
      for (const r of filt) {
        if (r.rating === null || r.rating === undefined) continue;
        const v = r.rating;
        if (v >= 1 && v <= 10) hist[v-1]++;
      }
      chartHist.data.labels = [1,2,3,4,5,6,7,8,9,10].map(String);
      chartHist.data.datasets[0].data = hist;
      chartHist.update();

      // Category counts
      const catCounts = groupBy(filt, r => r.kategorie || '(nezadaná)');
      const catSortedCount = Array.from(catCounts.entries()).sort((a,b)=>b[1]-a[1]);
      chartCatCount.data.labels = catSortedCount.map(x => x[0]);
      chartCatCount.data.datasets[0].data = catSortedCount.map(x => x[1]);
      chartCatCount.update();

      // Category avg rating
      const catAvg = groupAvgBy(filt, r => r.kategorie || '(nezadaná)');
      catAvg.sort((a,b)=>b.avgRating-a.avgRating);
      chartCatAvg.data.labels = catAvg.map(x => x.kategorie);
      chartCatAvg.data.datasets[0].data = catAvg.map(x => Number.isFinite(x.avgRating) ? Number(x.avgRating.toFixed(2)) : null);
      chartCatAvg.update();

      // Monthly trend
      const monthCounts = new Map();
      const monthSum = new Map();
      const monthCnt = new Map();

      for (const r of filt) {
        if (!r.datum) continue;
        const month = String(r.datum).slice(0,7); // yyyy-MM
        monthCounts.set(month, (monthCounts.get(month) || 0) + 1);
        if (r.rating !== null && r.rating !== undefined) {
          monthSum.set(month, (monthSum.get(month) || 0) + r.rating);
          monthCnt.set(month, (monthCnt.get(month) || 0) + 1);
        }
      }

      const months = Array.from(monthCounts.keys()).sort();
      chartMonthlyCount.data.labels = months;
      chartMonthlyCount.data.datasets[0].data = months.map(m => monthCounts.get(m) || 0);
      chartMonthlyCount.update();

      chartMonthlyAvg.data.labels = months;
      chartMonthlyAvg.data.datasets[0].data = months.map(m => {
        const n = monthCnt.get(m) || 0;
        if (!n) return null;
        return (monthSum.get(m) / n);
      });
      chartMonthlyAvg.update();

      // Category table (top 10 by avg rating, rating non-null)
      const body = $('catTableBody');
      body.innerHTML = '';
      const top = catAvg
        .filter(x => x.count > 0)
        .slice(0, 10);
      if (!top.length) {
        const tr = document.createElement('tr');
        tr.innerHTML = '<td colspan="3" style="color: var(--muted);">No data for current filters.</td>';
        body.appendChild(tr);
        return;
      }
      for (const x of top) {
        const tr = document.createElement('tr');
        const avgTxt = Number.isFinite(x.avgRating) ? x.avgRating.toFixed(2) : '-';
        tr.innerHTML = '<td>' + x.kategorie + '</td><td>' + avgTxt + '</td><td>' + x.count + '</td>';
        body.appendChild(tr);
      }
    }

    function clearFilters() {
      $('filterStartDate').value = '';
      $('filterEndDate').value = '';
      $('filterRatingMin').value = '';
      $('filterRatingMax').value = '';
      $('filterQuery').value = '';

      const catOpts = $('msCategoriesOptions');
      const langOpts = $('msLanguagesOptions');
      for (const cb of Array.from(catOpts.querySelectorAll('input[type="checkbox"]'))) cb.checked = false;
      for (const cb of Array.from(langOpts.querySelectorAll('input[type="checkbox"]'))) cb.checked = false;
      updateMsButtonLabel('msCategoriesOptions', 'msCategoriesBtn');
      updateMsButtonLabel('msLanguagesOptions', 'msLanguagesBtn');
      // Trigger recompute
      recompute();
    }

    $('filterStartDate').addEventListener('change', recompute);
    $('filterEndDate').addEventListener('change', recompute);
    $('filterRatingMin').addEventListener('change', recompute);
    $('filterRatingMax').addEventListener('change', recompute);
    $('filterQuery').addEventListener('input', () => { clearTimeout(window.__dashTimer); window.__dashTimer = setTimeout(recompute, 250); });
    $('clearBtn').addEventListener('click', clearFilters);

    initSelects();
    recompute();
  </script>
</body>
</html>
'@

$html = $html.Replace('__ROWS_JSON__', $rowsJson)
$html | Set-Content -LiteralPath $OutputHtml -Encoding UTF8
Write-Output "Wrote interactive dashboard: $OutputHtml"

