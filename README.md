# Euler planning

The public planning site for Cardano's **Euler** era: the post-quantum book of work, a heat map of who builds what, the 2027 plan and testnet release train, the design and decisions, and how the work serves the Cardano 2030 strategy.

Built with Elm and Nix. All planning data is JSON in `site/data/`.

```sh
nix develop      # or: direnv allow
just dev         # http://localhost:8000
just validate    # check data references
nix build        # static site in ./result
```

Pages: Overview · Book of work · Heat map (click through to teams and workstreams) · Plan · Design · Strategy 2030 (and Budget, once `site/data/proposal.json` is published).

Contributors and agents: start with [AGENTS.md](AGENTS.md), then [docs/CONTEXT.md](docs/CONTEXT.md) and [docs/ROADMAP.md](docs/ROADMAP.md).

Everything here is a planning basis, not an official Cardano commitment.
