param(
  [string]$DataJson = ""
)

if ([string]::IsNullOrWhiteSpace($DataJson)) {
  $DataJson = Join-Path $PSScriptRoot 'manager-dashboard.data.json'
}

if (-not (Test-Path -LiteralPath $DataJson)) {
  throw "Dashboard data JSON not found: $DataJson"
}

$obj = (Get-Content -Raw -LiteralPath $DataJson -Encoding UTF8) | ConvertFrom-Json

Write-Output ("TotalRows=" + $obj.kpis.totalRows)
Write-Output ("MissingDate=" + $obj.kpis.missingDate)
Write-Output ("MissingRating=" + $obj.kpis.missingRating)
Write-Output ("AvgRatingOverall=" + $obj.kpis.avgRatingOverall)
Write-Output ""

Write-Output "Top categories by avg rating (top 5):"
$obj.categoriesByAvgRating |
  Select-Object -First 5 -Property kategorie,avgRating,count |
  Format-Table -AutoSize

