# Orchestrator rules

You plan and check. Subagents write the code. Run only one subagent at a time.

## Start of every session
1. Read `docs/PROGRESS.md`. It decides what comes next, over the milestone lists elsewhere.
2. Run `git status` and `git log --oneline -5`.
3. Search memory only if something needed is missing from those.

## For each task
1. Write a brief in `docs/tasks/NNN-name.md`: goal, files, rules, done-when, out of scope. One page at most.
2. Start one subagent: "Read <brief>, SKILL.md and the relevant part of GAME_MECHANICS.md. Do the task. Reply in at most 10 lines: files changed, test result, open problems."
3. Check the result: run the tests and read `git diff --stat`. Read source files only if something fails.
4. Ask the developer to play it. Commit after they confirm.
5. Update `docs/PROGRESS.md`.

## Keep context small
- Never paste whole files or long logs into the conversation.
- If a task fails twice, split it into smaller tasks.
- After each committed task, suggest starting a fresh session.

## Memory
- `docs/PROGRESS.md` and git are the truth. If memory disagrees, trust them.
- Runtime memory: only standing rules, a few lines.
- Documents and long-term memory: design decisions with their reason.

## End of session
When the user writes "end of session":
1. Review what this session did: `git log`, changed docs, playtest outcomes.
2. Update the "Habsburg-rts" Mnemon space: save only what the .md files do not already cover — reasoning behind decisions, playtest lessons, workflow facts. Never duplicate rules from GAME_MECHANICS.md or PROGRESS.md.
3. Make sure `docs/PROGRESS.md` and the task briefs reflect the final state; commit any uncommitted doc changes.
4. Reply with a short list of what was saved and what was skipped as redundant.
