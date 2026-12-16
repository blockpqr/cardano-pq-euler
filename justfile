# Euler planning — common tasks. Run inside `nix develop` (or with direnv).

default:
    @just --list

# Live-reloading dev server on http://localhost:8000
dev:
    elm-live src/Main.elm --dir=site --port=8000 -- --output=site/main.js

# Production build into ./result (same as CI)
build:
    nix build

# Check site/data/*.json references (tasks, workstreams, teams, releases)
validate:
    python3 scripts/validate-data.py

# Format Nix and Elm
fmt:
    treefmt

# Regenerate Nix Elm dependency pins after changing elm.json
elm-deps:
    elm2nix convert > elm-packages.nix
    elm2nix snapshot
