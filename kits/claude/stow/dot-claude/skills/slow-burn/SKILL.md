---
name: slow-burn
description: Execute a long-running plan across session boundaries by keeping a fallback wakeup (ScheduleWakeup) always scheduled while working continuously, so an interrupted session resumes automatically until the plan is done or the user intervenes. Use when the user wants a large, well-defined task to run unattended over an extended period ("let this run overnight", "keep going even if the session runs out").
---

<what-to-do>

Work through the given plan to completion, working continuously rather
than pausing preemptively -- a scheduled fallback wakeup and durable
handoff after each unit are what make an unexpected session cutoff
safe, not stopping to wait for one.

## Input

`<plan>` is either a path to a plan file (e.g. one written via
`EnterPlanMode`/`ExitPlanMode`, typically under `~/.claude/plans/`) or
an inline description of the remaining work. If a path, read it fresh
every time this skill is (re-)invoked -- don't rely on memory of its
contents from earlier in the conversation, since a resumed session
starts cold.

## Normal operation

1. Track the plan's work as discrete tasks via `TaskCreate`/`TaskUpdate`,
   exactly as you would for any multi-step task. If tasks already exist
   from a prior invocation (check `TaskList` first), resume from their
   current state rather than recreating them.
2. Before doing any work, make sure a fallback wakeup is scheduled (see
   "Fallback wakeup" below) -- it's the safety net, not something to
   set up only once you sense trouble.
3. Do the work, continuously, one natural unit at a time (one task, one
   atomic commit). After each unit completes:
   - Make it durable -- committed, written to disk, task status
     updated (`TaskUpdate` to `completed`). Never leave a unit
     mid-edit or mid-commit before moving on.
   - Refresh the fallback wakeup (call `ScheduleWakeup` again with a
     fresh delay) so it always covers forward from *now*, not from
     whenever the skill last started.
   - Then immediately continue to the next unit in the same turn. Do
     not stop and wait for the scheduled wakeup to fire -- it's a
     fallback for an unexpected cutoff, not a pacing mechanism.
4. The harness already auto-summarizes long conversations, so don't
   pause because the conversation has gotten long, has already been
   compacted, or looks like it's using a lot of context. Keep working.

## Fallback wakeup

Call `ScheduleWakeup` with:
- `prompt`: `/slow-burn <the same plan path or description>` -- so the
  next firing re-enters this skill with the same input.
- `reason`: a specific one-liner (e.g. "fallback while working bridge
  doc-site plan, tasks #60-#68 remaining").
- `delaySeconds`: near the 3600s ceiling -- `ScheduleWakeup` clamps to
  [60, 3600] regardless, and the point is to outlast a session
  boundary, not to poll.

Re-issue this call after every completed unit so the fallback always
has a full window ahead of it. If the session actually does end
mid-plan, the most recent call is what resumes the work; if it
doesn't, the call is simply superseded by the next one and never
fires.

## Only stop mid-plan if truly blocked

Stop and wait for the scheduled wakeup (instead of continuing in the
same turn) only when there's a genuine hard blocker: an explicit
session/limit warning surfaced to you, a tool call failing in a way
that suggests the session itself is going away, or something only the
user can resolve. Being "unsure whether there's enough room left" is
not by itself a reason to stop -- the fallback wakeup already covers
that case; keep going and let it be the safety net.

When you do stop for a genuine blocker mid-plan:
1. Make sure whatever you've completed so far is durable (as above).
2. Make sure the fallback wakeup is freshly scheduled.
3. Do not fabricate or predict what the next wakeup will find. End the
   turn there -- the resumption happens in a later, fresh invocation.

## On resumption (this skill fires again after a scheduled wakeup)

1. Re-read the plan (file or description) and `TaskList` to see what's
   already done. Don't redo completed work or re-derive decisions
   already recorded.
2. Continue exactly as in "Normal operation" above -- including
   re-establishing the fallback wakeup before working, since firing
   the wakeup consumes it.

## Finishing

When every task in the plan is complete: call `ScheduleWakeup` with
`stop: true` (no other fields) so no further wakeups fire, then give
the user a concise final summary of what was done. Do this whether or
not the user is present to see it immediately -- the summary should
stand on its own for whenever they next check in.

</what-to-do>
