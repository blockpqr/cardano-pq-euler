# CIP revisions: #1346, #1347 and CIP-0175

Working notes for the changes the Euler plan needs in the post-quantum CIP drafts and in CIP-0175. Last updated 2026-12-16. The short form is in `site/data/cips.json`; decisions D17 and D18 in `site/data/decisions.json` record the outcome.

## Status

- 2026-12-16: CIP-0175 signed off: it takes the PQ-capable voting credential and the pool update certificate (proposed softly, with re-registration as the fallback).
- Nothing posted on the PRs yet. Comment publicly only after the co-authors have agreed the shape.

## Goal

Fit #1346 into 2027. #1346 provides post-quantum security as an option and makes it mandatory only for governance and block production. Everything forced or permanent moves to #1347. CIP-0175 becomes part of the 2027 PQ readiness work.

## #1346: PQ Readiness and PQ Enabled

The current draft has three stages (Availability, Governance Cutover, Stake Cutover). Replace them with two.

**PQ Readiness: the Dijkstra → Euler hard fork.**

- PQ and hybrid credentials, addresses and witnesses are available. Using them is voluntary for everyone.
- No standalone PQ authorization certificate (draft index 19) and no `pqAuthDeposit`. Pool cold, pool voting, DRep and CC credentials become **authorized keys**: algorithm-tagged, of any algorithm `acceptedAlgorithms` allows for their role, so holders choose their own security and cost. They move through existing certificates:
  - Pools: the cold credential, voting credential and VRF keys are set through CIP-0175: re-registration with new optional fields, or the pool update certificate if it's adopted (see below). #1346 references CIP-0175 and defines no pool mechanism of its own.
  - DReps: update-DRep sets the DRep's authorized key. New DReps can register with a PQ credential directly.
  - CC: hot keys through the existing hot-key certificate; key-hash cold credentials through an Update Committee action; script cold credentials rotate keys in their datum.
- Rotation is signed by the current key plus a new-key witness. Drop the one-way rule: a holder can move to any accepted algorithm, and security comes from governance retiring the old one for the role. Lost keys stay lost; a compromised key is first-to-rotate-wins until then.
- `acceptedAlgorithms` gains a status per role: pool cold, pool voting, DRep, CC hot, CC cold. A hard fork adds an algorithm; a parameter change deprecates or retires it for a role. Payment and stake keys keep the global status and aren't retired in Euler. The same mechanism later retires a PQ scheme that proves weak, once a hard fork has added its replacement.
- Payment keys need no authorization: holders move funds with an ordinary transaction. The Rationale's "Nothing has to move" section has to be rewritten. Dropping payment authorization loses stable exchange deposit addresses and key hashes embedded in native scripts, datums and Plutus required signers.

**PQ Enabled: governance parameter changes, not a protocol-version bump.** Nobody knows whether the threat arrives next year or in ten, and hard forks are sequential, so the switch is a parameter. There are two, and governance can use them separately, quickly if an attack looks viable, or never:

- **Retiring Ed25519 for governance roles** in `acceptedAlgorithms`. Voting is cheap to support with several schemes, so until then DReps, SPOs and CC members pick their own.
  - Pools and DReps: at each stake snapshot, the pulser drops a pool whose voting-key algorithm is retired from SPO voting stake, a pool whose cold-key algorithm is retired from everything, and a DRep whose algorithm is retired from DRep voting stake. Each counts again from the first snapshot after it registers an accepted key. Paused, not removed.
  - CC: a member without accepted hot and cold credentials has no vote that counts, as if they had no hot key, until they rotate.
- **Swapping block production.** Each era carries one or two KES/VRF variants; Euler has classic and PQ. Pools register a VRF key for each, and one parameter swaps every pool from classic to PQ at an epoch boundary: all or nothing, no mixed period. Pools without a PQ VRF key leave the leader schedule until they register one. The next hard fork after the swap drops classic; if PQ is later found weak, a hard fork adds a replacement variant and the same parameter swaps again. Specified in the companion consensus-layer CIP, which #1346's Scope section should reference. Consensus BLS (Peras/Leios) stays: 2027 only meets the aggregation research deadline (end of June), and PQ certificates ship in the later era that implements #1347, under a later consensus CIP.
- The 0.8 DRep threshold becomes a readiness check for governance, not a ratification condition.
- No minimum notice period (`availabilityMinEpochs` is dropped). Governance decides when, and can move fast if an attack looks viable.

**The risk #1346 accepts.** With no registration deadline, someone who forges a pool's or DRep's legacy key can register a new key for it (first to rotate wins), even after Ed25519 is retired for the role. The "What PQ authorization does not fix" section must say this plainly and name #1347's deadline as the fix. Reviewers will otherwise raise the forgery case the current draft spends a page on.

**Other #1346 changes.**

- Sizes: witnesses are algorithm-tagged byte strings with generous CDDL bounds, and exact sizes live in cardano-base. `maxTxSize`, `maxBlockBodySize` and `maxBlockHeaderSize` are protocol parameters set from benchmarks. State the design envelope per transaction, with a multisig spend as the worked example (from cardanobikes' comment).
- Path to Active: drop "three wallets and two exchanges support PQ credentials" as a precondition. Euler-era support gates the fork; PQ features can follow. The CIP becomes Active when PQ Readiness is enacted on mainnet; PQ Enabled may never be needed.
- Open question 6 (CIP-0175 dependency) stays, reworded: CIP-0175 must ship in the Euler hard fork and allow a PQ voting credential.
- Possible simplification: if PQ key hashes can satisfy the existing required-signer field and native-script `sig` constructor, drop native-script constructor 7 and voter kinds 5 and 6.
- Hybrids: the draft models a hybrid as a pair `[classical, pq]` of algorithm IDs, with separate retirement of the classical half. The plan makes a hybrid one DSIGN instance in cardano-base (decision 3 in `docs/CONTEXT.md`), so propose giving each hybrid its own algorithm ID. Not yet raised with the co-authors.

## #1347: takes on everything forced or permanent

Re-point #1347 at PQ Enabled (it currently builds on the Governance Cutover and Stake Cutover). Its retirement of legacy signatures for payment and stake keys can use the same per-role `acceptedAlgorithms` status. Move into it:

- deadlines for registering PQ keys, and permanent loss for pools and DReps that miss them;
- forced migration of payment and stake keys, including the stake cutover for delegator stake keys;
- blocking legacy addresses from receiving funds;
- minimum notice periods.

#1347 stays later work, not targeted at Euler. The dependency chain rphair noted still holds: #1346, then #1347, then #1348.

## CIP-0175: SPO voting credential and the pool update certificate

CIP-0175 (Ryan Wiley) is updated rather than #1346 defining pool changes.

**Voting credential.** Set by the pool's cold credential, key or script, any accepted algorithm, effective immediately. Without the update certificate, re-registration gains optional `cold_credential`, `vote_credential` and PQ VRF fields. Ledger state: pool ID → {cold credential, voting credential}.

**Pool update certificate (proposed softly).** Propose it as a recommendation that's easy to drop: nothing else in the design depends on it. Today any change to a pool means re-registering with every parameter repeated exactly, and every owner signs. A new `pool_update_cert` names the pool ID and carries a CBOR map of optional fields; a missing key means unchanged (the protocol-parameter-update pattern, not NULLs).

| Field | Who signs | Takes effect |
| --- | --- | --- |
| Cold credential (rotation, pool ID kept) | Current cold credential; first change also the new key | Immediately (op certs and the per-pool issue counter need it) |
| Voting credential | Cold credential | Immediately |
| VRF key hashes (classic, PQ), relays, metadata | Cold credential | VRF at the next epoch boundary like today; relays and metadata immediately |
| Pledge, cost, margin, reward account, owners | Cold credential and the owners | Next epoch boundary, as future pool parameters today |

- The registration certificate goes back to doing only registration. Re-registration stays valid in Euler for compatibility; tooling moves to the update certificate.
- It also fixes the pool-sale problem: a buyer can rotate the cold key without chasing the old owners.
- Open: re-registering consensus BLS keys when they expire. Consensus BLS stays through Euler (D10), so the update certificate should probably carry them as an operator-only field.

## Comments on #1346 so far (as of 2026-12-15)

- **rphair (editor):** confirmed the dependency chain; the outcomes are accepting #1346, #1346 and #1347, or all three. Adam Rusch confirmed.
- **gitmachtl:** hardware wallets move slowly; check what vendors already support, what firmware can add, and what needs new hardware; align with a hardware vendor's published PQ roadmap. Reply: agree; Euler doesn't make wallet PQ support a precondition; algorithm choice (hybrid, hash-based) affects what devices can do; track vendor readiness under the ecosystem workstream.
- **cardanobikes:** preprod data for open question 9. Plutus-script PQ stake and DRep credentials work today (LMS about 0.5 ADA per action, SLH-DSA-128s about 0.9, Falcon-512 about 0.96). State the envelope per transaction: two SLH-DSA-128s signatures leave 672 B of a 16 KB transaction and a 2-of-3 spend goes over. The size fee outweighs the in-script check. Pool certificates and SPO votes can't be scripts. Reply: thanks; supports question 9 as interim protection before Euler; the envelope and fee points feed the size-parameter change above.

## Next steps

2. Post on #1346: one summary comment plus line comments on Stages, PQ authorization, Governance Cutover, Stake Cutover, Design envelope and Path to Active. Reply to gitmachtl and cardanobikes.
3. Draft the revised #1346 README for the co-authors, and the CIP-0175 changes for Ryan.
4. Re-point #1347 once #1346's shape is agreed.
