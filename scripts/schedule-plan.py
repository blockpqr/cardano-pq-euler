#!/usr/bin/env python3
"""Recompute startMonth, endMonth, floatMonths and critical in site/data/plan.json.

Port of the `schedule` function in the legacy dependency page. Forward pass over
dependsOn and durationMonths; research-lane items keep their fixed start and end
(research decisions by month 3, the VRF by month 6) and wait on nothing. Later-work
items are left unscheduled. Float for items MAIN depends on is measured against
the mainnet fork (MAIN) only; other items get float to the end of their own chain.

    python3 scripts/schedule-plan.py           # rewrite plan.json
    python3 scripts/schedule-plan.py --check   # exit 1 if plan.json is out of date
"""

import json
import pathlib
import sys

PATH = pathlib.Path(__file__).resolve().parent.parent / "site" / "data" / "plan.json"


def schedule(items):
    by = {i["id"]: i for i in items}
    later = {i["id"] for i in items if i.get("laterWork")}
    fixed = {i["id"] for i in items if i["lane"] == "research" and i["id"] not in later}

    def deps(k):
        if k in fixed:
            return []
        return [d for d in by[k]["dependsOn"] if d not in later]

    def dur(k):
        return by[k]["durationMonths"]

    order, seen = [], set()

    def visit(k):
        if k in seen:
            return
        seen.add(k)
        for d in deps(k):
            visit(d)
        order.append(k)

    for k in by:
        if k not in later:
            visit(k)

    es, ef = {}, {}
    for k in order:
        if k in fixed:
            es[k], ef[k] = by[k]["startMonth"], by[k]["endMonth"]
        else:
            es[k] = max([0] + [ef[d] for d in deps(k)])
            ef[k] = es[k] + dur(k)

    end = ef["MAIN"]
    succ = {k: [] for k in order}
    for k in order:
        for d in deps(k):
            succ[d].append(k)

    reaches = set()

    def up(k):
        if k in reaches:
            return
        reaches.add(k)
        for d in deps(k):
            up(d)

    up("MAIN")

    # Items MAIN depends on take float from MAIN alone, so post-fork chains
    # (Hydra, SPO tooling) don't pull them onto the critical path.
    lf = {}
    for k in reversed(order):
        s = [x for x in succ[k] if x in reaches] if k in reaches else succ[k]
        if s:
            lf[k] = min(lf[x] - (by[x]["endMonth"] - by[x]["startMonth"] if x in fixed else dur(x)) for x in s)
        else:
            lf[k] = end if k == "MAIN" else max(end, ef[k])

    out = {}
    for k in order:
        slack = round(lf[k] - ef[k], 6)
        out[k] = {
            "startMonth": es[k],
            "endMonth": ef[k],
            "floatMonths": slack,
            "critical": k in reaches and slack == 0,
        }
    return out


def main():
    check = "--check" in sys.argv
    text = PATH.read_text()
    data = json.loads(text)
    result = schedule(data["items"])
    changed = []
    for item in data["items"]:
        new = result.get(item["id"])
        if new is None:
            continue
        for field, value in new.items():
            old = item[field]
            same = (
                old == value
                if isinstance(value, bool)
                else old is not None and abs(old - value) < 1e-9
            )
            if not same:
                changed.append(f"{item['id']}.{field}: {old} -> {value}")
                item[field] = value
    for line in changed:
        print(line)
    if check:
        sys.exit(1 if changed else 0)
    if changed:
        PATH.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
    print(f"{len(changed)} field(s) updated")


if __name__ == "__main__":
    main()
