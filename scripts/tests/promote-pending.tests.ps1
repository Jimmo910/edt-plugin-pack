#requires -Version 7
# Имитируем файлы, которые получают в sync от bump и probe.
$ErrorActionPreference = 'Stop'
$promote = Join-Path (Split-Path -Parent $PSScriptRoot) 'promote-pending.ps1'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('promote-' + [guid]::NewGuid().ToString('N'))
$meta = Join-Path $tmp 'meta-2027.1'
$results = Join-Path $tmp 'results-2027.1'
New-Item -ItemType Directory -Path $meta,$results -Force | Out-Null
try {
  $path = Join-Path $meta 'manifest.json'
  $flag = Join-Path $meta 'changed.txt'
  $summary = Join-Path $meta 'summary.txt'
  $report = Join-Path $results 'results.tsv'
  $fixture = @'
{
  "package": { "edtLine": "2027.1", "version": "2.3.0" },
  "plugins": [{ "id": "base" }],
  "pending": [
    { "id": "one", "featureId": "a", "version": "1.0", "reason": "Причина 1", "category": "mcp" },
    { "id": "two", "featureId": "b", "version": "2.0", "reason": "Причина 2" }
  ]
}
'@
  Set-Content $path $fixture
  Set-Content $flag 'false'
  Set-Content $summary ''
  Set-Content $report "one`ta.feature.group`t2","two`tb.feature.group`t2"
  & $promote $tmp $tmp
  if ((Get-Content $flag) -ne 'false' -or (Get-Content $path -Raw).Trim() -ne $fixture.Trim()) {
    throw "Без успешных установок изменились данные bump"
  }

  Set-Content $report "one`twrong.feature.group`t0","two`tb.feature.group`t2"
  $rejected = $false
  try { & $promote $tmp $tmp }
  catch { $rejected = $_.Exception.Message -like '*Неожиданный результат probe*' }
  if (-not $rejected) { throw "Нельзя добавлять плагин по результату проверки другого IU" }

  Set-Content $report "one`ta.feature.group`t0","two`tb.feature.group`t2"
  & $promote $tmp $tmp
  $m = Get-Content $path -Raw | ConvertFrom-Json
  if ($m.plugins.Count -ne 2 -or $m.plugins[1].category -ne 'mcp' -or $m.plugins[1].PSObject.Properties['reason'] -or
      $m.pending.Count -ne 1 -or $m.pending[0].reason -ne 'Причина 2' -or $m.package.version -ne '2.3.1' -or
      (Get-Content $flag) -ne 'true' -or (Get-Content $summary) -ne 'one: добавлен 1.0') {
    throw "Ошибка переноса одного плагина или повышения версии"
  }

  Set-Content $report "two`tb.feature.group`t0"
  & $promote $tmp $tmp
  $m = Get-Content $path -Raw | ConvertFrom-Json
  if ($m.plugins.Count -ne 3 -or $m.pending.Count -or $m.package.version -ne '2.3.1' -or
      (Get-Content $summary) -ne 'one: добавлен 1.0; two: добавлен 2.0') {
    throw "При готовом обновлении потеряна сводка или повторно повышена версия"
  }

  Set-Content $path $fixture
  Set-Content $flag 'false'
  Set-Content $summary ''
  Set-Content $report "one`ta.feature.group`t0","two`tb.feature.group`t0"
  & $promote $tmp $tmp
  $m = Get-Content $path -Raw | ConvertFrom-Json
  if ($m.package.version -ne '2.3.1' -or $m.plugins.Count -ne 3) { throw "Два добавления должны дать один патч" }

  $m.PSObject.Properties.Remove('pending')
  $m | ConvertTo-Json -Depth 12 | Set-Content $path
  [IO.File]::WriteAllText($report, '')
  & $promote $tmp $tmp
  Write-Host "Проверки добавления отложенных плагинов прошли"
} finally {
  Remove-Item -Recurse -Force $tmp
}
