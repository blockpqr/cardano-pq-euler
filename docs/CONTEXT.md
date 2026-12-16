# Euler planning context

Everything a new contributor or a new Claude session needs to continue. Last updated 2026-12-16.

## People and organisations

- **BlockPQR** carries Cardano core engineering for the ledger, API/CLI, formal specifications and verification. It also has a Hydra team. Founder: Leonard Hegarty. Samuel Leathers co-authors the post-quantum CIP drafts and leads this planning.
- The other core engineering work is carried by separate teams: developer experience, SRE and performance, Plutus, networking, consensus and Mithril. This repo names them only by team; their PQ scope is assumed in `site/data/teams.json` and still needs confirming with each of them.
- The **Research team** runs a parallel PQ programme (codename "Cascading Disruption"): exposure map and threat model (Feb 2027), emergency plan (Mar), decision (Apr), rehearsal (May); MinPQ design 2027 Q2 (EC-free VRF, PQ signatures for funds, PQ CC/DRep credentials), assessment Q3, activation Q4.

## The plan in one paragraph

All post-quantum work ships in a new ledger era, **Euler**, entered by a hard fork from Dijkstra. Scaffolding starts January 2027; R1 forks public testnet into Euler by end of March; KES/VRF research completes end of June; code is complete end of September; preprod rehearsal in October; mainnet fork November 2027. Each node release puts the next feature on public testnet (R1–R9). Legacy keys keep working; anyone who wants PQ protection moves voluntarily. Operators are forced only if governance changes parameters: retiring Ed25519 for governance roles, or swapping block production to PQ. That may happen quickly if an attack looks viable, or never.

## Why it matters: the 2030 strategy

The Cardano 2030 Strategic Framework (https://product.cardano.intersectmbo.org/vision/strategy-2030, approved by DReps on 19 January 2026) asks for "post-quantum–ready infrastructure"; objective I.2 is "Post-quantum readiness". The framing to use: without post-quantum safety, no industry will take Cardano seriously or build on it, so the strategy's adoption targets ($3B TVL, 27M transactions a month, 1M MAU) depend on Euler. `site/data/strategy.json` maps each relevant objective and KPI to workstreams, plan items and proposal line items; the throughput KPI (3× capacity) is a risk to watch because PQ witnesses are larger.

## Decisions (also in `site/data/decisions.json`)

1. Everything PQ is in Euler. Long research can be pushed to a later era only if it runs late; with KES/VRF done by June it isn't needed.
2. Research: signature and hash choices are Q1 decisions (ML-DSA, SLH-DSA, hybrid). Only KES and VRF are real research, due end of June. Integration builds against placeholder primitives from April; the real primitives drop in during July.
3. cardano-base holds the primitives **and verification** (`verifySigDSIGN`, the hybrid as one DSIGN instance). The ledger only calls it.
4. CDDL: algorithm-tagged byte strings with generous bounds, written once in Jan–Feb. Exact sizes live in cardano-base per algorithm; `maxTxSize`, `maxBlockBodySize` and `maxBlockHeaderSize` are protocol parameters set from benchmarks. Hashes (credentials, IDs) stay the same size.
5. **No PQ-specific certificate types.** Pool cold, pool voting, DRep and CC credentials become **authorized keys**: algorithm-tagged, any algorithm accepted for their role (decision 18), so holders choose their security and cost. Pools set a `cold_credential` (rotation with the pool ID kept) and a `vote_credential` (key or script, set only by the cold credential, immediate) by re-registration with new optional fields, or by the pool update certificate if CIP-0175 takes it (decision 17). Update-DRep sets the DRep's authorized key. Rotation is signed by the current key plus a new-key witness; no one-way rule. Lost keys stay lost; compromised keys are first-to-rotate-wins until the old algorithm is retired. Rotation also fixes the pool-sale problem (buyers stuck trusting the seller's cold key).
6. Ledger state maps: pool ID → {cold, vote}; DRep ID → authorized credential. Pool parameters hold one VRF key hash per block-production variant. Op certs are checked through the map; the issue counter is kept per pool ID. The certificate and map work is about 3 months (Feb–Apr) and on the critical path, because KES integration needs the map.
7. CC: hot keys via the existing hot-key certificate; key-hash cold credentials replaced by an Update Committee action; credential-manager scripts rotate keys in their datum.
8. Payment keys need no authorization: an ordinary transaction moves funds. Delegator stake keys have no continuity mechanism in Euler. Forced migration of both is #1347's (decision 16).
9. **Block-production variants, no PQ bump.** Each era carries one or two KES/VRF variants; Euler has classic and PQ. Pools register a VRF key for each, and a protocol parameter swaps every pool to PQ at once, at an epoch boundary. The next hard fork after the swap drops classic; if PQ is later found weak, a hard fork adds a replacement and the parameter swaps again. Not a protocol-version bump, because hard forks are sequential and the threat may never arrive. Consensus BLS (Peras/Leios) stays: its PQ replacement is out of scope. 2027 only meets a research deadline: the aggregation candidate comparison by the end of June. The certificate redesign and its security proof run past Euler's implementation window (research programme phase 4, 12–36+ months), so PQ certificates for Peras/Leios ship in the later era that implements #1347, under a later consensus CIP. Plutus BLS built-ins are untouched. Governance is the switch and can move fast if an attack looks viable. Consensus never handles more than two variants.
10. **Pulser filter:** at each stake snapshot, a pool or DRep is dropped from a distribution when it lacks an accepted key for it: retired cold-key algorithm (pool drops from everything), retired voting-key algorithm (SPO voting stake), no VRF key for the active variant (leader schedule), retired DRep algorithm (DRep voting stake). It counts again from the first snapshot after it registers an accepted key. Paused, not removed. #1346's 0.8 DRep threshold becomes a readiness check.
11. Wallets and exchanges need Euler-era support at the fork; PQ features can follow.
12. **Later work:** #1347 (retirement of legacy signatures, registration deadlines and permanent loss for pools and DReps that miss them, forced migration of payment and stake keys including the Stake Cutover, blocking legacy addresses from receiving funds, minimum notice periods) and #1348 (unclaimed property, needs a multi-asset treasury). The multi-asset treasury (CPS-23) is delayed.
13. Eleven owning teams: Ledger, Consensus, Network, Research, Plutus, Node & CLI, Data services, Formal specs, Wallets, Hydra, Ecosystem. BlockPQR's budget covers Ledger, Node & CLI, Data services and Formal specs. BlockPQR also has a Hydra team, outside the proposal budget. Who leads wallet migration with the vendors is to be confirmed. The Plutus team owns the PQ built-ins and cost models; the ledger integrates them and extends the Plutus script context (E.21).
14. **CIP-159 Part 2** (placeholder, may be dropped; accounts accept whitelisted native assets, with dynamic deposits) ships in Euler as a non-PQ follow-up that finishes the CIP-159 work: WS25, tasks E.20, F.13 and D.11, on testnet in R4. It is deferrable and must not displace PQ work. It was line item 4 of the draft proposal and isn't in the final one.
15. **Audit as we go**, no standalone independent audit: the formal spec is written alongside the implementation, conformance tests run on every node release from R2, a spec/implementation mismatch blocks the release, and a spec/implementation sign-off (F.09) closes it out before preprod. cardano-base primitives are checked against FIPS 204/205 known-answer vectors (F.15).
16. **#1346 splits into PQ Readiness and PQ Enabled** so it fits 2027. Readiness is the Dijkstra → Euler fork: PQ credentials available and voluntary; DReps, SPOs and the CC rotate through existing certificates. Enabled is governance parameter changes, not a protocol-version bump: retiring Ed25519 for governance roles (decision 18) and swapping block production (decision 9), separately or never. Those without accepted keys are paused until they register. No minimum notice period. Everything forced or permanent moves to #1347. Accepted risk until a retirement: a forger of a legacy pool or DRep key can register a new key for it.
17. **CIP-0175 is part of the 2027 PQ readiness work** and holds the pool changes: the PQ-capable voting credential. A pool update certificate with optional fields is proposed softly, so it is easy to drop: key fields (cold credential, voting credential, VRF keys, relays, metadata) need only the cold credential; pledge, cost, margin, reward account and owners also need the owners. Without it, re-registration carries the new fields. #1346 references CIP-0175 rather than defining a pool mechanism. Agreed with CIP-0175's author (Ryan Wiley) on 16 December.
18. **Per-role `acceptedAlgorithms`.** #1346's `acceptedAlgorithms` gains a status per role: pool cold, pool voting, DRep, CC hot, CC cold. A hard fork adds an algorithm; a parameter change deprecates or retires it for a role. Governance roles accept several schemes at once (Ed25519 and the algorithm CIP's PQ schemes) until governance signals one is retired. Payment and stake keys keep the global status and aren't retired in Euler (#1347). The same mechanism later retires a PQ scheme that proves weak.

## Critical path and risks

- Code complete: credential framework → pool/DRep certificate and map work (Feb–Apr) → KES integration on placeholders (May–Jul) → protocol switch and block-production swap (Aug–Sep). Real KES/VRF drop in by mid-August, about one month of float.
- Data services' chain (node queries → gRPC/Ogmios/Kupo → HTTP APIs) has no float before preprod.
- The biggest open risk is the PQ VRF. The Research team's #1371 (16 December) says current constructions have large proofs and are a risk for 2027, and leader election may be redesigned. Decide at the end of June whether Euler's PQ block-production variant includes a PQ VRF; the VRF integration items are already deferrable. If the VRF isn't a key/output/proof VRF, the ledger also gains new state.
- Other open questions are in `site/data/decisions.json`.

## CIP drafts

#1346 (credential migration) stays in Euler but is being revised into PQ Readiness and PQ Enabled (decision 16), with SPO changes in CIP-0175 (decision 17). #1347 (retirement) takes on everything forced or permanent and, with #1348 (unclaimed property), is later work. New CIPs needed in Q1: an algorithm CIP and a consensus-layer CIP, as component CIPs under #1371, the Research team's umbrella baseline for PQ migration (opened 16 December 2026).

**Read `docs/cip-revisions.md`** for the full set of proposed CIP changes, the comments on #1346 so far and the next steps. The short form is in `site/data/cips.json`.

## Proposal

BlockPQR's 2027/8 proposal: theme "Maintenance and Security", four parts and 13 line items, all PQ. The mapping is in `site/data/proposal.json`; 9 line items are covered by the plan, 3 partly, 1 mostly ecosystem. Maintenance and Security is the theme of the whole proposal; there is no separate maintenance line item or book of work. The amount, term and payment terms are left out of tracked files and the site for now.

## Repository state

- No remote yet; it goes to the blockpqr GitHub organisation once access is set up. Before the first push or deploy, work through "Scrub unpublished material" in `docs/ROADMAP.md`.
- Source documents and anything that can't be committed are kept outside the repository.

## History

- The plan was built in a Claude session on 14–15 December 2026, first as HTML pages and a Claude Doc ("Euler PQ architecture", text copy in `docs/architecture.md`).
- Earlier drafts of the plan assumed longer, serial durations (mainnet 2029). The user rejected those as padded; durations are now realistic engineering estimates. Treat the months as a plan to hold teams to, and recompute if team leads give better numbers.
- Later in the same session: CIP-159 Part 2 added as WS25 (decision D15), the independent audit replaced by audit as we go (D16), other organisations named by team only, and the sources moved out of the repository.
- Later on 15 December 2026: read the comments on #1346 and agreed the Readiness/Enabled split, moving deadlines and forced migration to #1347, and putting the SPO voting credential and a pool update certificate in CIP-0175. Details in `docs/cip-revisions.md`.
- 16 December 2026: replaced the PQ protocol-version bump with parameters: authorized keys of any accepted algorithm, per-role retirement in `acceptedAlgorithms`, and one or two block-production variants per era swapped by a parameter (decisions 5, 9, 10, 16–18). The pool update certificate became a soft proposal. CIP-0175 signed off on taking the voting credential and the soft update certificate. Wallets and Hydra became teams of their own; BlockPQR carries Hydra. Added the Strategy 2030 mapping. Read #1371 and adopted its op cert reuse (D20); the PQ VRF risk, the address format and pending-vote handling are under discussion.
- Source material (strategy, core picture, proposal, text extracted from the delivery plan, workbook, research programme deck and summary, and the DRep brief) is kept outside the repository; ask Samuel for copies rather than expecting them in a clone.
