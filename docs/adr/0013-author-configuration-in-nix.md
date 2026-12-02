# 0013 — Author configuration in Nix

- **Status:** proposed
- **Date:** 2026-12-02
- **Deciders:** Cooper Maruyama

## Context

Repository configuration is spread across YAML, JSON, TOML, HCL, CommonJS,
INI-style `.conf` files, and gitignore syntax. Each tool picks its own format
and its own location, so contributors switch languages to change one concern,
and related settings cannot share values or be checked together.

Some of these files must exist in the tree in their tool's native format:
GitHub reads `.github/workflows/`, Renovate reads `.github/renovate.json`,
git reads `.gitignore`, editors read `tsconfig.json`, and sops reads the
nearest `.sops.yaml` above the directory it runs in. Every contributor already
works inside the Nix devshell, and `flake.nix` can only be Nix.

## Decision

Author the configuration this repository controls in Nix and treat the files
tools read as rendered outputs:

- Each rendered file is declared with the `files` flake-parts module
  (`mightyiam/files`) as `files.file."<path>".text`. `x files`
  (`nix run .#write-files`) writes them; `nix flake check` runs one check per
  file and fails when the committed copy differs from its source.
- Outputs are committed where their tool looks for them, start with a banner
  naming their source when the format allows comments, and are listed as
  `linguist-generated` in a rendered `.gitattributes`. Formatters skip them.
- A source lives with the concern that owns it. Operational sources stay
  under `ops/` (ADR 0001), for example `ops/secrets/sops.nix`; repository
  plumbing lives in `nix/files/`.
- Tools that edit configuration target the Nix source. Renovate stays off in
  this exported repository; in a copy that turns it on, it skips rendered
  files and updates their Nix source through a custom manager.
- Hand-written JSON is reserved for data: lockfiles, encrypted secrets,
  dashboards, fixtures.

These stay outside the rule: package manifests that package managers rewrite
(`package.json`, `Cargo.toml`), configuration that is a program importing code
(`vite.config.ts`, `alchemy.run.ts`), and `.envrc`.

## Why

Nix is the one language every file here can be generated from without adding
a second language beside `flake.nix`. It is indifferent to whether a
repository is TypeScript, Rust, or Go, so the same approach carries to every
Darkmatter repository. The module system merges contributions from several
files, checks option types, and lets settings share values, which separate
YAML and JSON files cannot.

Rendering also removes a class of placement bugs: the source can live with its
owner while the output goes wherever the tool insists, as with the root
`.sops.yaml` rendered from `ops/secrets/`.

## Trade-offs

One language and one place per concern, with drift caught in CI. Rendered
files stay ordinary files, so tools and editors keep working unchanged.

The costs: a configuration change needs a Nix evaluation and `x files`.
Rendered keys follow Nix attribute order, and comments live only in the Nix
source. A hand edit to a rendered file fails CI instead of taking effect.
Template slices, which do not carry `nix/files/`, ship the rendered files as
plain files.
