# Contributing to Blood Rose

Thanks for taking the time to look at Blood Rose. It is a fork of
[Lotus](https://github.com/reneget/lotus) rewritten in
[Blood](https://bloodlang.org); the process is deliberately short.

## Before you start

- **Bugs and features** — open an issue first for anything that changes API
  behaviour, the store format or the UI. A quick agreement beats a rejected pull
  request.
- **Security problems** — do **not** open a public issue. Follow
  [SECURITY.md](./SECURITY.md) instead.

## Development setup

Install the Blood toolchain (0.0.28 is pinned in `workspace.blood`):

```bash
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"
git clone https://github.com/reneget/blood-rose.git
cd blood-rose
make check lint test
```

See [docs/DEVELOPMENT.md](./docs/DEVELOPMENT.md) for the full local workflow
(inner loop, build, bundled captures, packaging).

## What a pull request should contain

1. **One change per PR.** A dependency bump and a refactor in the same branch is
   two PRs fighting over review attention.
2. **A reason.** Explain the problem, not only the diff. If it fixes an issue,
   link it.
3. **Passing checks.** The CI workflow runs `blood check`, `blood lint`,
   `blood test` and builds the binary for both packages, then smoke-tests the
   CLI. Run the same locally before pushing:

   ```bash
   make verify
   ```

4. **Screenshots** for anything visual. A before/after pair is worth more than a
   paragraph.

## Commit messages

[Conventional Commits](https://www.conventionalcommits.org/) — the release notes
are generated from them.

```
feat(core): decode IPv6 extension headers
fix(api): return 404 instead of 500 for an unknown flow id
docs: document the SERVICES map
chore(ci): pin the Blood toolchain action
```

Scopes in use: `core`, `api`, `ui`, `cli`, `store`, `export`, `deps`, `ci`,
`docs`, `release`.

## Style

- **Blood** — follow the workspace conventions: `pub` / `priv` on every item, no
  bare helpers, explicit `needs` / `fails` effect lists. Keep core logic in
  `libs/rose-core` with unit tests and keep `apps/blood-rose` focused on the CLI,
  HTTP layer and UI.
- **Core** — pure functions where possible; the store is the only stateful
  piece and is passed explicitly.
- **UI** — `apps/blood-rose/ui.blood` stays self-contained vanilla HTML/CSS/JS
  with the existing design tokens and the muted petrichor-gold palette.
- Match the surrounding code rather than reformatting it.

## License

By contributing you agree that your work is distributed under the
[GNU General Public License v3.0](./LICENSE), the same license as the rest of
the project and of Lotus.
