---
name: trident-engines
description: >-
  Run three AI coding engines at once from one Claude Code coordinator: Claude Code headless workers (`claude -p`),
  OpenAI Codex CLI (`codex exec`) and Google Antigravity (file hand-off; Gemini CLI as headless fallback). Each job gets its
  own git worktree + branch, a shared prompt template, a done-signal file, resume notes after a crash or usage limit, and a
  summary at the end. Use when work should be split across Codex / Antigravity / Claude, when the user says "코덱스로",
  "안티그래비티로", "동시에 돌려", "run it on Codex", "hand this to Antigravity", when a Codex job failed with "usage limit",
  "out of credits" or "access token could not be refreshed", or when several long jobs must run unattended overnight.
---

# Trident: three engines, one coordinator

The coordinator (this Claude session) plans, splits, judges and reports. Workers do long hands-on jobs. Read
`trident-rules` before starting more than one worker on the same repo.

| Engine | How it runs | Done signal |
|---|---|---|
| `claude` | `claude -p` headless in the job's worktree (or a subagent inside this session) | `<job>_last.md` non-empty |
| `codex` | `codex exec`, prompt on stdin, `-o <job>_last.md` | `<job>_last.md` non-empty |
| `antigravity` | worktree + `.agent/TASK.md` + workspace rule, opened with `antigravity-ide -n` | `<worktree>/.agent/DONE.md` exists |
| `gemini` | `gemini -y -p` headless (fallback when no one can press start in Antigravity) | `<job>_last.md` non-empty |

## Run them together

```powershell
& "$HOME\.claude\skills\trident-engines\scripts\trident.ps1" -Repo D:\work\myapp -Jobs D:\work\jobs\0114.json
```

`jobs.json`:
```json
[
  {"name": "ui-pass",   "engine": "codex",       "prompt": "D:/work/jobs/ui-pass_prompt.md"},
  {"name": "sound",     "engine": "claude",      "prompt": "D:/work/jobs/sound_prompt.md"},
  {"name": "map-audit", "engine": "antigravity", "prompt": "D:/work/jobs/map-audit_prompt.md"}
]
```

What it does: one worktree per job (`<repo>-wt-<name>`, branch `trident/<name>`) so no two engines write the same files,
starts every engine at once, waits for each done signal (timeout `-Hours`, default 8), prints a summary table. Merging
the branches back is the coordinator's call (see `trident-rules`: merge order). Start it with the shell tool's
`run_in_background` so a completion notice arrives.

## Prompt template (same file for every engine)

1. Where + what to read first: repo, project notes, the docs / skills that hold the how-to, earlier reports.
2. The owner's words **verbatim** (their language) + the standing rules that apply.
3. Numbered steps; what to keep behind an "old" switch so before / after can be compared.
4. Deliverables with exact paths: a film / sheet (size limit, labels in the owner's language) + `<job>.md` in plain words:
   what was done, numbers, what looks wrong, **what was not checked**.
5. Git rules: exact paths only, never `git add -A`, own hunks only, commit trailer naming the engine, no force push.
6. Shared-machine rules: take `.locks/gpu.lock` before builds / renders (`trident-rules/scripts/lock.ps1`), fewer parallel build actions
   on low memory, never kill processes you did not start.

## Codex specifics

- The Windows Codex app ships its own CLI and its version folder changes on every self-update - never hard-code it; the
  scripts look up the newest `OpenAI.Codex_*` folder each try (or use `codex` from PATH).
- Probe before a big launch: `"say OK" | codex exec -s read-only -C <repo> -` -> "usage limit ... try again at T" = wait.
- Small plans: three jobs started together burned a whole limit window in **6 minutes**; one job alone ran for hours.
  When the limit is small use `scripts/codex_queue.ps1` (one at a time, waits for a start time, retries after a pause).

## Antigravity specifics (honest limits)

Antigravity / Antigravity IDE have **no headless agent CLI** (`antigravity-ide` only opens folders: `-n` new window,
`-a` add folder, `-w` wait). So the runner writes the prompt to `.agent/TASK.md`, adds a workspace rule
`.agent/rules/worker.md` ("do TASK.md, finish by writing .agent/DONE.md"), and opens the worktree. Someone may need to
press start in Antigravity's Agent Manager - tell the owner. Unattended overnight runs: use engine `gemini` instead.
Check that your Antigravity version reads workspace rules from `.agent/rules/`.

## When a job stops

| Log says | Meaning | Do |
|---|---|---|
| `usage limit ... try again at T` | plan limit | wait until T, no substitute engine unless the owner says so; restart |
| `out of credits` | workspace credits gone | the owner refills; tell them |
| `access token could not be refreshed` / login page | logged out | the owner signs in again |
| `memory allocation failed`, exit 9 | out of RAM | rerun with a resume note, fewer parallel actions |

Restart with a **RESUME NOTE** appended once to the same prompt:

> An earlier run of this exact job stopped mid-way. Before anything, read `git log --since=<day>`, `git status` and this
> job's own logs / notes; keep what is committed, finish or redo uncommitted half-work, continue with the remaining steps.
> A lock file naming this job older than 15 min is your own stale lock - delete it.

## Report to the owner

Per finished job: the film / sheet first, then 3-6 plain lines: what changed, numbers, what is still wrong, what was not
checked, how to see the old version. Check the commit / file yourself - a worker's report is not proof.
