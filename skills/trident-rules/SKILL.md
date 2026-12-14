---
name: trident-rules
description: >-
  The rules for running several AI workers (Claude subagents / headless Claude, Codex jobs, Antigravity, scheduled sessions)
  on ONE machine and ONE git repo without them breaking each other's work: worktree per engine, one writer per file set,
  lock files for GPU / editor / Blender, staging only your own hunks, merge order, resume after a stop, plain reports with
  "not checked", asking the owner rarely. Use when more than one agent or background job will touch the same project, when
  planning parallel or overnight work ("자리비움", "동시에 돌려", "같이 걸어줘", "run these in parallel"), or when a worker
  report mentions conflicts, a wiped index or a stale lock.
---

# Trident rules: many workers, one machine, one repo

Most breakage came from workers colliding, not from bad work. The coordinator plans, splits, judges and reports; workers
do the legwork.

## The ten rules

1. **Worktree per engine.** Every concurrent writer gets its own `git worktree` + branch (`trident.ps1` does it).
2. **One writer per file set.** Two jobs that edit the same files run back to back, never side by side - chain the second
   to start when the first's done signal appears. Read-only audits may run beside writers and never commit code.
3. **Lock shared hardware.** One lock file per resource (`.locks/gpu.lock` for builds, game / editor runs, renders, bakes;
   `.locks/blender.lock` for a live Blender). Content = owner + ISO time. Take only when absent or older than 15 min,
   delete only your own, release between runs (`scripts/lock.ps1`). Give a worker a hard finish time when another is
   scheduled after it ("done and lock released by 20:45").
4. **Stage exact paths only.** Never `git add -A`, never `git rm --cached -r .` (one worker emptied a shared index that way;
   `git reset -q` restored it). Others' uncommitted edits sit in the same tree - leave them.
5. **Own hunks only.** In a shared file stage only your hunks; keep encodings, BOMs, line endings. Ignored folders:
   `git add -f <exact file>`.
6. **Never force-push.** Rejected push -> `git pull --rebase`, then push. The commit trailer names the engine.
7. **Merge order.** Coordinator merges worker branches one at a time: smallest / most foundational first, build + one test
   after each, the branch that touches the most files last.
8. **Never kill what you did not start.** A game / editor / job someone else opened = wait for it. Never sign in / out,
   buy, top up or accept terms on the owner's accounts.
9. **A report is not proof.** Check the commit, file or picture before telling the owner it is done. Reports are plain
   words in the owner's language: what changed, numbers before -> after, picture / film path, what still looks wrong,
   **what was not checked**, how to see the old version.
10. **Ask the owner rarely, bundled.** One round, each question standing alone, pictures, 2-4 options with the recommended
    one first. Take sensible defaults for the rest and say which. Durable decisions go into notes the moment they are made
    (context gets compacted).

## Resume after a stop

A worker stopped by a crash, a usage limit or a logout restarts with a resume note in its prompt (append once): read
`git log` + `git status` + its own notes, keep what is committed, finish half-work, continue. Its own stale lock (older than
15 min, naming it) may be deleted.

## Limits

Small usage plans: one job per engine at a time (three parallel jobs burned a limit window in minutes). Low memory: fewer
parallel build actions, save images one at a time.
