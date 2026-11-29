## Plan format
With releases there is one plan per release instead, `ctxm/plans/v<x.y>.md`: every request set the owner assigns to
the release. A set approved later joins it as further milestones; replan only what has not started. Each group is a
milestone and ends in the release-tester's milestone test:

```
## Milestone 1: <demoable outcome> (<n> work items)   test: T-1
Demo: <what the owner will see, as a short list>
1A foundation-worker     <what, why>              split: pattern   scope: <paths>
1B standard-worker       <what, why>, per 1A's extension note   split: parallel   after: 1A   scope: <paths>
1C inspector ∥ reviewer  on 1A, 1B                caselist: yes
T-1 release-tester       requirements <ids> (+ cases from 1C)
```

The last step of every plan is `final test`, then the RC.

## Item headings
Write each item's heading as ``**<id> <role>: <title>** (task `<task name>`)``: the roll-ups read an item's task name
only there, so a task named elsewhere (a dependency, a done list) is no item.

## Groups
With releases, a group is done when its milestone test passes. No other verification is planned between items.

## Caselists
Ask the inspector for one (`caselist: yes`) when an item is complex, or its area had defects or repeated failures.

## Task names
In a release plan the planner's run is `v<x.y>-plan`; items keep `<REQ>-<item>-<slug>`, the release-tester's runs are
`v<x.y>-T-<n>` and `v<x.y>-final`.
