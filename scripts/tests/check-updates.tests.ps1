#requires -Version 7
# Проверяем настоящий check-updates на временном манифесте. Вместо сети используем ответы gh.
$ErrorActionPreference = 'Stop'
$tools = Split-Path -Parent $PSScriptRoot
$relative = 'build/check-updates-' + [guid]::NewGuid().ToString('N')
$tmp = Join-Path (Split-Path -Parent $tools) $relative
$oldManifest = $env:MANIFEST
$oldOutput = $env:GITHUB_OUTPUT
function gh {
  if ($args[0] -ne 'api' -or $args[1] -ne 'repos/acme/next/releases/latest') {
    throw "Непредусмотренный запрос к gh $args"
  }
  $global:LASTEXITCODE = 0
  '{"tag_name":"v1.2.0","assets":[{"name":"repo.zip","browser_download_url":"https://example.org/new.zip"}]}'
}

New-Item -ItemType Directory -Path $tmp -Force | Out-Null
try {
  $env:MANIFEST = "$relative/manifest.json"
  $env:GITHUB_OUTPUT = Join-Path $tmp 'output.txt'
  $path = Join-Path $tmp 'manifest.json'
  @'
{
  "package": { "version": "2.3.0" },
  "plugins": [],
  "pending": [
    { "id": "next", "version": "1.1.0", "reason": "Нужна новая EDT",
      "source": { "type": "zip", "url": "https://example.org/old.zip" },
      "update": { "kind": "gh-release", "repo": "acme/next", "asset": "^repo\\.zip$" } },
    { "id": "held", "version": "1.0.0",
      "update": { "kind": "gh-release", "repo": "acme/held", "hold": true } }
  ]
}
'@ | Set-Content $path
  $before = Get-Content $path -Raw
  & "$tools/check-updates.ps1" -DryRun
  if ((Get-Content $path -Raw) -cne $before) { throw "DryRun изменил манифест" }
  & "$tools/check-updates.ps1"
  $m = Get-Content $path -Raw | ConvertFrom-Json
  if ($m.pending[0].version -ne '1.2.0' -or $m.pending[0].source.url -ne 'https://example.org/new.zip') {
    throw "Версия и URL отложенного плагина не обновились вместе"
  }
  if ($m.pending[1].version -ne '1.0.0' -or $m.plugins.Count -or $m.package.version -ne '2.3.0' -or
      ((Get-Content $env:GITHUB_OUTPUT) -join ',') -ne 'changed=false,changed=false') {
    throw "Обновление pending нарушило hold или вызвало релиз"
  }

  $m.pending[0].update.repo = 'acme/unavailable'
  $m | ConvertTo-Json -Depth 12 | Set-Content $path
  $failed = $false
  try { & "$tools/check-updates.ps1" }
  catch { $failed = $_.Exception.Message -like '*проверка неполна*next*' }
  if (-not $failed) { throw "Сбой источника pending должен прерывать проверку" }
  Write-Host "Проверки обновления pending прошли"
} finally {
  $env:MANIFEST = $oldManifest
  $env:GITHUB_OUTPUT = $oldOutput
  Remove-Item -Recurse -Force $tmp
}
