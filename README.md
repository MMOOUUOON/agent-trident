# agent-trident

**Run Claude Code, Codex CLI and Antigravity side by side on one repo - each in its own git worktree - without them
wrecking each other's work.** Claude Code plans and judges; the other engines do the long hands-on jobs.

**For you if** you already use two or more AI coding CLIs, have long jobs to run unattended (overnight, while away), and
want a small, readable set of skills and rules instead of a framework.

Born from months of running long unattended game-dev jobs (modelling, rigging, map fixes, UI, sound) on one shared
Windows machine. Everything here is plain Claude Code skills: Markdown + a few PowerShell scripts.

## What's inside

| Skill | What it does |
|---|---|
| [`trident-engines`](skills/trident-engines/SKILL.md) | Run `claude -p`, `codex exec` and Antigravity (Gemini CLI fallback) **concurrently**, one worktree + branch per job, shared prompt template, done signals, usage-limit / resume handling, summary. Scripts: `trident.ps1` (parallel), `codex_queue.ps1` (one-at-a-time for small limits). |
| [`trident-rules`](skills/trident-rules/SKILL.md) | The ten rules for many workers on one machine + one repo: worktrees, one writer per file set, locks, exact-path staging, merge order, honest reports, asking rarely. Script: `lock.ps1`. |
| [`character-rig-pipeline`](skills/character-rig-pipeline/SKILL.md) | AI-generated character mesh -> one seamless skin -> rigged on your existing skeleton -> centimetre FBX -> its own clips, with measured checks. |

## Install

**With the skills.sh CLI** (works with Claude Code and other agents that read `SKILL.md`):

```bash
npx skills add MMOOUUOON/agent-trident                      # all three skills, into the current project
npx skills add MMOOUUOON/agent-trident -g                   # available across all projects
npx skills add MMOOUUOON/agent-trident --skill trident-rules -a claude-code   # one skill, one agent
```

Run `npx skills --help` for the current options.

**Or copy manually** - the folders under `skills/` go into `~/.claude/skills/` (all projects) or
`<project>/.claude/skills/` (one project):

```powershell
git clone https://github.com/MMOOUUOON/agent-trident
Copy-Item agent-trident\skills\* "$HOME\.claude\skills\" -Recurse
```

```bash
git clone https://github.com/MMOOUUOON/agent-trident
cp -r agent-trident/skills/* ~/.claude/skills/
```

Claude Code picks them up by their descriptions; or call one directly, e.g. `/trident-engines`.
The skill text works anywhere; the bundled scripts are PowerShell (see Requirements).

## Quick start (about 30 seconds)

1. Install (above). Write one prompt file per job (template in `trident-engines`).
2. List the jobs:
   ```json
   [
     {"name": "ui-pass",   "engine": "codex",       "prompt": "jobs/ui-pass_prompt.md"},
     {"name": "sound",     "engine": "claude",      "prompt": "jobs/sound_prompt.md"},
     {"name": "map-audit", "engine": "antigravity", "prompt": "jobs/map-audit_prompt.md"}
   ]
   ```
3. Run: `& "$HOME\.claude\skills\trident-engines\scripts\trident.ps1" -Repo <project> -Jobs jobs\today.json`
4. Merge the `trident/<name>` branches back one at a time (rule 7).

## The rules (short)

1. Worktree per engine. 2. One writer per file set. 3. Lock shared hardware (stale after 15 min). 4. Stage exact paths -
never `git add -A`. 5. Own hunks only. 6. Never force-push. 7. Merge one branch at a time, build + test after each.
8. Never kill what you did not start. 9. A report is not proof; always say what was not checked. 10. Ask the owner
rarely, in one bundle.

## Requirements

- Windows + PowerShell 7 for the bundled scripts (only run on Windows so far), git 2.20+ (worktrees).
- Any of: [Claude Code](https://claude.com/claude-code) (`claude`), [Codex CLI](https://github.com/openai/codex) (`codex`,
  or the Windows Codex app, whose bundled CLI is found automatically), Google Antigravity (`antigravity-ide`),
  [Gemini CLI](https://github.com/google-gemini/gemini-cli) (`gemini`).

## Limits / not tested

- **Antigravity has no headless agent CLI.** The runner hands off through `.agent/TASK.md` + a workspace rule and waits for
  `.agent/DONE.md`; someone may have to press start in the Agent Manager. For unattended runs use engine `gemini`.
- `trident.ps1` engines `claude`, `gemini` and `antigravity` and the worktree merge flow are written from the CLIs' docs
  and have **not** been run end to end yet; `codex` and `codex_queue.ps1` come from real overnight use. `lock.ps1 -SelfTest`
  checks the lock logic.
- `claude -p` defaults to `--permission-mode acceptEdits`; give it more (`-ClaudeArgs`) only if you trust the job.
- Small usage plans: three jobs at once can burn a limit window in minutes - use `codex_queue.ps1`.

## 한국어 요약

**agent-trident**: 클로드 코드가 지휘하고 코덱스, 안티그래비티, 헤드리스 클로드가 각자 다른 깃 작업 폴더(worktree)에서
동시에 일하게 하는 스킬 묶음입니다. 서로 작업을 망가뜨리지 않는 규칙 10개(작업 폴더 분리, 같은 파일은 한 명만, 장비 잠금,
`git add -A` 금지, 강제 푸시 금지, 하나씩 합치기, "확인 못 한 것"까지 보고 등)와 AI로 만든 캐릭터를 리깅하는 과정이
들어 있습니다. `skills/` 폴더를 `~/.claude/skills/`에 복사해서 쓰면 됩니다. 안티그래비티는 명령줄로 혼자 돌릴 수 없어서
작업 파일을 넘겨주는 방식이며, 시작 버튼을 사람이 눌러야 할 수 있습니다.

## License

MIT - see [LICENSE](LICENSE).
