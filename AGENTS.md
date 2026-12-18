# Euler planning — agent and contributor guide

Read this first, then `docs/CONTEXT.md` (what Euler is and every decision so far) and `docs/ROADMAP.md` (what comes next).

## What this repository is

A static Elm web app that ties together Cardano's **Euler** era work (about 95% post-quantum):

- **Book of work:** every task, by workstream, team and 2027 window.
- **Heat map:** workstreams × windows × thirteen owning teams, with click-through to teams and workstreams.
- **Plan and design:** the 2027 timeline, testnet release train, key-migration design, decisions and CIPs.
- **Budget:** BlockPQR's budget proposals and the work each line item delivers. Hidden until published: `site/data/proposal.json` is gitignored, and the page and tab appear only when it is present.
- **Strategy 2030:** each relevant objective and KPI in the Cardano 2030 Strategic Framework mapped to the workstreams and plan items behind it.

Later it gains DRep and community comments (CIP-30 signatures), a data store, GitHub integration and progress tracking. Keep to static pages until that work is explicitly started.

## Layout

```
site/index.html, site/style.css   page shell and the only stylesheet
site/data/*.json                  ALL planning data — the source of truth
src/Main.elm                      app, routing, data loading
src/Data.elm                      types, JSON decoders, lookups
src/Route.elm                     hash routes (#/heatmap, #/team/ledger, #/workstream/WS21/2)
src/View.elm                      shared view helpers
src/Page/*.elm                    one module per page
scripts/validate-data.py          referential-integrity check for site/data
scripts/schedule-plan.py          recompute plan.json months, float and critical path
scripts/import-pq-plan.mjs        one-off import from the original HTML pages (history only)
docs/                             context, roadmap, architecture, data model, CIP revisions
```

## Commands

Run everything through the Nix dev shell (`nix develop`, or direnv with `use flake`).

- `just dev`: live-reloading server on http://localhost:8000 (compiles to `site/main.js`, which is gitignored)
- `just validate`: check that every task, workstream, team and release referenced in `site/data` exists
- `just build` / `nix build`: production build into `./result` (`index.html`, `main.js`, `style.css`, `data/`)
- `just fmt`: treefmt (elm-format and alejandra)
- `just elm-deps`: after changing `elm.json`, regenerate `elm-packages.nix` and `registry.dat`

Before committing: `just validate`, `elm make src/Main.elm --output=/dev/null` and `just fmt` must all pass.

## Editing data

- Change the JSON in `site/data/`, not the original HTML pages it was imported from.
- IDs are stable and referenced across files: workstreams `WS01`–`WS24`, tasks (`PQ-001`, `1.11`, `E.15`, `D.02`, `F.06`, `I.01`, `A.01`), teams (`ledger`, `consensus`, `network`, `research`, `plutus`, `node-cli`, `data-services`, `formal-specs`, `wallets`, `hydra`, `ecosystem`), releases `R1`–`R9`, plan items (`KESINT`, `CODE`, …).
- Task `window` is 0–4 (Q1–Q4 2027, then 2028+). Plan months are offsets from 1 January 2027 (9 = end of September).
- `plan.json` start and end months are computed from durations and dependencies. If you change durations or dependencies, run `python3 scripts/schedule-plan.py` and update the `window` of affected tasks.
- See `docs/data-model.md` for every file's fields.

## Conventions

- Repository layout follows the bare-repo worktree setup: `euler-planning/.bare`, `euler-planning/master`, and one sibling worktree per feature branch. Before creating a numbered feature branch, run `git worktree list` and `git branch -a` and take the next unused number. After `git worktree add`, run `git worktree list` and check the path is a sibling of `master`.
- Elm: no `exposing (..)` collisions with `Basics` (qualify `Basics.max` and `Basics.min` where `Html.Attributes` is open). Run `elm-format`.
- Copy is plain and specific: dates, numbers, IDs. Planning data is a planning basis, not an official Cardano commitment; keep that caveat visible.
- Don't add secrets, tokens or private documents (for example the engagement letter) to this repository. Unpublished material (proposal drafts, office documents, other teams' internal plans) stays out of the repository.
- Before the first push or deploy, work through "Scrub unpublished material" in `docs/ROADMAP.md`. Don't push while it's open.
- Name no company other than BlockPQR, Serokell (Consensus) and Midgard Labs (Plutus), who agreed to be named. Refer to other organisations by team (Network team, Research team, performance team, Mithril team, ecosystem partners). Never commit source documents or quote unpublished material from them into tracked files.
