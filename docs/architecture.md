# Euler PQ architecture

Dec 15, 2026 · Sam Leathers

Live copy (with diagrams and comments): https://claude.ai/artifact/SNj8egBX6i7XhGiSdC96zW

## Overview

Cardano becomes post-quantum ready through one new ledger era, Euler, entered by a hard fork from Dijkstra in November 2027. Code is complete by the end of August 2027 (target end of September), and every node release in between ships the next feature to public testnet.

**Why it matters.** The Cardano 2030 strategy (approved by DReps on 19 January 2026) asks for "post-quantum–ready infrastructure" and names post-quantum readiness as objective I.2. It is also the precondition for the rest: without post-quantum safety, no industry will take Cardano seriously or build on it, and the strategy's TVL, transaction and active-user targets rest on institutions and enterprises doing exactly that. The full mapping is on the site's Strategy 2030 page (`site/data/strategy.json`).

**What Euler delivers**

- PQ credentials and addresses, so anyone who wants to can move funds to post-quantum protection with an ordinary transaction.
- Credential migration for pools and DReps: a move to a credential of any algorithm accepted for the role, through existing certificates (pool re-registration or a pool update certificate if CIP-0175 takes it, update-DRep), which gives a new identifier. Constitutional Committee credentials move through the hot-key certificate and Update Committee actions. Pools also gain cold-key rotation and a dedicated voting key.
- Two block-production variants: classic and PQ (PQ KES and a post-quantum VRF). Pools register a VRF key for each; a protocol parameter swaps every pool to PQ at once.
- PQ Enabled by parameter change, not a protocol-version bump: governance can retire Ed25519 for governance roles in `acceptedAlgorithms`, and swap block production to PQ, separately or never. The pulser pauses pools and DReps without accepted keys.

**What is later work**

- Retiring Ed25519 for payments, recovery proofs and freezing legacy funds (CIP draft #1347).
- Unclaimed property and sending native assets to the Treasury (CIP draft #1348), which also needs a multi-asset treasury.
- PQ certificates for Peras/Leios (replacing consensus BLS) and Mithril PQ certification, in the later era that implements #1347.
- Migrating native minting policies to PQ while keeping their policy IDs (#1371).
- Deadlines for registering PQ keys, forced migration of payment and stake keys (a Stake Cutover), and blocking legacy addresses from receiving funds (#1347).

Legacy keys keep working throughout. The plan secures the chain and gives every holder a way to secure their funds; it forces only operators, and only once governance retires Ed25519 for their roles or swaps block production.

## Teams and ownership

Thirteen teams own the work. Four of them sit in BlockPQR's funded scope: ledger, node and CLI, data services and formal specs. BlockPQR also carries Hydra, outside the proposal budget. Serokell carries Consensus and Midgard Labs carries Plutus. The others are carried by other core engineering teams, the Research team, or the wider ecosystem.

| Team | Owns | Carried by | Heat-map workstreams |
| --- | --- | --- | --- |
| Ledger | Euler era rules, credential framework, certificate fields and state maps, PQ witness rules, pulser filter, fees, Plutus script context | BlockPQR | WS02, WS04, WS05, WS11–WS13, WS21 |
| Node & CLI | cardano-node integration, cardano-api, cardano-cli, node queries, testnet release train | BlockPQR | WS24 |
| Data services | db-sync, cardano-rpc (gRPC), Ogmios and Kupo, HTTP APIs, indexers, explorers, readiness dashboard | BlockPQR | WS22 |
| Formal specs | Formal ledger spec, conformance tests, Euler CDDL, consensus and network specs, proof review | BlockPQR, with consensus and research | WS23 |
| Consensus | KES and VRF integration, operational certificates, hard fork combinator, block-production swap | Serokell | WS06, WS07, WS09, WS10, WS15 |
| Network | Mini-protocol versions and size limits, diffusion, benchmarks | Network team, with the performance team for benchmarking | WS08 |
| Plutus | PQ verification built-ins, cost models, script migration guidance | Midgard Labs | WS14 |
| Research | PQ signature choices, VRF construction, aggregation, threat model | Research team | WS01 |
| Wallets | Leads wallet PQ migration with the ecosystem: key generation, recovery, hardware signing, migration UX, wallet APIs | Wallet vendors (migration lead to be confirmed) | WS03 |
| Hydra | PQ participant and snapshot signatures, open heads and settlement | BlockPQR | WS17 |
| Ecosystem | Wallet vendors' implementations, exchanges, Mithril, bridges, programme assurance | Ecosystem partners | WS16, WS18–WS20 |

Teams outside BlockPQR are named by role only. Confirm each one's PQ scope with them before this goes to the community.

## Architecture

*Diagram (see live copy): Each layer builds on the one below; BlockPQR funds four of them.*

Layers, top to bottom: Users and ecosystem → Data services (BlockPQR) → Node and CLI (BlockPQR) → Network → Ledger (BlockPQR) and Consensus → cardano-base. Formal specs (BlockPQR) specifies ledger, consensus and network alongside the code. Research feeds KES and VRF into cardano-base by the end of June.

## cardano-base: primitives and verification

All post-quantum cryptography lives in cardano-base, behind the existing DSIGN, KES and VRF classes. Ledger and consensus only call it.

- **Signatures, April 2027:** ML-DSA and SLH-DSA as DSIGN instances, plus a hybrid instance that pairs Ed25519 with a PQ scheme and verifies both halves, and Ed448 as a classical option for holders who rotate, for every DSIGN role but not KES or the VRF (D24). Wraps vetted constant-time implementations rather than new code. Parameter sets are a Q1 decision, recorded in the algorithm CIP.
- **Verification:** `verifySigDSIGN` for each scheme lives here too. The ledger never verifies signatures itself.
- **KES, March–April 2027:** the existing sum composition over the ML-DSA instance (#1371: "Primitives exists"). The C library packaging and parameter-generic instances start in January, so PQ KES is real by mid-April.
- **VRF, July 2027:** the PQ VRF, after research completes at the end of June. Integration builds against placeholder instances from April.
- **Sizes:** each scheme's exact key, signature and proof sizes live in its type. Decoding checks length against the algorithm tag, so new sizes in June change only this layer.

| Use | Today | PQ candidate |
| --- | --- | --- |
| Transaction signature | Ed25519: 64 B sig, 32 B key | ML-DSA-44: 2,420 B sig, 1,312 B key · ML-DSA-65: 3,309 B, 1,952 B · SLH-DSA-128s: 7,856 B sig, 32 B key · Ed448 (classical): 114 B sig, 57 B key |
| KES signature in header | Sum6KES: 448 B | Sum6KES over ML-DSA-44: about 5.3 KB |
| VRF proof in header | about 80 B | Known at the end of June |
| Cold-key signature on the operational certificate | 64 B | 2.4–7.9 KB |

PQ sizes are from FIPS 204 and 205; the KES range is an estimate until research reports.

## Ledger: the Euler era

Euler adds no PQ-specific certificate types. Pools and DReps migrate to credentials of any algorithm accepted for their role, which gives them a new identifier. Update-DRep and pool re-registration gain fields (or pools use the CIP-0175 update certificate, if adopted), ledger state gains a pending migration per pool or DRep, and the pulser gains one filter.

**Euler era scaffold (January).** A new era in cardano-ledger with a Dijkstra → Euler state translation. R1 forks public testnet into this empty era by the end of March.

**Credential framework (from January).** Built without waiting for the algorithm choice:

- 2-byte algorithm IDs and an `acceptedAlgorithms` protocol parameter with a status per role (pool cold, pool voting, DRep, CC hot, CC cold). A hard fork adds an algorithm; a parameter change retires it for a role. Payment and stake keys aren't retired in Euler.
- Credentials keep a 28-byte key hash: Blake2b-224 over a domain tag, the algorithm ID and the key. Native-script `sig`, required signers, Plutus signatories and governance credentials accept PQ keys unchanged. Addresses for new credentials carry the algorithm ID under a new CIP-0019 header type, checked against the witness at spend time, so later eras can find funds by scheme. This replaced #1346's `[2, alg_ref, pq_keyhash]` constructor in the revision merged on 16 December 2026.
- Witness-set key 9 for PQ witnesses, and the hybrid rule: both halves verify until the classical part is retired.

**Certificates and migration (February–April, about 3 months, on the critical path).**

| Key | Mechanism | Ledger state |
| --- | --- | --- |
| Pool cold key | Re-registration with a new optional `cold_credential` field (or the pool update certificate, if adopted) migrates to a key of any accepted algorithm at the next epoch boundary. Signed by the current cold credential and the new key. The pool ID becomes the hash of the new key and delegations follow; lost keys stay lost. | Pending migration until the boundary |
| Pool voting key | A `vote_credential` (key or script hash), set the same way, only by the cold credential, immediate | Pool state, carried over on migration |
| Pool VRF key | One VRF key hash per block-production variant (classic, PQ), so pools register the PQ one before the swap | Pool parameters |
| DRep | Update-DRep migrates to a credential of any accepted algorithm at the next epoch boundary; the DRep ID changes and delegations follow. New DReps can register PQ directly | Pending migration until the boundary |
| CC hot | Existing hot-key authorization certificate pointing at a credential of any accepted algorithm | Committee state (existing) |
| CC cold, key hash | Update Committee action replaces the credential | Committee state (existing) |
| Payment key | Ordinary transaction to a PQ address | None |

A migration takes effect at the next epoch boundary, the cadence pool updates already follow, with no named epoch; a later change before then replaces it (latest change wins). At the boundary the ledger re-points delegations, carries over the deposit, metadata and pool hot credential, drops votes on open actions and removes the old identifier. A PQ or hybrid key can't be replaced by a classical one. Op certs are checked against the pool ID in the stake snapshot in use, as today, so consensus needs no map; an operator keeps the old cold key until older snapshots age out, and re-registers external services (Mithril, partner chains, CIP-0151) at the transition. Until a retirement, a forger of a legacy key can migrate it. In #1346 since 86d1379 (D25).

The pool update certificate is proposed softly in CIP-0175, and nothing depends on it. It carries only the fields being changed. Key fields (cold credential, voting credential, VRF keys, relays, metadata) need only the cold credential; pledge, cost, margin, reward account and owners also need the owners. Key changes take effect immediately, economic ones at the next epoch boundary. Without it, re-registration carries the new fields.

**PQ witnesses (May).** The Euler rules decode key-9 witnesses, match them to key hashes, check `acceptedAlgorithms` for the role and call cardano-base. PQ key hashes may also satisfy the existing required-signer field and native-script `sig` constructor, to confirm with the Plutus team.

**Pulser filter (May).** At each stake snapshot, a pool or DRep is dropped from a distribution when it lacks an accepted key for it: a retired cold-key algorithm drops a pool from everything, a retired voting-key algorithm from SPO voting stake, no VRF key for the active variant from the leader schedule, and a retired DRep algorithm from DRep voting stake. It counts again from the first snapshot after it registers an accepted key.

**Plutus script context (May–mid-June).** Euler's PQ credentials, witnesses and certificate changes in the script context, through a new ledger API version.

**Fees, sizes and Plutus (June–August).** Fee and size parameters from the benchmarks, the state-translation proofs for the fork, and integrating the Plutus team's PQ built-ins and cost models.

## Consensus: PQ block production

Each era carries one or two block-production variants. Euler has two, classic and PQ, and a protocol parameter swaps every pool from one to the other at an epoch boundary. There's no protocol-version bump: hard forks are sequential, and the threat may arrive next year or in ten, so governance flips a parameter when it needs to, or never. The next hard fork after the swap drops the classic variant; if PQ is later found weak, a hard fork adds a replacement and the same parameter swaps again.

- **Hard fork combinator (February):** Euler added to the Cardano block type, with the era transition from Dijkstra.
- **KES (April–June):** PQ KES signatures (sum composition over ML-DSA) in Euler headers, built on the real primitive from cardano-base. Operational certificates are checked as today: the cold key that issues them hashes to the pool ID, because key rotation moves the pool's identifier (the #1346 update). The issue counter is kept per pool ID. KES integration needs no ledger map, so it starts as soon as the Euler era is in the hard fork combinator. Following #1371, a header carries the cold public key and signature only when it introduces a new op cert (about 0.38% of mainnet headers); later headers carry the pool key hash, and nodes check the op cert against the one already verified on that chain. The op cert also gains a KES scheme identifier.
- **VRF (April–July):** the PQ VRF in leader checks and nonce derivation, built against placeholders and dropped in once research reports. At risk: #1371 says current PQ VRF constructions have large proofs and are a risk for 2027, and leader election may be redesigned. The end of June is the decision point. If there's no practical PQ VRF by then, Euler's PQ variant is PQ cold keys and PQ KES with the classical VRF: forged blocks and pool impersonation are still stopped, a pool's leader schedule stays exposed, and a later hard fork adds a PQ VRF variant. Pool parameters carry a generic list of (VRF scheme, key hash), at most one per variant, so the ledger doesn't wait on the decision.
- **Protocol switch (August–September):** the Praos → Euler protocol switch, mixed-era chain selection and rollback tests, and the parameter that swaps the block-production variant.
- **The swap:** headers must carry PQ KES op certs and leader checks use each pool's PQ VRF key; pools without one leave the leader schedule. Consensus BLS for Peras/Leios stays: 2027 only meets the aggregation research deadline (a candidate comparison by the end of June), and PQ certificates ship in the later era that implements #1347. Governance can swap quickly if an attack looks viable. Plutus BLS12-381 built-ins are untouched.

The consensus-layer CIP covering all of this is drafted alongside the research in Q1. The consensus proof review runs alongside the build and finishes in September.

## CDDL, sizes and protocol parameters

Hashes stay the same size; fields that carry full keys, signatures or proofs grow. The CDDL is written once, in January–February, so it doesn't change when exact sizes arrive in June.

- **Unchanged (hashes):** addresses' 28-byte payload, payment and stake credentials, key hashes in scripts and required signers, pool and DRep IDs, CC credentials, VRF key hashes, script hashes, transaction and block IDs.
- **Larger (full keys, signatures, proofs):** the key-9 witness entry, and in the block header the KES signature, VRF key and proof, and the operational certificate's KES key and cold-key signature.
- **How Euler encodes them:** algorithm-tagged byte strings with generous bounds. Exact sizes live in cardano-base per algorithm.
- **Limits as parameters:** `maxTxSize`, `maxBlockBodySize` and `maxBlockHeaderSize` are set from the June benchmarks. Headers grow from under 1 KB to an estimated 6–12 KB, so `maxBlockHeaderSize` needs roughly a tenfold rise.
- **Throughput:** at today's 90 KB block body, PQ witnesses cut capacity from about 203 to 8–11 transactions per block. The benchmarks decide whether to raise limits and how to reprice fees.
- **Smaller headers:** ledger state could store each pool's full PQ cold key, so headers carry only the pool ID. That adds about 6 MB of ledger state for 3,000 pools.

## Node & CLI, data services and formal specs

These three teams carry Euler from the protocol to users, and keep the specification in step with the code.

**Node & CLI**

- cardano-node Euler integration: configuration, genesis, tracing and release packaging (Q1).
- cardano-api and cardano-cli Euler era support by March; PQ keys, signing, cold-key rotation, voting credentials and DRep PQ credentials by May.
- Node-to-client queries for the new state maps and per-pool and per-DRep PQ readiness (June).
- SPO tooling: key rotation and air-gapped workflows.
- The testnet release train: each node release puts the next Euler feature on public testnet.

**Data services**

- db-sync Euler support, with schema changes for algorithm-tagged witnesses and the new state (June).
- cardano-rpc (gRPC), Ogmios and Kupo (August); Koios and other HTTP API providers with storage and re-sync capacity (October).
- Explorers showing PQ credentials, cold-key rotations and voting keys (August).
- The PQ readiness dashboard (July), which a retirement or the swap waits on.
- Euler-era support gates the fork; PQ features in SDKs and wallet backends can follow it.

**Formal specs**

- Euler in the formal ledger spec (January), then the certificate fields and maps, witness rules and pulser filter, each specified alongside the implementation.
- The published Euler CDDL with encoding vectors (March).
- Conformance tests generated from the spec and run against cardano-ledger (July), then on every node release; a spec/implementation mismatch blocks the release. This is the audit: there is no standalone independent audit.
- cardano-base primitives checked against the FIPS 204/205 known-answer vectors and the Euler CDDL encoding vectors (May).
- Spec/implementation sign-off after code complete, before preprod.
- Consensus spec for PQ KES/VRF headers and the block-production swap (June), which gates network readiness; network spec for protocol versions and size limits (July).
- The consensus proof review (September).

## Delivery

*Chart (see live copy): Euler is code complete at the end of August (target end of September) and forks mainnet in November — 2027 plan by team.*

Code is complete by the end of August, a month ahead of target. The critical path to the mainnet fork runs through the consensus proof review (April–September). Data services aren't a blocker: db-sync and gRPC release in step with node releases, and HTTP API providers and explorers integrate during the preprod rehearsal rather than gating it or ratification.

| Release | On public testnet by | Shows |
| --- | --- | --- |
| R1 | end of March | Testnet forks into an empty Euler era |
| R2 | end of April | First PQ spend |
| R3 | end of May | Pool cold-key rotation, PQ voting keys, PQ governance votes |
| R4 | end of June | Load test with PQ witnesses; fee and size parameters |
| R5 | end of July | PQ block production with PQ KES |
| R6 | end of September | PQ leader election |
| R7 | end of October | PQ Enabled rehearsed: Ed25519 retired for governance roles, block production swapped to PQ and back, with the pulser filter |
| R9 | end of October | Release candidate on preprod |

R8 (retirement and recovery) is later work. Gates: network readiness after R6, then spec/implementation sign-off and ratification of the mainnet fork in November.

## Budget mapping

Four of the six lines in the draft of BlockPQR's 2027/8 budget proposal fund Euler PQ work. The fifth, multi-asset accounts, is out of the plan for now. The proposal gives no ADA per line, so amounts can't be allocated until the team-level cost breakdown exists.

| # | Budget line | Euler work it funds | Teams | Workstreams | Tasks |
| --- | --- | --- | --- | --- | --- |
| 1 | Security Positioning | PQ at ledger level: Euler era, credential framework, PQ witness rules, pulser filter; security proofs; carrying protocol changes through to a node release | Ledger, Formal specs, Node & CLI | WS02, WS04, WS05, WS21, WS23, WS24 | E.02–E.03, E.17, PQ-008–PQ-011, PQ-017–PQ-024, F.01–F.09, I.01 |
| 2 | SPO Simplification and Revenue build | CIP-175 voting credential and pool cold-key replacement become the pool ID → {cold, vote} map; re-registration (or the pool update certificate, if adopted) sets it; SPO CLI and air-gapped flows | Ledger, Node & CLI | WS10, WS13, WS21, WS24 | E.15, PQ-041, PQ-043, PQ-044, 4.05 |
| 3 | Unwanted Token Removal | None | — | — | — |
| 4 | Multi-asset accounts and Treasury | Out of the plan for now: neither CIP-159 Part 2 multi-asset accounts nor the multi-asset treasury (CPS-23). The treasury is also a prerequisite for unclaimed property (#1348), which is later work | — | WS20 (later) | PQ-069 (later) |
| 5 | Canonical ledger-state and conformance | Conformance harness for the Euler spec; versioned snapshots, historical replay and bootstrap trust | Formal specs, Ledger | WS06, WS23 | F.06, PQ-027, PQ-028, 1.09 |
| 6 | Data Services at Leios scale | db-sync Euler support, cardano-rpc (gRPC) for Euler, APIs, explorers, readiness dashboard; one-command local networks for testnet work | Data services, Node & CLI | WS22, WS24 | D.01–D.09, PQ-029, PQ-067, 2.13 |

**Euler PQ work outside the budget.** These are carried by other entities and need their own funding:

- KES and VRF integration, operational certificates and the block-production swap (consensus team).
- Mini-protocol size limits, diffusion and benchmarks (network team; benchmarking, performance team).
- PQ VRF research (Research team).
- Plutus PQ built-ins and cost models (Plutus team).
- Wallets, exchanges, Mithril, Hydra and bridges (ecosystem).

**Recommended change to the proposal.** Line 1 covers PQ in one sentence. A PQ sub-line naming the four BlockPQR teams and their Euler deliverables would let DReps see what the budget buys.

## Later work, open decisions and CIP alignment

**Later work, outside 2027**

- Retirement of legacy signatures, recovery proofs and freezing legacy funds (#1347).
- Unclaimed property and native assets to the Treasury (#1348); needs a multi-asset treasury.
- Registration deadlines and permanent loss for pools and DReps that miss them; forced migration of payment and stake keys (Stake Cutover); blocking legacy addresses from receiving funds; minimum notice periods (#1347).
- PQ certificates for Peras/Leios (replacing consensus BLS) and Mithril PQ certification, in the later era that implements #1347.

**Open decisions**

- [ ] Does the Research team's VRF keep the key, output and proof shape? If not, the ledger gains new state and the plan needs rework.
- [ ] Confirm each core engineering entity's PQ scope and funding.
- [ ] Retire Ed25519 for all governance roles in one parameter change, or role by role?
- [ ] Does Euler's PQ block-production variant include a PQ VRF, or use the classical-VRF fallback? Decide at the end of June.
- [ ] At a governance retirement, do classical votes on pending actions still count, and how do paused participants affect thresholds?
- [ ] Security argument for permanent cold-key rotation (consensus proof review).

**CIP alignment**

- **#1346 (revised 16 December 2026, adamrusch/CIPs#6):** split into PQ Readiness (the Dijkstra → Euler fork) and PQ Enabled (parameter changes: per-role retirement in `acceptedAlgorithms` and the block-production swap, with the pulser filter pausing pools and DReps without accepted keys); authorized keys replace the authorization certificate, through update-DRep and CIP-0175; drop payment authorization; describe the CC routes; move deadlines, forced migration and minimum notice to #1347; state the accepted risk; credential hashes with scheme-tagged addresses. Companion CIPs underneath it: #1371 and CIP-0175. Full list in `docs/cip-revisions.md`.
- **CIP-0175 (PR #1373, open upstream):** hot credentials of any accepted algorithm, cold-credential rotation under the same Pool ID, and the pool update certificate as an optional extension; a companion CIP underneath #1346. Agreed in principle with its author; awaiting his review.
- **#1347 (adamrusch/CIPs#7, open):** re-pointed at PQ Enabled, taking on the rotation deadline, the stake cutover, no new legacy outputs and the notice periods. **#1348 (adamrusch/CIPs#8, open):** status note, later work. Neither is targeted at Euler.
- **#1371 (Research team):** a companion CIP underneath #1346, with the technical foundations of PQ migration; see `docs/cip-revisions.md` for where it agrees with the plan and what it changes.
- **New in Q1:** an algorithm CIP (ML-DSA and SLH-DSA parameter sets, and Ed448) and a consensus-layer CIP (KES, VRF, operational certificates checked against the pool ID in the stake snapshot with op cert reuse, Ed448 op certs, block-production variants and the swap parameter), both as companion CIPs underneath #1346, alongside #1371.
