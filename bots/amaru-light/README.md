# Amaru Light coding bot

This Amaru Light bot works on issues labelled `needs-implementation` in
[amaru-oss/amaru-light](https://github.com/amaru-oss/amaru-light), its own
project. It uses Codex and opens pull requests against `main` from its fork,
`orp-bot/amaru-light` (branches `feat/...`). It never merges. Review feedback
comes from `orpiske`.

It is separate from [amaru-light-reviewer](../amaru-light-reviewer), which
reviews the pull requests other people open there.

## Do not run it next to the older bot

amaru-light has an older bot for the same work in its own
[`coding-bot/`](https://github.com/amaru-oss/amaru-light/tree/main/coding-bot)
folder: the same account, fork and label. With both running, two bots work on
the same issue. Stop and remove the older container before you start this one.
If its volume is `amaru-light-amaru-light`, the name used there, this bot
takes it over with its tickets and agent logins. The older one listens on
8767 inside its container, this one on 8765.

## Checks

- `check` (45m) runs `make check && make itest`: rustfmt, clippy, the tests,
  and `amaru serve` end to end.
- `web` (20m) runs `make web-check`: type check, lint, unused code, format,
  tests and build of the web page.

These are the project's pre-push checks and match the jobs of
`.github/workflows/ci.yml`.

## Toolchain

Rust 1.98.1 with clippy and rustfmt (from `rust-toolchain.toml`), Node.js 22
(as in CI), gcc, g++ and cmake. Keep the Rust pin in step with
`rust-toolchain.toml`. Python 3 is there only for the scripts of the
project's knowledge base, which its `amaru-kb` skill runs. The agent CLIs
come from the Agents > Runtimes page.

## Not run here

These are left to CI, which the bot follows through `fix_ci`:

- `make image-check` and `make screenshots`, which need a container runtime;
- `make test-postgres`, which needs a PostgreSQL server.

## Build cache

The image ships [kache](https://github.com/kunobi-ninja/kache) 2.4.0, and
`RUSTC_WRAPPER` sends every rustc call through it, so a new worktree reuses
the crates an earlier ticket compiled. The cache lives in `~/.cache/kache`
on the home volume and survives a new image; its daemon starts with the
first compile. Run `podman exec <container> kache stats` to see the hit
rate. Set `KACHE_DISABLED=1` (with `-e`) to turn it off, or `KACHE_MAX_SIZE`
to change its disk budget (by default 5% of the disk, at least 5 GiB).

## Before the first start

Create the `orp-bot/amaru-light` fork and the `needs-implementation` label in
the upstream repository, if they are not there. See
[Running a bot](../../docs/running-a-bot.md) for the token and agent login.
The container listens on port 8765.
