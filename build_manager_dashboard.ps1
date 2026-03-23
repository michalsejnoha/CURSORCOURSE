param(
  [string]$InputPath = "",
  [string]$OutputHtml = "",
  [string]$OutputJson = ""
)

if ([string]::IsNullOrWhiteSpace($InputPath)) {
  $InputPath = Join-Path $PSScriptRoot 'messy-feedback.cleaned.csv'
}
if ([string]::IsNullOrWhiteSpace($OutputHtml)) {
  $OutputHtml = Join-Path $PSScriptRoot 'manager-dashboard.html'
}
if ([string]::IsNullOrWhiteSpace($OutputJson)) {
  $OutputJson = Join-Path $PSScriptRoot 'manager-dashboard.data.json'
}

function TryParse-Int([string]$s) {
  if ([string]::IsNullOrWhiteSpace($s)) { return $null }
  $t = $s.Trim()
  if ($t -notmatch '^-?\d+$') { return $null }
  try { return [int]$t } catch { return $null }
}

if (-not (Test-Path -LiteralPath $InputPath)) {
  throw "Input cleaned CSV not found: $InputPath"
}

$rows = Import-Csv -LiteralPath $InputPath -Encoding UTF8

$total = @($rows).Count
$missingDate = @($rows | Where-Object { [string]::IsNullOrWhiteSpace($_.datum) }).Count
$missingRating = @($rows | Where-Object { [string]::IsNullOrWhiteSpace($_.hodnoceni) }).Count

$ratings = @()
foreach ($r in $rows) {
  $v = TryParse-Int ([string]$r.hodnoceni)
  if ($null -ne $v) { $ratings += $v }
}

$avgOverall = if ($ratings.Count -gt 0) { [Math]::Round(($ratings | Measure-Object -Sum).Sum / $ratings.Count, 2) } else { $null }

# Histogram 1..10
$ratingHistogram = @{}
1..10 | ForEach-Object { $ratingHistogram["$_"] = 0 }
foreach ($v in $ratings) {
  if ($v -ge 1 -and $v -le 10) { $ratingHistogram["$v"] = $ratingHistogram["$v"] + 1 }
}

function MonthKey([string]$isoDate) {
  # expects yyyy-MM-dd
  if ([string]::IsNullOrWhiteSpace($isoDate)) { return $null }
  try {
    $dt = [datetime]::ParseExact($isoDate.Trim(), 'yyyy-MM-dd', $null)
    return $dt.ToString('yyyy-MM')
  } catch {
    return $null
  }
}

$monthsAgg = @{}
foreach ($r in $rows) {
  $mk = MonthKey ([string]$r.datum)
  if ($null -eq $mk) { continue }

  if (-not $monthsAgg.ContainsKey($mk)) {
    $monthsAgg[$mk] = [ordered]@{
      count = 0
      sumRating = 0
      ratingN = 0
    }
  }

  $monthsAgg[$mk].count++
  $v = TryParse-Int ([string]$r.hodnoceni)
  if ($null -ne $v) {
    $monthsAgg[$mk].sumRating += $v
    $monthsAgg[$mk].ratingN++
  }
}

$monthly = @()
$monthKeysSorted = $monthsAgg.Keys | Sort-Object
foreach ($mk in $monthKeysSorted) {
  $o = $monthsAgg[$mk]
  $avg = if ($o.ratingN -gt 0) { [Math]::Round($o.sumRating / $o.ratingN, 2) } else { $null }
  $monthly += [pscustomobject]@{
    month = $mk
    count = $o.count
    avgRating = $avg
  }
}

# Category aggregation
$catAgg = @{}
foreach ($r in $rows) {
  $cat = [string]$r.kategorie
  if ([string]::IsNullOrWhiteSpace($cat)) { $cat = "" }

  if (-not $catAgg.ContainsKey($cat)) {
    $catAgg[$cat] = [ordered]@{
      count = 0
      sumRating = 0
      ratingN = 0
    }
  }
  $catAgg[$cat].count++
  $v = TryParse-Int ([string]$r.hodnoceni)
  if ($null -ne $v) {
    $catAgg[$cat].sumRating += $v
    $catAgg[$cat].ratingN++
  }
}

$categories = @()
foreach ($k in $catAgg.Keys) {
  $o = $catAgg[$k]
  $avg = if ($o.ratingN -gt 0) { [Math]::Round($o.sumRating / $o.ratingN, 2) } else { $null }
  $categories += [pscustomobject]@{
    kategorie = $k
    count = $o.count
    avgRating = $avg
    ratingN = $o.ratingN
  }
}
$categoriesSortedByCount = $categories | Sort-Object -Property count -Descending
$categoriesSortedByAvg = $categories | Sort-Object -Property avgRating -Descending

# Language breakdown
$langAgg = @{}
foreach ($r in $rows) {
  $l = [string]$r.jazyk
  if ([string]::IsNullOrWhiteSpace($l)) { $l = "" }
  if (-not $langAgg.ContainsKey($l)) { $langAgg[$l] = 0 }
  $langAgg[$l]++
}
$languages = @()
foreach ($k in $langAgg.Keys) { $languages += [pscustomobject]@{ jazyk = $k; count = $langAgg[$k] } }
$languagesSorted = $languages | Sort-Object -Property count -Descending

$data = [ordered]@{
  kpis = [ordered]@{
    totalRows = $total
    missingDate = $missingDate
    missingRating = $missingRating
    avgRatingOverall = $avgOverall
  }
  ratingHistogram = $ratingHistogram
  languages = @($languagesSorted | ForEach-Object { [ordered]@{ jazyk = $_.jazyk; count = $_.count } })
  categoriesByCount = @($categoriesSortedByCount | ForEach-Object { [ordered]@{ kategorie = $_.kategorie; count = $_.count } })
  categoriesByAvgRating = @($categoriesSortedByAvg | ForEach-Object { [ordered]@{ kategorie = $_.kategorie; avgRating = $_.avgRating; count = $_.count } })
  monthly = @($monthly | ForEach-Object { [ordered]@{ month = $_.month; count = $_.count; avgRating = $_.avgRating } })
}

$data | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $OutputJson -Encoding UTF8

$jsonInline = (Get-Content -LiteralPath $OutputJson -Raw -Encoding UTF8)

$html = @"
<!doctype html>
<html lang="cs">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Managersky dashboard - feedback</title>
  <script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.1/dist/chart.umd.min.js"></script>
  <style>
    :root { --bg: #0b1220; --card:#111b2e; --text:#e7eefc; --muted:#9db0d0; --border:#223151; }
    body { margin: 0; font-family: system-ui, -apple-system, Segoe UI, Roboto, Arial, sans-serif; background: var(--bg); color: var(--text); }
    .wrap { max-width: 1200px; margin: 0 auto; padding: 18px; }
    h1 { margin: 0 0 14px 0; font-size: 20px; font-weight: 700; }
    .kpis { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 12px; margin-bottom: 16px; }
    .card { background: var(--card); border: 1px solid var(--border); border-radius: 12px; padding: 12px; }
    .kpi-title { color: var(--muted); font-size: 12px; margin-bottom: 6px; }
    .kpi-value { font-size: 18px; font-weight: 800; }
    .grid { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px; }
    canvas { background: transparent; }
    .full { grid-column: 1 / -1; }
    table { width: 100%; border-collapse: collapse; }
    th, td { text-align: left; padding: 8px; border-bottom: 1px solid var(--border); }
    th { color: var(--muted); font-weight: 600; font-size: 12px; }
    td { font-size: 13px; }
    .pill { display: inline-block; padding: 2px 8px; border: 1px solid var(--border); border-radius: 999px; color: var(--muted); font-size: 12px; }
    .note { color: var(--muted); font-size: 12px; margin-top: 8px; }
  </style>
</head>
<body>
  <div class="wrap">
    <h1>Managerska vizualizace (z `messy-feedback.cleaned.csv`)</h1>

    <div class="kpis">
      <div class="card"><div class="kpi-title">Celkem záznamů</div><div class="kpi-value" id="kpiTotal">-</div></div>
      <div class="card"><div class="kpi-title">Chybí datum</div><div class="kpi-value" id="kpiMissingDate">-</div></div>
      <div class="card"><div class="kpi-title">Chybí hodnocení</div><div class="kpi-value" id="kpiMissingRating">-</div></div>
      <div class="card"><div class="kpi-title">Průměrné hodnocení</div><div class="kpi-value" id="kpiAvgRating">-</div></div>
    </div>

    <div class="grid">
      <div class="card"><div class="pill">Podíl jazyků</div><div style="height: 260px; margin-top: 10px;"><canvas id="chartLang"></canvas></div></div>
      <div class="card"><div class="pill">Počty podle kategorií</div><div style="height: 260px; margin-top: 10px;"><canvas id="chartCatCount"></canvas></div></div>
      <div class="card"><div class="pill">Průměrné hodnocení podle kategorií</div><div style="height: 260px; margin-top: 10px;"><canvas id="chartCatAvg"></canvas></div></div>
      <div class="card full"><div class="pill">Trend v čase (počet + průměr)</div><div class="grid" style="grid-template-columns: 1fr 1fr; gap: 12px; margin-top: 10px; margin-bottom: 6px;">
        <div style="height: 260px;"><canvas id="chartMonthlyCount"></canvas></div>
        <div style="height: 260px;"><canvas id="chartMonthlyAvg"></canvas></div>
      </div></div>
    </div>

    <div class="card full" style="margin-top: 12px;">
      <div class="pill">Kategorie: průměrné hodnocení</div>
      <div style="margin-top: 10px; overflow:auto;">
        <table>
          <thead><tr><th>Kategorie</th><th>Průměr</th><th>Počet</th></tr></thead>
          <tbody id="catTableBody"></tbody>
        </table>
      </div>
      <div class="note">Hodnoceni je mapovane na skalu 1..10. Pokud chybi hodnoceni nebo datum, v grafu se to nepromita.</div>
    </div>
  </div>

  <script>
    const DATA = $jsonInline;

    const fmtMaybe = (v) => (v === null || v === undefined || v === '' ? '-' : v);

    document.getElementById('kpiTotal').textContent = DATA.kpis.totalRows;
    document.getElementById('kpiMissingDate').textContent = DATA.kpis.missingDate;
    document.getElementById('kpiMissingRating').textContent = DATA.kpis.missingRating;
    document.getElementById('kpiAvgRating').textContent = fmtMaybe(DATA.kpis.avgRatingOverall);

    const colors = ['#60a5fa','#34d399','#fbbf24','#f472b6','#a78bfa','#22c55e','#fb7185','#38bdf8'];

    function chartDoughnut() {
      const ctx = document.getElementById('chartLang');
      const labels = DATA.languages.map(x => x.jazyk || '(nezadaný)');
      const counts = DATA.languages.map(x => x.count);
      new Chart(ctx, {
        type: 'doughnut',
        data: {
          labels,
          datasets: [{
            data: counts,
            backgroundColor: labels.map((_, i) => colors[i % colors.length])
          }]
        },
        options: {
          responsive: true,
          plugins: { legend: { position: 'bottom' } }
        }
      });
    }

    function chartCatCount() {
      const ctx = document.getElementById('chartCatCount');
      const labels = DATA.categoriesByCount.map(x => x.kategorie || '(nezadaná)');
      const counts = DATA.categoriesByCount.map(x => x.count);
      new Chart(ctx, {
        type: 'bar',
        data: {
          labels,
          datasets: [{
            label: 'Počet záznamů',
            data: counts,
            backgroundColor: '#60a5fa'
          }]
        },
        options: {
          responsive: true,
          scales: {
            y: { beginAtZero: true, ticks: { color: '#9db0d0' }, grid: { color: 'rgba(34,49,81,0.8)' } },
            x: { ticks: { color: '#e7eefc' }, grid: { color: 'rgba(34,49,81,0.0)' } }
          },
          plugins: { legend: { display: false } }
        }
      });
    }

    function chartCatAvg() {
      const ctx = document.getElementById('chartCatAvg');
      const labels = DATA.categoriesByAvgRating.map(x => x.kategorie || '(nezadaná)');
      const avg = DATA.categoriesByAvgRating.map(x => x.avgRating);
      new Chart(ctx, {
        type: 'bar',
        data: {
          labels,
          datasets: [{
            label: 'Průměrné hodnocení',
            data: avg,
            backgroundColor: '#34d399'
          }]
        },
        options: {
          responsive: true,
          scales: {
            y: { min: 0, max: 10, beginAtZero: true, ticks: { color: '#9db0d0' }, grid: { color: 'rgba(34,49,81,0.8)' } },
            x: { ticks: { color: '#e7eefc' }, grid: { color: 'rgba(34,49,81,0.0)' } }
          },
          plugins: { legend: { display: false } }
        }
      });
    }

    function chartMonthlyCount() {
      const ctx = document.getElementById('chartMonthlyCount');
      const labels = DATA.monthly.map(x => x.month);
      const counts = DATA.monthly.map(x => x.count);
      new Chart(ctx, {
        type: 'line',
        data: {
          labels,
          datasets: [{
            label: 'Počet záznamů',
            data: counts,
            borderColor: '#60a5fa',
            backgroundColor: 'rgba(96,165,250,0.15)',
            tension: 0.25,
            fill: true
          }]
        },
        options: {
          responsive: true,
          scales: {
            y: { beginAtZero: true, ticks: { color: '#9db0d0' }, grid: { color: 'rgba(34,49,81,0.8)' } },
            x: { ticks: { color: '#e7eefc' }, grid: { color: 'rgba(34,49,81,0.0)' } }
          },
          plugins: { legend: { display: false } }
        }
      });
    }

    function chartMonthlyAvg() {
      const ctx = document.getElementById('chartMonthlyAvg');
      const labels = DATA.monthly.map(x => x.month);
      const avg = DATA.monthly.map(x => (x.avgRating === null ? null : x.avgRating));
      new Chart(ctx, {
        type: 'line',
        data: {
          labels,
          datasets: [{
            label: 'Průměrné hodnocení',
            data: avg,
            borderColor: '#fbbf24',
            backgroundColor: 'rgba(251,191,36,0.18)',
            tension: 0.25,
            spanGaps: true,
            fill: true
          }]
        },
        options: {
          responsive: true,
          scales: {
            y: { min: 0, max: 10, ticks: { color: '#9db0d0' }, grid: { color: 'rgba(34,49,81,0.8)' } },
            x: { ticks: { color: '#e7eefc' }, grid: { color: 'rgba(34,49,81,0.0)' } }
          },
          plugins: { legend: { display: false } }
        }
      });
    }

    function buildCategoryTable() {
      const body = document.getElementById('catTableBody');
      DATA.categoriesByAvgRating.forEach(x => {
        const tr = document.createElement('tr');
        const cat = x.kategorie || '(nezadaná)';
        const avg = (x.avgRating === null || x.avgRating === undefined) ? '-' : x.avgRating;
        const count = x.count;
        tr.innerHTML = '<td>' + cat + '</td><td>' + avg + '</td><td>' + count + '</td>';
        body.appendChild(tr);
      });
    }

    chartDoughnut();
    chartCatCount();
    chartCatAvg();
    chartMonthlyCount();
    chartMonthlyAvg();
    buildCategoryTable();
  </script>
</body>
</html>
"@

$html | Set-Content -LiteralPath $OutputHtml -Encoding UTF8

Write-Output "Wrote dashboard HTML: $OutputHtml"
Write-Output "Wrote dashboard data: $OutputJson"

