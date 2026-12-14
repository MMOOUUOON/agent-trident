# Shared-resource lock: a file holding "<owner> <ISO time>"; stale after -StaleMin minutes.
#   lock.ps1 -Take gpu -Owner codex-ui      -> exit 0 = yours, exit 1 = busy (prints holder)
#   lock.ps1 -Release gpu -Owner codex-ui   -> deletes it only if it is yours
#   lock.ps1 -SelfTest
param([string]$Take, [string]$Release, [string]$Owner = $env:USERNAME, [string]$Dir = '.locks', [int]$StaleMin = 15, [switch]$SelfTest)

function Test-Free([string]$f, [int]$stale) {
  if (-not (Test-Path $f)) { return $true }
  return (Get-Item $f).LastWriteTime -lt (Get-Date).AddMinutes(-$stale)
}

if ($SelfTest) {
  $d = Join-Path ([IO.Path]::GetTempPath()) "locktest_$PID"; New-Item -ItemType Directory -Force $d | Out-Null
  $f = "$d\gpu.lock"
  if (-not (Test-Free $f 15)) { throw 'absent lock must be free' }
  Set-Content $f 'a now'; if (Test-Free $f 15) { throw 'fresh lock must be busy' }
  (Get-Item $f).LastWriteTime = (Get-Date).AddMinutes(-20); if (-not (Test-Free $f 15)) { throw 'stale lock must be free' }
  Remove-Item $d -Recurse; 'lock self-test OK'; exit 0
}

New-Item -ItemType Directory -Force $Dir | Out-Null
if ($Take) {
  $f = Join-Path $Dir "$Take.lock"
  if (Test-Free $f $StaleMin) { Set-Content $f "$Owner $(Get-Date -Format o)"; exit 0 }
  "busy: $(Get-Content $f)"; exit 1
}
if ($Release) {
  $f = Join-Path $Dir "$Release.lock"
  if ((Test-Path $f) -and ((Get-Content $f) -split ' ')[0] -eq $Owner) { Remove-Item $f }
  exit 0
}
