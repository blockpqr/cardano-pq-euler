#!/usr/bin/env python3
"""Check that site/data/*.json is internally consistent. Run: just validate"""
import json, sys, pathlib

d = pathlib.Path(__file__).resolve().parent.parent / "site" / "data"
load = lambda n: json.loads((d / f"{n}.json").read_text())
teams = {t["id"] for t in load("teams")}
windows = {w["id"] for w in load("windows")}
ws = {w["id"]: w for w in load("workstreams")}
tasks = {t["id"]: t for t in load("tasks")}
plan = load("plan")
items = {i["id"] for i in plan["items"]}
lanes = {l["id"] for l in plan["lanes"]}
releases = {r["id"] for r in load("releases")}
errors = []
err = errors.append

for w in ws.values():
    for t in w["owners"]:
        if t not in teams: err(f"workstream {w['id']}: unknown team {t}")
    if "primary" not in w["owners"].values(): err(f"workstream {w['id']}: no primary owner")
for t in tasks.values():
    if t["workstream"] not in ws: err(f"task {t['id']}: unknown workstream {t['workstream']}")
    if t["window"] not in windows: err(f"task {t['id']}: unknown window {t['window']}")
    if t.get("team") is not None and t["team"] not in teams: err(f"task {t['id']}: unknown team {t['team']}")
for i in plan["items"]:
    if i["lane"] not in lanes: err(f"plan item {i['id']}: unknown lane {i['lane']}")
    for dep in i["dependsOn"]:
        if dep not in items: err(f"plan item {i['id']}: unknown dependency {dep}")
    for t in i["tasks"]:
        if t not in tasks: err(f"plan item {i['id']}: unknown task {t}")
    for w in i["workstreams"]:
        if w not in ws: err(f"plan item {i['id']}: unknown workstream {w}")
for r in load("releases"):
    for t in r["teams"]:
        if t not in teams: err(f"release {r['id']}: unknown team {t}")
    for t in r["tasks"]:
        if t not in tasks: err(f"release {r['id']}: unknown task {t}")
for part in load("proposal")["parts"]:
    for li in part["lineItems"]:
        for t in li["teams"]:
            if t not in teams: err(f"proposal {li['id']}: unknown team {t}")
        for w in li["workstreams"]:
            if w not in ws: err(f"proposal {li['id']}: unknown workstream {w}")
        for t in li["tasks"]:
            if t not in tasks: err(f"proposal {li['id']}: unknown task {t}")
        for r in li["releases"]:
            if r not in releases: err(f"proposal {li['id']}: unknown release {r}")
for row in load("keys")["rows"]:
    for t in row["tasks"]:
        if t not in tasks: err(f"keys '{row['key']}': unknown task {t}")
    if row["release"] and row["release"] not in releases: err(f"keys '{row['key']}': unknown release {row['release']}")

lineitems = {li["id"] for part in load("proposal")["parts"] for li in part["lineItems"]}
for o in load("strategy")["objectives"]:
    for w in o["workstreams"]:
        if w not in ws: err(f"strategy '{o['title']}': unknown workstream {w}")
    for i in o["planItems"]:
        if i not in items: err(f"strategy '{o['title']}': unknown plan item {i}")
    for li in o["lineItems"]:
        if li not in lineitems: err(f"strategy '{o['title']}': unknown proposal line item {li}")

if errors:
    print("\n".join(errors)); sys.exit(1)
print(f"ok: {len(teams)} teams, {len(ws)} workstreams, {len(tasks)} tasks, {len(items)} plan items, {len(releases)} releases")
