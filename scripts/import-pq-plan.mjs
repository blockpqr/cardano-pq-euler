// One-off import of the planning data built in the Dec 2026 Claude session.
// Source: the original heat map and dependency HTML pages (not in this repository).
// Output: site/data/{teams,windows,workstreams,tasks,plan}.json
// After this import, site/data/*.json is the source of truth: edit the JSON, not the HTML.
import fs from "node:fs";
const [, , heatPath, depPath, outDir] = process.argv;
const script = p => fs.readFileSync(p, "utf8").match(/<script>([\s\S]*?)<\/script>/)[1];

// ---------- heat map data
const hm = script(heatPath);
const hmData = new Function(hm.slice(0, hm.indexOf("const PHASES")) + "\nreturn {OWN, WS, CIPWS, CIPTASK, T, CIPNOTE, ADDED};")();
const TEAM = { L: "ledger", C: "consensus", N: "network", R: "research", I: "node-cli", D: "data-services", F: "formal-specs", O: "ecosystem" };
const teams = [
  { id: "ledger", code: "L", name: "Ledger", carriedBy: "BlockPQR", inBudget: true },
  { id: "consensus", code: "C", name: "Consensus", carriedBy: "Consensus team (to confirm)", inBudget: false },
  { id: "network", code: "N", name: "Network", carriedBy: "Network team, with the performance team for benchmarking (to confirm)", inBudget: false },
  { id: "research", code: "R", name: "Research", carriedBy: "Research team (to confirm)", inBudget: false },
  { id: "node-cli", code: "I", name: "Node & CLI", carriedBy: "BlockPQR", inBudget: true },
  { id: "data-services", code: "D", name: "Data services", carriedBy: "BlockPQR", inBudget: true },
  { id: "formal-specs", code: "F", name: "Formal specs", carriedBy: "BlockPQR, with consensus and research", inBudget: true },
  { id: "ecosystem", code: "O", name: "Ecosystem", carriedBy: "Ecosystem partners (wallets, exchanges, Mithril, Hydra, bridges)", inBudget: false },
].map(t => ({ ...t, scope: hmData.OWN[t.code].what }));
const windows = [
  { id: 0, label: "Q1 2027", range: "Jan–Mar", summary: "Research, Euler scaffold, credential framework, certificate and map work, R1 testnet" },
  { id: 1, label: "Q2 2027", range: "Apr–Jun", summary: "cardano-base primitives, PQ witness wiring, KES/VRF integration starts, benchmarks, R2–R3" },
  { id: 2, label: "Q3 2027", range: "Jul–Sep", summary: "KES/VRF drop-in, protocol switch, fees, Plutus built-ins, code complete end of September" },
  { id: 3, label: "Q4 2027", range: "Oct–Dec", summary: "Spec/implementation sign-off, preprod rehearsal, ratification, mainnet fork in December" },
  { id: 4, label: "2028+", range: "after the fork", summary: "SPO key migration, PQ switch, wallets and exchanges, later work" },
];
const workstreams = hmData.WS.map(([id, name, summary, impact, own, io, minpq, description]) => ({
  id, name, summary, impact,
  owners: Object.fromEntries(Object.entries(own).map(([k, v]) => [TEAM[k], v === 2 ? "primary" : "contributes"])),
  ioWorkPackage: io === "—" ? null : io,
  minPQ: !!minpq,
  addedInEulerPlan: hmData.ADDED.has(id),
  description,
  cips: Object.entries(hmData.CIPWS[id] || {}).map(([pr, cov]) => ({ pr: Number(pr), coverage: cov === "part" ? "partial" : "full" })),
  cipNote: hmData.CIPNOTE[id] || null,
}));
const srcOf = id => /^PQ-/.test(id) ? "workbook" : /^\d\.\d\d$/.test(id) ? "delivery-plan" : "euler-plan";
const tasks = hmData.T.map(([ws, win, id, title, evidence, owner]) => ({
  id, workstream: ws, window: win, title, evidence, source: srcOf(id), sourceOwner: owner || null,
  cips: hmData.CIPTASK[id] || [],
}));

// ---------- dependency map data + schedule
const dm = script(depPath);
const pre = "const localStorage = { getItem: () => null, setItem: () => {} };\n";
const dmData = new Function(pre + dm.slice(0, dm.indexOf("let vrfLeft")) + "\nBY.VRF.dur = 6;\nreturn {LANES, N, NODE_WS, schedule};")();
const S = dmData.schedule("full");
const LANE = { gov: "programme", res: "research", B: "cardano-base", L: "ledger", C: "consensus", S: "formal-specs", N: "network", I: "node-cli", D: "data-services", O: "ecosystem", T: "testnet" };
const LANE_TEAM = { programme: null, research: "research", "cardano-base": "consensus", ledger: "ledger", consensus: "consensus", "formal-specs": "formal-specs", network: "network", "node-cli": "node-cli", "data-services": "data-services", ecosystem: "ecosystem", testnet: "node-cli" };
const taskIds = new Set(tasks.map(t => t.id));
const expand = ref => {
  const ids = new Set();
  for (const tok of ref.match(/PQ-\d{3}(?:–\d{3})?|\b\d\.\d{2}(?:–\d\.\d{2})?|\b[EDFAI]\.\d{2}/g) || []) {
    if (tok.includes("–")) {
      const [a, b] = tok.split("–");
      if (a.startsWith("PQ-")) for (let i = +a.slice(3); i <= +b.slice(-3); i++) ids.add(`PQ-${String(i).padStart(3, "0")}`);
      else { const p = a.slice(0, -2); for (let i = +a.slice(-2); i <= +b.slice(-2); i++) ids.add(`${p}${String(i).padStart(2, "0")}`); }
    } else ids.add(tok);
  }
  return [...ids].filter(i => taskIds.has(i));
};
const r2 = x => Math.round(x * 100) / 100;
const lanes = dmData.LANES.map(([id, name, sub]) => ({ id: LANE[id], name, summary: sub, team: LANE_TEAM[LANE[id]] }));
const items = dmData.N.map(n => ({
  id: n.id, lane: LANE[n.lane], label: n.label, durationMonths: n.dur, dependsOn: n.deps, refs: n.refs,
  tasks: expand(n.refs), workstreams: dmData.NODE_WS[n.id] || [],
  deferrable: n.defer, laterWork: n.later,
  startMonth: S.deferSet.has(n.id) ? null : r2(S.es[n.id]), endMonth: S.deferSet.has(n.id) ? null : r2(S.ef[n.id]),
  floatMonths: S.deferSet.has(n.id) ? null : r2(S.slack[n.id]), critical: S.crit.has(n.id),
}));
const plan = {
  note: "Months are offsets from 1 January 2027 (0 = start of January, 9 = end of September). Computed for the default scenario: all PQ in Euler, research done by end of March except KES/VRF (end of June). Durations are estimates; recompute when they change.",
  codeCompleteTargetMonth: 9,
  lanes, items,
};
const w = (f, d) => fs.writeFileSync(`${outDir}/${f}`, JSON.stringify(d, null, 2) + "\n");
w("teams.json", teams); w("windows.json", windows); w("workstreams.json", workstreams); w("tasks.json", tasks); w("plan.json", plan);
console.log(`teams ${teams.length}, workstreams ${workstreams.length}, tasks ${tasks.length}, plan items ${items.length}, critical: ${items.filter(i => i.critical).map(i => i.id).join(",")}`);
console.log("code complete", items.find(i => i.id === "CODE").endMonth, "mainnet", items.find(i => i.id === "MAIN").endMonth);
