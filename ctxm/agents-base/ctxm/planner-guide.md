# Planner guide

## Plan format
Saved by main as `ctxm/plans/REQ-nnn.md`, one plan per request set. Groups of items; a group is done when its items
are merged.

```
## Group A: <demoable outcome> (<n> work items)
A1 foundation-worker     <what, why>              split: pattern   scope: <paths>
A2 inspector ∥ reviewer  on A1
A3 standard-worker       <what, why>, per A1's extension note   after: A1   scope: <paths>
A4 inspector ∥ reviewer  on A3
```

Each work item: id, role, what and why (never how), scope, `after:` dependencies, done when. An item that is split
off another carries `split: <reason>` (see Size). Each group's heading states its number of work items: the lines
that take a worker slot, a worker's or a fix item's for `problem-solver`; inspector, reviewer, tester, main and
planner lines are not work items.

Write each item's heading as ``**<id> <role>: <title>** (task `<task name>`)``: the roll-ups read an item's task name
only there, so a task named elsewhere (a dependency, a done list) is no item.

## Choosing the role
- `foundation-worker` when the item sets a pattern others will follow, or nothing similar exists.
- `standard-worker` when an existing pattern or extension note covers it.
- Never plan `problem-solver` up front; main sends it when something goes wrong.

## Parallelism
- At most 3 work items at once.
- Scopes of concurrent items never overlap, except shared docs, where a merge keeps both sides.
- Order follows real dependencies only: start everything that does not need another item's result.

## Groups
A group is one outcome the owner could see demoed. Order groups so each one shows something. A group with more than
6 work items says why in one line under its heading.

## Skipping stages
- A trivial change may skip the inspector; the project's domain sections say what counts as trivial.
- Never skip the reviewer.

## Size
An item is one coherent change: one worker session finishes it and one inspector can read its diff in one sitting.
Start from one item per group, across every part of the project its work touches.

Split only for a named reason, written on the item as `split: <reason>`, one of:
- `parallel`: a worker slot would stand idle and the scopes do not overlap; never more pieces than workers.
- `size`: the work would not fit one worker session or one review.
- `risk`: the piece is `boundary: yes` or a dependency change, so its extra checks fall on it alone.
- `pattern`: a foundation item the rest follow.

Touching several modules, crates, components or the docs is not a reason: the item names each part.

A change too small to review alone (text, nits, a tidy-up, a follow-up) rides with the item that touches the same
files, or with the group's sweep item. A group may end with one sweep item: its small findings and the proposals
placed in the group that change no behaviour. Never one item per proposal.

A replan widens an unstarted item before it adds one; an added item carries `split:` too.

## Stop and ask
Return a question instead of a plan when the request set is ambiguous, requirements conflict, or a choice would be
expensive to reverse.

## Task names
Every item gets a unique task name, `<REQ>-<item>-<slug>` (e.g. `REQ-004-A1-stack-split`), used for its branch and
its workspace. A replan keeps the names of items already started and never reuses a name.
