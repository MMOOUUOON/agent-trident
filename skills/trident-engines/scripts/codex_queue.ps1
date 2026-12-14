# Run Codex jobs one at a time (small usage limits); retry a job stopped by a limit after a pause.
# Each -Jobs entry is "<dir>\<name>": reads <dir>\<name>_prompt.md, writes <name>_last.md and <name>_run<N>.log there.
param(
  [Parameter(Mandatory)][string]$Repo,
  [Parameter(Mandatory)][string[]]$Jobs,
  [string]$Model = '',
  [string]$StartAt = '',
  [int]$RetryHours = 5,
  [int]$MaxTries = 3
)
if ($StartAt) { while ((Get-Date) -lt (Get-Date $StartAt)) { Start-Sleep 60 } }
$m = if ($Model) { @('-m', $Model) } else { @() }
foreach ($j in $Jobs) {
  $d = Split-Path $j; $n = Split-Path $j -Leaf
  for ($t = 1; $t -le $MaxTries; $t++) {
    # the Windows app updates itself: find the newest codex.exe every try (PATH first)
    $c = (Get-Command codex -ErrorAction SilentlyContinue).Source
    if (-not $c) {
      $c = Get-ChildItem 'C:\Program Files\WindowsApps' -Directory -Filter 'OpenAI.Codex_*' | Sort-Object Name -Descending |
           ForEach-Object { Join-Path $_.FullName 'app\resources\codex.exe' } | Where-Object { Test-Path $_ } | Select-Object -First 1
    }
    $log = "$d\${n}_run$t.log"
    Get-Content "$d\${n}_prompt.md" -Raw | & $c exec @m -s danger-full-access -C $Repo -o "$d\${n}_last.md" - *> $log
    "$(Get-Date -f 'MM-dd HH:mm') $n try $t exit $LASTEXITCODE"
    # ponytail: fixed pause on a limit hit; parse the "try again at" time if the pause wastes too much
    if (Select-String -Path $log -Pattern 'usage limit|out of credits' -Quiet) { Start-Sleep ($RetryHours * 3600) } else { break }
  }
}
