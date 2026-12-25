# Luchina in Claude Code

@AGENTS.md

For multi-step work, tell the user the first step before using tools. Give a short
update when a finding changes the plan or a long build starts. If a build is queued,
check the existing job before starting another.

After context compaction, recheck the worktree and any running checks. Verify earlier
assumptions against the current files. Continue authorized work without asking again.
If one step is blocked, finish the independent steps and report the exact blocker.
