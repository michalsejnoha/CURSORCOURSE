param(
  [string]$InputPath = "",
  [string]$OutputPath = ""
)

if ([string]::IsNullOrWhiteSpace($InputPath)) {
  $InputPath = Join-Path $PSScriptRoot 'messy-feedback.csv'
}
if ([string]::IsNullOrWhiteSpace($OutputPath)) {
  $OutputPath = Join-Path $PSScriptRoot 'messy-feedback.cleaned.csv'
}

function Remove-Diacritics([string]$s) {
  if ([string]::IsNullOrWhiteSpace($s)) { return "" }
  $norm = $s.Normalize([System.Text.NormalizationForm]::FormD)
  $sb = New-Object System.Text.StringBuilder
  foreach ($ch in $norm.ToCharArray()) {
    $cat = [System.Globalization.CharUnicodeInfo]::GetUnicodeCategory($ch)
    if ($cat -ne [System.Globalization.UnicodeCategory]::NonSpacingMark) {
      [void]$sb.Append($ch)
    }
  }
  return $sb.ToString()
}

function Normalize-Date([string]$raw) {
  if ([string]::IsNullOrWhiteSpace($raw)) { return "" }
  $s = $raw.Trim()

  # ISO: 2026-01-16
  if ($s -match '^\d{4}-\d{2}-\d{2}$') {
    try {
      return ([datetime]::ParseExact($s, 'yyyy-MM-dd', $null)).ToString('yyyy-MM-dd')
    } catch { return "" }
  }

  # Numeric with dots: 15.01.2026 / 17.1.26
  if ($s -match '^(?<d>\d{1,2})\.(?<m>\d{1,2})\.(?<y>\d{2}|\d{4})$') {
    $day = [int]$Matches.d
    $month = [int]$Matches.m
    $year = [int]$Matches.y
    if ($year -lt 100) { $year = 2000 + $year }
    try { return ([datetime]::new($year, $month, $day)).ToString('yyyy-MM-dd') } catch { return "" }
  }

  # Numeric with slashes: 17/1/26
  if ($s -match '^(?<d>\d{1,2})/(?<m>\d{1,2})/(?<y>\d{2}|\d{4})$') {
    $day = [int]$Matches.d
    $month = [int]$Matches.m
    $year = [int]$Matches.y
    if ($year -lt 100) { $year = 2000 + $year }
    try { return ([datetime]::new($year, $month, $day)).ToString('yyyy-MM-dd') } catch { return "" }
  }

  # English month name: February 22 2026
  if ($s -match '^(?<mon>[A-Za-z]+)\s+(?<d>\d{1,2})\s+(?<y>\d{4})$') {
    $monKey = (Remove-Diacritics($Matches.mon).ToLower())
    $day = [int]$Matches.d
    $year = [int]$Matches.y
    $month = switch ($monKey) {
      'january' { 1 }
      'february' { 2 }
      'march' { 3 }
      'april' { 4 }
      'may' { 5 }
      'june' { 6 }
      'july' { 7 }
      'august' { 8 }
      'september' { 9 }
      'october' { 10 }
      'november' { 11 }
      'december' { 12 }
      default { 0 }
    }
    if ($month -eq 0) { return "" }
    try { return ([datetime]::new($year, $month, $day)).ToString('yyyy-MM-dd') } catch { return "" }
  }

  # Czech/Slovak month in genitive: 22. ledna 2026 / 10. května 2026
  # Examples in file: "15. března 2026", "3. února 2026", "28.04.2026" (numeric part handled earlier)
  if ($s -match '^(?<d>\d{1,2})\.?\s+(?<mon>[^\d]+?)\s+(?<y>\d{4})$') {
    $day = [int]$Matches.d
    $year = [int]$Matches.y
    $monRaw = $Matches.mon.Trim().Trim('.')
    $monKey = (Remove-Diacritics($monRaw).ToLower()).Replace(' ', '')

    $month = switch ($monKey) {
      # Czech/Slovak (accentless)
      'leden' { 1 }; 'ledna' { 1 }; 'januar' { 1 }; 'januara' { 1 }; 'januare' { 1 }
      'unor' { 2 }; 'unora' { 2 }; 'februar' { 2 }; 'februara' { 2 }
      'brezen' { 3 }; 'brezna' { 3 }; 'marca' { 3 }
      'duben' { 4 }; 'dubna' { 4 }; 'april' { 4 }; 'aprila' { 4 }
      'kveten' { 5 }; 'kvetna' { 5 }; 'maja' { 5 }
      'cerven' { 6 }; 'cervna' { 6 }; 'juna' { 6 }; 'jun' { 6 }
      'cervenec' { 7 }; 'cervence' { 7 }; 'jula' { 7 }; 'jul' { 7 }
      'zari' { 9 }; 'septembra' { 9 }
      'rijen' { 10 }; 'rijna' { 10 }; 'oktobra' { 10 }; 'oktober' { 10 }
      'listopad' { 11 }; 'listopadu' { 11 }; 'novembra' { 11 }; 'november' { 11 }
      'prosinec' { 12 }; 'prosince' { 12 }; 'decembra' { 12 }; 'december' { 12 }
      default { 0 }
    }

    if ($month -eq 0) { return "" }
    try { return ([datetime]::new($year, $month, $day)).ToString('yyyy-MM-dd') } catch { return "" }
  }

  return ""
}

function Normalize-Category([string]$raw) {
  if ([string]::IsNullOrWhiteSpace($raw)) { return "" }
  $key = (Remove-Diacritics($raw).ToLower()).Trim()
  $key = ($key -replace '\s+', ' ')

  switch ($key) {
    'produkt' { return 'product' }
    'product' { return 'product' }
    'cena' { return 'price' }
    'price' { return 'price' }
    'dodani' { return 'delivery' }
    'delivery' { return 'delivery' }
    'zakaznicka podpora' { return 'customer_support' }
    'customer support' { return 'customer_support' }
    'celkova spokojenost' { return 'overall_satisfaction' }
    'overall satisfaction' { return 'overall_satisfaction' }
    default { return $key } # keep something (normalized) instead of losing info
  }
}

function Normalize-Rating([string]$raw) {
  if ([string]::IsNullOrWhiteSpace($raw)) { return "" }
  $s = $raw.Trim()
  if ($s -match '^\d+$') {
    $v = [int]$s
    if ($v -lt 1) { $v = 1 }
    if ($v -gt 10) { $v = 10 }
    return $v.ToString()
  }

  $key = (Remove-Diacritics($s).ToLower()).Trim()
  $key = ($key -replace '\s+', ' ')

  $mapped = switch ($key) {
    'hrozne' { 1 }
    'terrible' { 1 }
    'spatne' { 2 }
    'bad' { 2 }
    'prumerne' { 5 }
    'average' { 5 }
    'ok' { 5 }
    'dobry' { 4 }
    'dobre' { 4 }
    'good' { 4 }
    'vyborne' { 9 }
    'excellent' { 9 }
    'vybornE' { 9 }
    default { $null }
  }

  # Robustness: PowerShell switch can theoretically return an array,
  # but we need a single scalar rating.
  if ($mapped -is [System.Array]) {
    $mapped = $mapped[0]
  }

  if ($null -eq $mapped) { return "" }
  if ($mapped -lt 1) { $mapped = 1 }
  if ($mapped -gt 10) { $mapped = 10 }
  return $mapped.ToString()
}

$inputExists = Test-Path -LiteralPath $InputPath
if (-not $inputExists) {
  throw "Input CSV not found: $InputPath"
}

$lines = Get-Content -LiteralPath $InputPath -Encoding UTF8
$rows = $lines | ConvertFrom-Csv

$cleaned = New-Object System.Collections.Generic.List[object]

$total = 0
$dateProvided = 0
$dateParsedOk = 0
$ratingProvided = 0
$ratingParsedOk = 0
$ratingTextMapped = 0
$unknownCategory = 0

foreach ($r in $rows) {
  $total++

  $rawDate = [string]$r.datum
  if (-not [string]::IsNullOrWhiteSpace($rawDate)) {
    $dateProvided++
  }
  $normDate = Normalize-Date $rawDate
  if (-not [string]::IsNullOrWhiteSpace($normDate)) {
    $dateParsedOk++
  }

  $rawRating = [string]$r.hodnoceni
  if (-not [string]::IsNullOrWhiteSpace($rawRating)) {
    $ratingProvided++
  }
  $normRating = Normalize-Rating $rawRating
  if (-not [string]::IsNullOrWhiteSpace($normRating)) {
    $ratingParsedOk++
    # Detect whether it was text-based (non-numeric input)
    if (-not ($rawRating.Trim() -match '^\d+$')) { $ratingTextMapped++ }
  }

  $normCategory = Normalize-Category ([string]$r.kategorie)
  if ($normCategory -notin @('product','price','delivery','customer_support','overall_satisfaction','')) {
    $unknownCategory++
  }

  $cleaned.Add([pscustomobject]@{
    id = [string]$r.id
    jmeno = [string]$r.jmeno
    email = [string]$r.email
    datum = $normDate
    kategorie = $normCategory
    hodnoceni = $normRating
    komentar = [string]$r.komentar
    jazyk = [string]$r.jazyk
  })
}

$outDir = Split-Path -Parent $OutputPath
if (-not (Test-Path -LiteralPath $outDir)) {
  New-Item -ItemType Directory -Path $outDir | Out-Null
}

$cleaned |
  Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Encoding UTF8

Write-Output "Rows: $total"
Write-Output "Date provided: $dateProvided; parsed OK: $dateParsedOk"
Write-Output "Rating provided: $ratingProvided; parsed OK: $ratingParsedOk; text-mapped: $ratingTextMapped"
Write-Output "Unknown category values (kept normalized key): $unknownCategory"
Write-Output "Wrote: $OutputPath"

