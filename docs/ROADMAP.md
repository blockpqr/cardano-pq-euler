# Roadmap

## Now: static planning site (done)

- [x] Book of work, heat map with click-through to teams and workstreams, proposal mapping, plan and release train, design and decisions.
- [x] All data in `site/data/*.json`, validated by `just validate`.
- [x] Nix build and dev shell; bare-repo worktree layout.

## Next: review before sharing

- [ ] Confirm each core engineering entity's PQ scope (`site/data/teams.json` marks them "to confirm").
- [ ] Team leads review durations; recompute `plan.json` and task windows.
- [x] Propose the #1346, #1347, #1348 and CIP-0175 changes (16 December 2026: adamrusch/CIPs#6 merged, #7 and #8 open, cardano-foundation/CIPs#1373 open).
- [ ] Comment on #1371; follow #7, #8 and #1373 through review; Adam switches #1346 to companion wording (see `docs/cip-revisions.md`, Next steps).
- [ ] **Scrub unpublished material before the first push or deploy.** Moving the sources out of the repository didn't remove what was already summarised from them into tracked files. Reviewed by Samuel on 16 December 2026: the delivery plan and workbook tasks, the proposal mapping and the rest are cleared to publish; local paths, co-author chat content and unannounced staffing were removed from the files and from history. Still open: the research programme items (first bullet), waiting on the Research team.
  - The research programme's internal plan: the codename and Feb–May 2027 dates in `docs/CONTEXT.md` (People and organisations), the `research SE-1`…`SE-6` refs in `site/data/plan.json`, the `ioWorkPackage` tags and `minPQ` flags in `site/data/workstreams.json` (shown as badges on workstream pages), and the work-package mentions in the WS19 and WS20 descriptions.
  - The delivery plan and programme workbook: the `PQ-xxx` and `0.01`…`5.11` task IDs, titles and evidence in `site/data/tasks.json`, plus `sourceOwner`. They make up most of the book of work; if those documents aren't public, reword the tasks as Euler-plan tasks and drop the source IDs.
  - The final proposal: the amount, term and payment terms are now out of the site and tracked docs and history was rewritten without them. The line items remain in `site/data/proposal.json` and the Proposal page, `docs/CONTEXT.md` (Proposal), and the budget table in `docs/architecture.md`, which follows the earlier draft. Hold back until the proposal is published.
  - The DRep brief and anything else from the office documents that has been paraphrased into the docs.
  - Check: `git grep -n -i -E "SE-[0-9]|WP[0-9]|MinPQ|Cascading|sourceOwner"` and read the Proposal page. If anything is removed, rewrite history before pushing (there is no remote yet, so it's still safe).
- [ ] Add a remote (GitHub) and turn on Pages (Settings → Pages → Source: GitHub Actions). `.github/workflows/pages.yml` validates and builds every push and pull request and deploys `master` to GitHub Pages. The template's NixOS module (nginx serving `result/`) remains an alternative.

## Then: community feedback

- Comments on any task, workstream or proposal line item.
- **DReps sign with CIP-30** wallets; the signature ties the comment to their DRep credential and voting stake. Non-DReps can comment too, without a stake association.
- Needs a data store and a small API. Keep the static site as the read path; add comment endpoints alongside.
- Design notes to settle: what exactly is signed (message format, domain separation, replay protection), how a DRep credential is resolved from the signing key, moderation, and export of feedback for the proposal record.

## After the proposal passes: progress tracking

- Per-task status (not started, in progress, done) and links to PRs and issues.
- GitHub integration: map tasks to issues and PRs in cardano-ledger, ouroboros-consensus, cardano-base, cardano-node, cardano-cli and cardano-db-sync, and pull status automatically.
- Testnet release log: what each node release put on testnet, with evidence.
- Quarterly reports generated from the data (delivered, testable now, changed priorities, expenditure).
