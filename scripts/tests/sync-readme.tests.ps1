#requires -Version 7
# Тест для scripts/sync-readme.ps1 — синхронизация колонки «Версия» в README с манифестами.
$ErrorActionPreference = 'Stop'
$here   = Split-Path -Parent $MyInvocation.MyCommand.Path
$script = Join-Path (Split-Path -Parent $here) 'sync-readme.ps1'

$fails = 0
function Assert([bool]$cond, [string]$msg) {
  if ($cond) { Write-Host "  PASS: $msg" -ForegroundColor Green }
  else       { Write-Host "  FAIL: $msg" -ForegroundColor Red; $script:fails++ }
}
function Invoke-Sync([string]$readme, [string[]]$manifests, [switch]$Check) {
  # Дочерний pwsh через -Command: массив манифестов передаём литералом @('..','..'),
  # т.к. через -File native-exe разбивает массив на отдельные токены и [string[]] не биндится.
  $ml  = '@(' + (($manifests | ForEach-Object { "'" + ($_ -replace "'", "''") + "'" }) -join ',') + ')'
  $chk = if ($Check) { '-Check' } else { '' }
  & pwsh -NoProfile -Command "& '$script' -ReadmePath '$readme' -ManifestPaths $ml $chk; exit `$LASTEXITCODE" *> $null
  return $LASTEXITCODE
}

$tmp = Join-Path ([IO.Path]::GetTempPath()) ("sync-readme-test-" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
  $readme = Join-Path $tmp 'README.md'
  @'
# Test

| Плагин | Версия | Лицензия | Что делает |
|--------|--------|----------|------------|
| [Alpha](https://github.com/acme/alpha) | 1.0.0 | MIT | does alpha |
| [Beta](https://gitlab.com/acme/beta) | 2.0.0 | EPL-2.0 | does beta |
| [Gamma](https://github.com/acme/gamma) | 3.0 | MIT | гамма |
| [Yax](https://github.com/acme/yax) | 0.1 | Apache-2.0 | yax engine |
| [Unmatched](https://github.com/acme/ghost) | 9.9 | MIT | not in manifest |
'@ | Set-Content -Path $readme -Encoding utf8

  $m261 = Join-Path $tmp '2026.1.json'
  @'
{ "package": { "edtLine": "2026.1" },
  "yaxunit": { "version": "0.2", "update": { "repo": "acme/yax" } },
  "plugins": [
    { "id": "alpha", "version": "1.5.0", "repoUrl": "https://github.com/acme/alpha" },
    { "id": "gamma", "version": "3.0", "repoUrl": "https://github.com/acme/gamma" },
    { "id": "beta",  "version": "2.0.0", "repoUrl": "https://gitlab.com/acme/beta" }
  ] }
'@ | Set-Content -Path $m261 -Encoding utf8

  $m262 = Join-Path $tmp '2026.2.json'
  @'
{ "package": { "edtLine": "2026.2" },
  "pending": [{ "id": "gamma", "name": "Gamma", "version": "3.1", "reason": "Нужен пакет A | B" }],
  "yaxunit": { "version": "0.2", "update": { "repo": "acme/yax" } },
  "plugins": [
    { "id": "alpha", "version": "1.5.0", "repoUrl": "https://github.com/acme/alpha" },
    { "id": "beta",  "version": "2.1.0", "repoUrl": "https://gitlab.com/acme/beta" }
  ] }
'@ | Set-Content -Path $m262 -Encoding utf8

  $rc = Invoke-Sync $readme @($m261,$m262) -Check
  Assert ($rc -eq 1) "-Check возвращает 1, когда README разошёлся с манифестами"

  $rc = Invoke-Sync $readme @($m261,$m262)
  Assert ($rc -eq 0) "режим правки завершается кодом 0"
  $out = Get-Content $readme -Raw

  Assert ($out -match '\[Alpha\]\([^)]+\)\s*\|\s*1\.5\.0\s*\|')                              "совпадающие версии -> одно значение (Alpha 1.5.0)"
  Assert ($out -match '\[Beta\]\([^)]+\)\s*\|\s*2\.0\.0 \(2026\.1\) / 2\.1\.0 \(2026\.2\)\s*\|') "расхождение -> обе версии (Beta)"
  Assert ($out.Contains('| 3.0 (2026.1) |')) "для Gamma указана единственная линия, где плагин включён"
  Assert (-not $out.Contains('Нужен пакет')) "без маркеров блок pending не добавляется"
  Assert ($out -match '\[Yax\]\([^)]+\)\s*\|\s*0\.2\s*\|')                                    "версия из блока yaxunit (Yax 0.2)"
  Assert ($out -match '\[Unmatched\]\([^)]+\)\s*\|\s*9\.9\s*\|')                              "строка без совпадения не тронута (9.9)"
  Assert ($out -match 'MIT \| does alpha')                                                    "колонки лицензии/описания сохранены"

  $rc = Invoke-Sync $readme @($m261,$m262) -Check
  Assert ($rc -eq 0) "-Check возвращает 0, когда README в синхроне"

  Add-Content $readme "<!-- pending:start -->`nстарый текст`n<!-- pending:end -->`nхвост"
  $rc = Invoke-Sync $readme @($m261,$m262) -Check
  Assert ($rc -eq 1) "-Check замечает расхождение только в блоке pending"
  $rc = Invoke-Sync $readme @($m261,$m262)
  $out = Get-Content $readme -Raw
  Assert ($rc -eq 0 -and $out.Contains('| 2026.2 | Gamma | 3.1 | Нужен пакет A \| B |')) "состав блока pending и экранирование разделителя"
  Assert ($out.Contains('хвост') -and -not $out.Contains('старый текст')) "заменён только блок между маркерами"
  $rc = Invoke-Sync $readme @($m261,$m262) -Check
  Assert ($rc -eq 0) "повторная проверка блока pending проходит"

  $m = Get-Content $m262 -Raw | ConvertFrom-Json
  $m.pending = @()
  $m.plugins += @{ id = 'gamma'; version = '3.0'; repoUrl = 'https://github.com/acme/gamma' }
  $m | ConvertTo-Json -Depth 8 | Set-Content $m262
  $rc = Invoke-Sync $readme @($m261,$m262)
  $out = Get-Content $readme -Raw
  Assert ($rc -eq 0 -and $out.Contains('| 3.0 |') -and $out -match '<!-- pending:start -->\r?\n<!-- pending:end -->') "после добавления убраны пометка линии и пустая таблица"
}
finally { Remove-Item -Recurse -Force $tmp }

if ($fails -gt 0) { Write-Host "`n$fails проверок упало" -ForegroundColor Red; exit 1 }
Write-Host "`nВсе проверки прошли" -ForegroundColor Green
exit 0
