# CIP revisions: #1346, #1347, #1348 and CIP-0175

Working notes for the changes the Euler plan needs in the post-quantum CIP drafts and in CIP-0175. Last updated 2026-12-16. The short form is in `site/data/cips.json`; decisions D17 and D18 in `site/data/decisions.json` record the outcome.

## Status

- 2026-12-16: CIP-0175 signed off: it takes the PQ-capable voting credential and the pool update certificate (proposed softly, with re-registration as the fallback).
- 2026-12-16: all four changes pushed from Samuel's fork (`disassembler/CIPs`). #1346: merged into Adam's PR branch as adamrusch/CIPs#6. #1347: adamrusch/CIPs#7 (open). #1348: adamrusch/CIPs#8 (open). CIP-0175: cardano-foundation/CIPs#1373 against master (open; asks Ryan for sign-off).
- Terminology: #1371 and CIP-0175 are **companion CIPs underneath #1346** (not "child" or "umbrella"). #1346 still says "child"; Adam will change it. CIP-0175 and #1347 already use the companion wording.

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
- Addresses and credentials (agreed in the plan 2026-12-16, to propose): replace the `[2, alg_ref, pq_keyhash]` constructor. Credentials keep a 28-byte hash, `Blake2b-224(domain_tag, alg_id, vk)`, so native-script `sig`, required signers, Plutus signatories, DRep, CC and stake credentials are unchanged; drop native-script constructor 7 and voter kinds 5 and 6. Addresses for new credentials carry the algorithm ID per key part under a new CIP-0019 header type; untagged pre-Euler addresses are legacy. The ledger checks the witness's algorithm against the tag and the hash at spend time, so a tag can't lie without locking its own funds. Later eras can then act on funds by scheme (legacy funds for #1347/#1348, or a PQ scheme that breaks), the readiness dashboard can count PQ funds before they move, and #1347 can still block payments to legacy addresses.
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

## #1371: the Research team's technical foundations, a companion underneath #1346 (opened 2026-12-16)

"Post-quantum migration: technical foundations and transition mechanisms", category Consensus, five Research team authors, answering CPS-0030. Protection goals, signature candidates, measured capacity and diffusion costs, and migration paths per component; no dates. It sits underneath #1346 as a companion CIP with the technical detail.

**Adopted into the plan (uncontroversial):**

- Op cert reuse (section 2.1.2, decision D20): the cold public key and signature travel only when an op cert is introduced (about 0.38% of headers); later headers carry the pool key hash. Settles our question about storing full PQ cold keys. The op cert gains a `kes_scheme` field (section 2.2.4).
- Pending votes and thresholds (section 2.5.3): it warns that excluding unmigrated DReps' stake can concentrate authority and asks how pending classical votes are treated. Added as an open question; #1346 needs a rule.
- Permanent cold-key rotation (section 2.1.4): it offers permanent rotation through re-registration as an alternative to a one-off binding window, and says its security needs analysis. Ours is permanent rotation; added to the consensus proof review.
- Native minting policies (section 2.6.1): moving a policy to PQ creates new tokens unless the ledger can re-point a policy ID. Later work.
- Plutus (section 2.6.2): a SHAKE built-in and either lattice helper built-ins or complete Falcon/ML-DSA verifiers. Added to the Plutus team's scope.
- Urgency: NIST IR 8547 (deprecated after 2030, disallowed after 2035), NIST's December 2026 statement and the NSA's call to accelerate; "prepare for PQ cryptography to be needed as early as 2027". On the Strategy page.

**Where it agrees with us:** a `kes_scheme` in the op cert with classical KES kept until a governance parameter makes PQ mandatory, no hard fork for that step; mixing VRF schemes across pools needs more analysis (supports the all-or-nothing swap); preserving pool IDs and DRep identities; CC through hot keys and Update Committee; governance before payments; hybrid EdDSA + PQ with both required; capacity numbers (ML-DSA-44 keeps 19% of transaction capacity, Falcon-512 36%) that back voluntary PQ and classical block production until needed; checkpoints anchored while classical signatures are trusted; Leios, Peras, Hydra and Mithril out of scope.

**Decided in the plan (2026-12-16):**

1. **PQ VRF for 2027** (section 2.3.2): current constructions "pose a risk to a deployment target in 2027", and leader election may be redesigned. Our variant model can absorb it: if there's no practical VRF by the end of June, Euler's PQ variant is PQ cold keys and PQ KES with the classical VRF, and a later hard fork adds a variant with a PQ VRF. #1371 says cold keys and KES can migrate independently of the VRF. Agreed: fallback A, decided at the end of June (D21).
2. **Address format** (section 2.4.1, option B): keep 28-byte key hashes, computed as `Blake2b-224(domain_tag, scheme_id, vk)`, with the scheme only in the witness. No CIP-0019 change, native-script `sig` and required signers work unchanged; but addresses don't show their scheme. Conflicts with #1346's `[2, alg_ref, pq_keyhash]` constructor. Agreed: a mix (D22). Keep the 28-byte credential hash, but tag addresses with the algorithm ID so future eras can tell what has migrated. See the #1346 section above; to propose to the co-authors.
3. VRF field: pool parameters carry a list of `(vrf_scheme, vrf_keyhash)`, at most one per variant in the era. That matches #1371's `vrf_scheme` and allows both keys to be registered before an all-at-once swap.

## The CIP PRs

Where the drafts live (all in cardano-foundation/CIPs, maintainers can modify).

| PR | Branch | File |
| --- | --- | --- |
| #1346 Post-Quantum Credential Migration | `adamrusch/CIPs:post-quantum-credential-migration` | `CIP-post-quantum-migration/README.md` |
| #1347 Legacy Signature Retirement | `adamrusch/CIPs:legacy-signature-retirement` | `CIP-legacy-signature-retirement/README.md` |
| #1348 Unclaimed Property | `adamrusch/CIPs:unclaimed-property` | `CIP-unclaimed-property/README.md` |
| #1371 PQ migration technical foundations (Research team; a companion underneath #1346) | `dkaidalov/CIPs:pq-migration-cip` | `CIP-????/README.md` |

#1346–#1348 are Adam Rusch's PRs; Samuel is a co-author of all three. The versions analysed were #1346 as of 2026-12-15 and #1371 as of 2026-12-16; re-fetch and diff before editing, since the branches may have moved. Changes go as PRs from `disassembler/CIPs` against Adam's branches, so the co-authors review a diff; CIP-0175 is already merged upstream, so its change is a PR against cardano-foundation/CIPs master. Ask Samuel before pushing or opening anything: it's public.

| Change | Local branch | PR | State (2026-12-16) |
| --- | --- | --- | --- |
| #1346 revision | `1346-pq-readiness` | adamrusch/CIPs#6 | Merged into Adam's branch |
| #1347 revision | `1347-pq-enabled` | adamrusch/CIPs#7 | Open |
| #1348 status note | `1348-status` | adamrusch/CIPs#8 | Open |
| CIP-0175 PQ readiness | `cip-0175-pq` | cardano-foundation/CIPs#1373 | Open, awaiting Ryan |

**Agreement status when proposed.** CIP-0175 changes: signed off by its author. The #1346 and #1347 shape was agreed with the co-authors before the PRs.

**What the #1346 revision covered, by section** (headings from the 2026-12-15 draft; all made in adamrusch/CIPs#6):

- *Abstract, Scope:* two stages, PQ Readiness (the Euler hard fork) and PQ Enabled (governance parameter changes). Forced and permanent items move to #1347. Reference #1371 and CIP-0175 as companion CIPs underneath #1346.
- *Algorithm identifiers and the accepted-algorithm set:* keep 2-byte IDs; give `acceptedAlgorithms` a status per role (pool cold, pool voting, DRep, CC hot, CC cold) alongside the global status payment and stake keys use. A hard fork adds an algorithm, a parameter change retires it for a role. A hybrid gets its own algorithm ID (one DSIGN instance) rather than a `[classical, pq]` pair.
- *Stages:* replace Availability / Governance Cutover / Stake Cutover with Readiness and Enabled; no `availabilityMinEpochs`.
- *PQ authorization of existing credentials:* drop the standalone authorization certificate (index 19) and `pqAuthDeposit`. Governance and pool credentials become authorized keys of any accepted algorithm, rotated by the current key plus a new-key witness; no one-way rule. DReps through update-DRep; pools through CIP-0175 (voting credential; re-registration with new optional fields, or the pool update certificate if adopted); CC through the hot-key certificate, Update Committee, or script datums.
- *Governance and operator credentials:* pools reference CIP-0175 and define no mechanism. Block production: one or two KES/VRF variants per era, swapped all at once by a parameter; details in the consensus-layer CIP. Pool parameters carry `(vrf_scheme, vrf_keyhash)` entries, at most one per variant.
- *PQ payment and stake credentials:* replace the `[2, alg_ref, pq_keyhash]` constructor with 28-byte hashes `Blake2b-224(domain_tag, alg_id, vk)` and scheme-tagged addresses under a new CIP-0019 header type, checked at spend time (D22). Drop native-script constructor 7 and voter kinds 5 and 6. Payment keys need no authorization.
- *Governance Cutover:* becomes PQ Enabled for governance: retiring Ed25519 per role; the pulser pauses pools and DReps without accepted keys (not removed); CC members without accepted credentials have no vote that counts; the 0.8 DRep threshold is a readiness check. Add the rule for classical votes on pending actions and how paused participants count towards thresholds (open; #1371 section 2.5.3).
- *Stake Cutover:* move to #1347.
- *Protocol parameters:* `acceptedAlgorithms` per role, the block-production variant parameter; remove `availabilityMinEpochs`, `pqAuthDeposit` and cutover epochs. Size limits stay parameters set from benchmarks; state the envelope per transaction with a multisig example (cardanobikes).
- *Rationale:* rewrite "Why an authorization is one-way and has a deadline", "Why stake credentials have a deadline", "Why a late stake credential must move its funds" and "Why legacy addresses stop receiving at the governance cutover" (all move to #1347 or go). "What PQ authorization does not fix" states the accepted risk: until a retirement, a forger of a legacy pool or DRep key can rotate it first. Add why the switches are parameters (threat timing unknown, hard forks are sequential) and why addresses carry the scheme.
- *Open Questions:* question 6 (CIP-0175) reworded as resolved by Ryan; add pending votes and the PQ VRF (D21, consensus CIP).
- *Path to Active:* drop the three-wallets-and-two-exchanges precondition; Active when PQ Readiness is enacted on mainnet.

**#1347 (adamrusch/CIPs#7):** re-point at PQ Enabled; take on registration deadlines and permanent loss, forced migration of payment and stake keys including the Stake Cutover, blocking payments to legacy addresses (possible because addresses are tagged), minimum notice periods; retire payment and stake algorithms through the same `acceptedAlgorithms` statuses; add a status note (later work, not Euler). Also adds `governanceRotationDeadline` (18 epochs' notice) for late governance identities and records stake credential algorithms at registration. **#1348 (adamrusch/CIPs#8):** status note (later work, needs a multi-asset treasury).

**#1371:** comment, don't edit: say it sits underneath #1346 as a companion, prefer permanent cold-key rotation, treat the PQ VRF as separable, agree who writes the consensus-layer and algorithm component CIPs.

## Next steps

1. Comment on #1371 (points under the #1371 entry above).
2. Follow adamrusch/CIPs#7 and #8 and cardano-foundation/CIPs#1373 through review; Ryan's sign-off is needed on #1373.
3. Adam switches #1346 from "child" to companion wording.
4. Reply on #1346 to gitmachtl and cardanobikes, pointing at the revision.
5. Open questions still to settle in #1346: readiness conditions, pending votes at retirement, all roles at once or one at a time.
