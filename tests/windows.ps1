# Test only the packaged file. Nothing from the machine report goes to the CI log.
$ErrorActionPreference = 'Stop'
$env:LUMA_TEST = '1'
$dest = Join-Path $env:TEMP ('Luma Test & Test ' + [guid]::NewGuid().ToString())
Expand-Archive -LiteralPath 'dist\Luma-PC-Doctor.zip' -DestinationPath $dest
$cmd = Join-Path $dest 'Luma-PC-Doctor.cmd'
$body = [IO.File]::ReadAllText($cmd)
$parts = @($body -split "\r?\n" | Where-Object { $_ -match '^"[^"]*"(\s+\^)?$' } | ForEach-Object { ($_ -split '"')[1] })
if ($parts.Count -lt 10) { throw 'No command found' }
$null = [scriptblock]::Create(($parts -join ' '))
$result = @(& $cmd)
if ($LASTEXITCODE -ne 0) { throw 'Check failed' }
$path = $result[-1]
if (!(Test-Path -LiteralPath $path -PathType Leaf)) { throw 'No report generated' }
$html = [IO.File]::ReadAllText($path)
if (!$html.StartsWith('<!doctype html>')) { throw 'Missing HTML page' }
$payload = [regex]::Match($html, '(?s)<script type="application/json" id="data">(.*?)</script>').Groups[1].Value
$metrics = $payload | ConvertFrom-Json
if (!($metrics.total -gt 0 -and $metrics.size -gt 0)) { throw 'Missing RAM or disk space' }
if ($metrics.cpu.Count -ne 5) { throw 'Missing CPU samples' }
if ($null -eq $metrics.startup) { throw 'No startup collection' }
if ($null -eq $metrics.temp) { throw 'No temp count' }
Write-Host 'Windows package smoke test passed.'
