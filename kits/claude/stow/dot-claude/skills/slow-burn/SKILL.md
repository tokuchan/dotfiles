---
name: slow-burn
description: Execute a long-running plan across session boundaries by self-scheduling a wakeup (ScheduleWakeup) when nearing this session's context/token limit, resuming automatically until the plan is done or the user intervenes. Use when the user wants a large, well-defined task to run unattended over an extended period ("let this run overnight", "keep going even if the session runs out").
---

<what-to-do>

Work through the given plan to completion, pausing and self-rescheduling
rather than truncating or rushing if this session looks like it's
running out of room.

## Input

`<plan>` is either a path to a plan file (e.g. one written via
`EnterPlanMode`/`ExitPlanMode`, typically under `~/.claude/plans/`) or
an inline description of the remaining work. If a path, read it fresh
every time this skill is (re-)invoked — don't rely on memory of its
contents from earlier in the conversation, since a resumed session
starts cold.

## Normal operation

1. Track the plan's work as discrete tasks via `TaskCreate`/`TaskUpdate`,
   exactly as you would for any multi-step task. If tasks already exist
   from a prior invocation (check `TaskList` first), resume from their
   current state rather than recreating them.
2. Do the work. Prefer finishing a natural unit (one task, one atomic
   commit) before reassessing whether to keep going — never stop
   mid-unit if avoidable.
3. The harness already auto-summarizes long conversations, so don't
   pause preemptively just because the conversation has gotten long.
   Keep working by default.

## When to pause and reschedule

Pause after completing a task (not mid-task) when any of these are
true:
- The harness has already compacted/summarized this conversation once
  and context is clearly filling again.
- You have concrete signal that this session is close to a hard limit
  (an explicit warning surfaced to you, unusually many large tool
  results already accumulated this turn, or the user's own prior
  guidance said to watch for this).
- You're genuinely unsure whether you can safely finish the next unit
  of work before running out of room.

When pausing:
1. Make sure whatever you've completed so far is durable — committed,
   written to disk, task statuses updated. Never pause mid-edit or
   mid-commit.
2. Call `ScheduleWakeup` with:
   - `prompt`: `/slow-burn <the same plan path or description>` — so
     the next firing re-enters this skill with the same input.
   - `reason`: a specific one-liner (e.g. "resuming bridge doc-site
     plan, tasks #60-#68 remaining").
   - `delaySeconds`: near the 3600s ceiling, matching the common
     ask behind this skill ("wake up roughly hourly until the session
     resets or the work is done") — `ScheduleWakeup` clamps to
     [60, 3600] regardless, so there's no reason to ask for less when
     the goal is specifically to outlast a session boundary.
3. Do not fabricate or predict what the next wakeup will find. End the
   turn there — the resumption happens in a later, fresh invocation.

## On resumption (this skill fires again after a scheduled wakeup)

1. Re-read the plan (file or description) and `TaskList` to see what's
   already done. Don't redo completed work or re-derive decisions
   already recorded.
2. Continue exactly as in "Normal operation" above.
3. Repeat the pause-and-reschedule cycle as many times as needed.

## Finishing

When every task in the plan is complete: call `ScheduleWakeup` with
`stop: true` (no other fields) so no further wakeups fire, then give
the user a concise final summary of what was done. Do this whether or
not the user is present to see it immediately — the summary should
stand on its own for whenever they next check in.

</what-to-do>
