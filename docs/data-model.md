# Data model

All files live in `site/data/`. The Elm types are in `src/Data.elm`. `just validate` checks every cross-reference.

| File | Holds | Key fields |
| --- | --- | --- |
| `meta.json` | Headline text and milestones for the overview | `summary`, `milestones[{label, month, key}]`, `later[]` |
| `teams.json` | The thirteen owning teams | `id`, `name`, `carriedBy`, `scope` |
| `windows.json` | Plan windows | `id` 0–4 (Q1–Q4 2027, 2028+), `label`, `range`, `summary` |
| `workstreams.json` | WS01–WS24 | `owners{teamId: "primary"\|"contributes"}`, `impact`, `ioWorkPackage`, `minPQ`, `addedInEulerPlan`, `description`, `cips[{pr, coverage}]`, `cipNote` |
| `tasks.json` | The book of work (209 tasks) | `id`, `workstream`, `window`, `title`, `evidence`, `source` (workbook, delivery-plan, euler-plan), `sourceOwner`, `team` (optional: owning team when it isn't the workstream's primary owner), `cips[]` |
| `plan.json` | Dependency plan: lanes and items | `items[{id, lane, label, durationMonths, dependsOn[], refs, tasks[], workstreams[], deferrable, laterWork, startMonth, endMonth, floatMonths, critical}]`, `codeCompleteTargetMonth` |
| `releases.json` | Testnet release train R1–R9 | `dueMonth`, `teams[]`, `tasks[]`, `status` (planned, later) |
| `keys.json` | How each key moves to PQ | `rows[{key, mechanism, how, state, atPqBump, release, tasks[]}]`, `stateMaps[]` |
| `cips.json` | CIP drafts and CIPs still needed | `drafts[{pr, planStatus, revisions[]}]`, `needed[]` |
| `decisions.json` | Decisions and open questions | `decisions[{id, decision, why}]`, `openQuestions[]` |
| `proposal.json` | BlockPQR's budget proposals and line items (Budget page); gitignored until published, optional at load | `parts[{lineItems[{id, title, whatHasToHappen, success, coverage, howEulerDeliversIt, notes, teams[], workstreams[], tasks[], releases[]}]}]` |
| `strategy.json` | Cardano 2030 strategy mapped to the work | `why[]`, `fitKey[[fit, label]]`, `objectives[{area, pillar, group, title, aim, fit (core, direct, enables, supports, later), euler, workstreams[], planItems[]}]`, `kpis[{metric, target, euler}]`, `notMapped[]` |

## Task IDs

- `PQ-001`…`PQ-074`: the PQ programme workbook.
- `0.01`…`5.11`: the delivery plan.
- `E.xx` Euler era, `D.xx` data services and API, `F.xx` formal specs, `N.xx` network, `I.xx` node integration, `A.xx` assurance: added in the Euler plan.

## Months

Month offsets count from 1 January 2027: 0 is the start of January and 9 is the end of September. A task's `window` is the quarter containing the midpoint of its plan item.

## Recomputing the plan

`startMonth`, `endMonth`, `floatMonths` and `critical` are derived by a forward and backward pass over `dependsOn` and `durationMonths`, with research items fixed to finish by month 3 and the VRF by month 6. Float is measured against the mainnet fork (`MAIN`). After changing durations or dependencies, run `python3 scripts/schedule-plan.py` (`--check` reports without writing), then update the `window` of affected tasks.
