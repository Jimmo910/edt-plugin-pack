# Применяем результаты probe к артефактам bump до общего выравнивания версий.
param([string]$MetaDir = 'meta', [string]$ResultsDir = 'results')
$ErrorActionPreference = 'Stop'

foreach ($dir in Get-ChildItem $MetaDir -Directory -Filter 'meta-*') {
  $line = $dir.Name.Substring(5)
  $path = Join-Path $dir.FullName 'manifest.json'
  $m = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
  $results = @(Get-Content -LiteralPath (Join-Path $ResultsDir "results-$line/results.tsv"))
  if ($m.package.edtLine -ne $line -or $results.Count -ne $m.pending.Count) {
    throw "Результаты probe не соответствуют манифесту EDT $line"
  }
  $keep = @()
  $added = @()
  $i = 0
  foreach ($p in $m.pending) {
    $row = $results[$i++]
    $key = "$($p.id)`t$($p.featureId).feature.group"
    if ($row -ceq "$key`t2") { $keep += $p; continue }
    if ($row -cne "$key`t0" -or $p.id -in $m.plugins.id) {
      throw "Неожиданный результат probe для EDT $line и плагина $($p.id)"
    }
    $p.PSObject.Properties.Remove('reason')
    $m.plugins += $p
    $added += "$($p.id): добавлен $($p.version)"
  }
  if (-not $added.Count) { continue }
  $m.pending = $keep

  # check-updates мог уже поднять патч за другие обновления этой линии.
  $flag = Join-Path $dir.FullName 'changed.txt'
  $summary = Join-Path $dir.FullName 'summary.txt'
  $changed = (Get-Content $flag -Raw).Trim()
  if ($changed -notin 'true','false') { throw "Нет признака обновления для EDT $line" }
  if ($changed -eq 'false') {
    $v = [version]$m.package.version
    $m.package.version = "$($v.Major).$($v.Minor).$($v.Build + 1)"
  }
  $m | ConvertTo-Json -Depth 12 | Set-Content $path -Encoding utf8
  $previous = ([string](Get-Content $summary -Raw)).TrimEnd()
  (@($previous) + $added | Where-Object { $_ }) -join '; ' | Set-Content $summary -Encoding utf8
  Set-Content $flag 'true' -Encoding utf8
}
