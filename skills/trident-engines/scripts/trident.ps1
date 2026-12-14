# Trident runner: start Claude / Codex / Antigravity / Gemini jobs at once, one git worktree per job, then summarise.
# -Jobs = JSON file: [{ "name": "...", "engine": "claude|codex|antigravity|gemini", "prompt": "path/to/prompt.md" }]
param(
  [Parameter(Mandatory)][string]$Repo,
  [Parameter(Mandatory)][string]$Jobs,
  [double]$Hours = 8,
  [string]$CodexModel = '',                       # empty = Codex default model
  [string]$ClaudeArgs = '--permission-mode acceptEdits',
  [switch]$NoWorktree                             # run every job in -Repo itself (only for read-only jobs)
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
$list = Get-Content $Jobs -Raw | ConvertFrom-Json
$out  = Join-Path (Split-Path (Resolve-Path $Jobs)) ('trident_' + (Get-Date -f 'MMdd_HHmm'))
New-Item -ItemType Directory -Force $out | Out-Null

function Find-Codex {
  $c = Get-Command codex -ErrorAction SilentlyContinue
  if ($c) { return $c.Source }
  # the Windows app updates itself and its version folder changes: take the newest
  Get-ChildItem 'C:\Program Files\WindowsApps' -Directory -Filter 'OpenAI.Codex_*' -ErrorAction SilentlyContinue |
    Sort-Object Name -Descending | ForEach-Object { Join-Path $_.FullName 'app\resources\codex.exe' } |
    Where-Object { Test-Path $_ } | Select-Object -First 1
}
function Find-Antigravity {
  $c = Get-Command antigravity-ide, antigravity -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($c) { return $c.Source }
  $p = Join-Path $env:LOCALAPPDATA 'Programs\Antigravity IDE\bin\antigravity-ide.cmd'
  if (Test-Path $p) { $p }
}

$running = foreach ($j in $list) {
  $name = $j.name; $prompt = (Resolve-Path $j.prompt).Path
  $wt = $Repo
  if (-not $NoWorktree) {
    $wt = "$Repo-wt-$name"
    if (-not (Test-Path $wt)) { git -C $Repo worktree add -q -b "trident/$name" $wt | Out-Null }
  }
  $last = Join-Path $out "${name}_last.md"; $log = Join-Path $out "$name.log"
  $done = $last
  switch ($j.engine) {
    'codex' {
      $exe = Find-Codex; if (-not $exe) { throw "codex not found" }
      $m = if ($CodexModel) { @('-m', $CodexModel) } else { @() }
      $job = Start-Job -ArgumentList $exe, $m, $wt, $prompt, $last, $log -ScriptBlock {
        param($exe, $m, $wt, $prompt, $last, $log)
        Get-Content $prompt -Raw | & $exe exec @m -s danger-full-access -C $wt -o $last - *> $log; $LASTEXITCODE }
    }
    'claude' {
      $job = Start-Job -ArgumentList $wt, $prompt, $last, $log, $ClaudeArgs -ScriptBlock {
        param($wt, $prompt, $last, $log, $a)
        Set-Location $wt
        Get-Content $prompt -Raw | & claude -p @($a -split ' ') 2> $log | Set-Content $last -Encoding utf8; $LASTEXITCODE }
    }
    'gemini' {
      $job = Start-Job -ArgumentList $wt, $prompt, $last, $log -ScriptBlock {
        param($wt, $prompt, $last, $log)
        Set-Location $wt
        & gemini -y -p (Get-Content $prompt -Raw) 2> $log | Set-Content $last -Encoding utf8; $LASTEXITCODE }
    }
    'antigravity' {
      $exe = Find-Antigravity; if (-not $exe) { throw "antigravity-ide not found" }
      New-Item -ItemType Directory -Force "$wt\.agent\rules" | Out-Null
      Copy-Item $prompt "$wt\.agent\TASK.md" -Force
      Set-Content "$wt\.agent\rules\worker.md" -Encoding utf8 -Value @'
You are a worker in a multi-engine run. Do the task in .agent/TASK.md in this folder, following its rules.
When finished (or blocked), write .agent/DONE.md: what was done, numbers, what looks wrong, what was NOT checked, commit hashes.
Do not edit files outside this folder. Never force-push. Never run `git add -A`.
'@
      Remove-Item "$wt\.agent\DONE.md" -ErrorAction SilentlyContinue
      & $exe -n $wt
      $done = "$wt\.agent\DONE.md"
      $job = $null   # ponytail: no process to watch - polls DONE.md; someone may need to press start in the Agent Manager
    }
    default { throw "unknown engine '$($j.engine)' for job $name" }
  }
  [pscustomobject]@{ Name = $name; Engine = $j.engine; Worktree = $wt; Done = $done; Job = $job; Start = Get-Date; State = 'running' }
  "$(Get-Date -f 'HH:mm') started $name on $($j.engine) in $wt"
}
$running = @($running | Where-Object { $_ -is [pscustomobject] })

$deadline = (Get-Date).AddHours($Hours)
while (($running | Where-Object State -eq 'running') -and (Get-Date) -lt $deadline) {
  foreach ($r in $running | Where-Object State -eq 'running') {
    $fin = (Test-Path $r.Done) -and (Get-Item $r.Done).Length -gt 0 -and (Get-Item $r.Done).LastWriteTime -gt $r.Start
    if ($r.Job -and $r.Job.State -ne 'Running') { $fin = $true }
    if ($fin) { $r.State = 'finished'; "$(Get-Date -f 'HH:mm') finished $($r.Name)" }
  }
  Start-Sleep 30
}
foreach ($r in $running | Where-Object State -eq 'running') { $r.State = 'timeout' }

"`n=== trident summary ($out) ==="
foreach ($r in $running) {
  $exit = if ($r.Job) { Receive-Job $r.Job -ErrorAction SilentlyContinue | Select-Object -Last 1 } else { '-' }
  $note = ''
  $logf = Join-Path $out "$($r.Name).log"
  if ((Test-Path $logf) -and (Select-String -Path $logf -Pattern 'usage limit|out of credits|could not be refreshed' -Quiet)) { $note = 'LIMIT/LOGIN - resume later' }
  '{0,-14} {1,-12} {2,-9} exit={3,-4} {4}  {5}' -f $r.Name, $r.Engine, $r.State, $exit, $note, $r.Done
}
