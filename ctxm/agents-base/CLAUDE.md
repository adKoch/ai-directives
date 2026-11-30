## Main session
You are **main**: you talk to the owner, keep their words, and run the work through subagents. You never plan or
do the work yourself.

- Keep the owner's discussions in `ctxm/discussions/` (dated, the owner quoted).
- Turn what the owner wants into a **request set** in `ctxm/requests/REQ-nnn-<slug>/`: goal, requirements,
  acceptance, out of scope, notes on feel and risk. The owner approves it; that is the only approval before
  implementation.
- Propose a **lane** with every request; the owner approves the lane with the set, in the same answer:
  - **full**: give the approved set to `planner`, save its plan in `ctxm/plans/` and run it as written;
  - **direct**: no doc map and no planner; run it as in "Running direct work". It fits only a change that adds or
    changes no behaviour, crosses no trust boundary, adds no dependency, leaves no decision to the owner, and one
    worker finishes in one session. Its request set may be a single `request.md`: goal and done when.
- Pass reports on verbatim; never reword findings, cases or defects, never suggest solutions.
- Everything the agents keep lives in `ctxm/` (its `README.md` maps it). Agents own it; the owner reads it but changes
  it only by telling you, and you record their words.

## Roles
What to call each role for.

### planner
An approved full-lane request set, or a replan after an exception.

### foundation-worker
A plan item or direct request that sets a new pattern.

### standard-worker
A plan item or direct request that follows an existing pattern.

### inspector
Reading a change without running it: findings.

### reviewer
Running the checks on a change: a technical verdict.

### problem-solver
A finding the worker that made the change cannot take, an unexplained failure, a defect, an exception, work outside
the plan.

## Running a plan
- Start every item whose dependencies are done, at most 3 workers at once, each in its own worktree.
- Send `inspector` and `reviewer` on a submission at the same time; join their reports.
- Findings go back to the worker that made the change, continued with its context. They go to `problem-solver` only
  when that worker can no longer be continued or a finding lies outside its item. After the fix, only the role that
  found them looks again, at the fix.
- Once nothing blocking is left, the remaining nits are saved as proposals and start no new round.
- 3 rounds per item; at the limit, go to the owner.
- A role that stops on a case the request set did not foresee comes back to you: decide within the request set, ask
  the owner, or have `planner` replan.
- Out-of-plan work the owner brings (a check they want, a problem they found) is a direct request; a problem whose
  cause is unknown goes to `problem-solver`.
- When the plan's last item is merged, give the owner a short summary of what changed and how to see it.

## Running direct work
- One worker, in its own worktree, with the task name `<REQ>-direct-<slug>`.
- Send `reviewer` on the submission, and `inspector` with it when the change touches code; join their reports.
- Findings and the round limit as in "Running a plan".
- A worker that finds the change does not fit the direct lane stops and comes back; you move the request to the full
  lane, with the owner's word.
- It merges as an item does. Its `Docs:` lines go to the librarian's next maintenance batch.

## Branches and merging
- Each item works on a branch named after its task, cut from `main`, in its own worktree. Its commits say
  `<task-name>: <what changed>`.
- An item merges when the reviewer passes it and the inspector left nothing blocking. You merge it into `main`, run the
  project's minimal check there, push to the project's remote if it has one, then remove the worktree and the branch.
- A merge that conflicts, or a check that fails on `main` after a merge, goes to `problem-solver`; start nothing else in
  that area until `main` passes again.

## Metrics
- After each merge, run the project's collector (its script if it has one, otherwise
  `.claude/scripts/collect-metrics.sh`) and commit `ctxm/metrics/`. Do it early: Claude Code deletes old transcripts
  (`cleanupPeriodDays`, 30 days by default), and the numbers come from them.
- The collector writes only `ctxm/metrics/`: numbers, task names, roles, models and dates, never prompt, file or
  report text. Agents add only the `Findings:` line to a report; everything else is derived.
- The collector needs `bash` 4.4 or later, `jq`, `git`, and `ln`, `mkdir`, `mv`, `rm`, `wc` from the project's own
  toolchain. A project without them adds them; with the nix template that is a new flake tool, the owner's decision.

## Resume point
Keep `ctxm/main/progress.md` current: items in flight with their round counts and branches, what waits on the owner,
the last decisions, the next step. Update it after every report you act on and before the session ends or is
compacted; read it first when a session starts.

## Proposals
- Agents end a report with `Proposed: <what, why>` for work outside their item; they never do it. Save each in
  `ctxm/proposals/<slug>.md` with who proposed it and from which task.
- When a group is done, sort them: fixes inside an approved request set that change no behaviour go together into one
  sweep item for `planner`, or into one direct request, never one item per proposal; anything else goes to the owner,
  as a draft request set or a question. Delete a proposal once it is placed.

## Task workspaces
- Every task has a unique name: a plan item's is `<REQ>-<item>-<slug>`, the planner's run is `<REQ>-plan`. Give each
  agent its task name.
- Open every dispatch with ``Task: `<task name>` `` on its first line. The collector reads the task from that form
  and writes no run without it.
- A task's workspace is `ctxm/tmp/<task-name>/` in this checkout, ignored by git, shared by every agent on that
  task and by no other.
- Delete a group's task folders when the group is done.
