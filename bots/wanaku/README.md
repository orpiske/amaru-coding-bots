# Wanaku coding bot

The coding bot for [wanaku-ai/wanaku](https://github.com/wanaku-ai/wanaku).
`orp-bot` picks issues labelled `needs-implementation`, works on them with
Codex and opens pull requests from its fork `orp-bot/wanaku`. It never
merges.

Issues labelled `needs-analysis` are analyzed instead: the bot reads the
code, posts its analysis as a comment on the issue and stops there, with no
branch or pull request. `amaru claim <issue> --analyze` does the same for
one issue.

## Tests in wanaku-ai/wanaku-tests

Issues and pull requests on `wanaku-ai/wanaku` labelled `needs-test` get
tests instead, written in
[wanaku-ai/wanaku-tests](https://github.com/wanaku-ai/wanaku-tests)
(the second project of this daemon, in `amaru-config.yaml`). The bot designs the
tests against the code that asked for them: a pull request's head, or `main`
for an issue. It pushes to its fork
`orp-bot/wanaku-tests` and opens a pull request titled
`Tests for wanaku-ai/wanaku#N: ...`, which it links on the issue or pull
request.

These tests are verified only on GitHub, never in the container. When the
container restarts while the check waits for its run, the check started again
follows that run instead of starting another (it keeps the run id in the
worktree's git directory until it has reported the result). The check,
`github-tests.sh`, pushes the ticket's commit to an `amaru-check/<branch>` branch
of `orp-bot/wanaku-tests` (deleted afterwards), runs the
`Full Integration Test (From Source)` workflow there on it (Wanaku
from that same code, with `wanaku_repo` and `wanaku_branch` set to the pull
request's head repository and branch, or `main` for an issue or a merged pull
request; the other components from `main`, as in wanaku-tests'
`docs/integration-tests/run-in-github-ci.md`), waits for it (120m), comments the result (passed or failed, with the
run's link) on the issue or pull request that asked for the tests and on the
tests pull request once it exists, and hands the failed jobs' log to the
agent when it fails. GitHub Actions must be
turned on in the fork. The image also has JDK 21 (Temurin) and Maven 3.9.11,
from the `maven:3.9.11-eclipse-temurin-21` image, so the agent can compile
the tests. `amaru claim wanaku-ai/wanaku#N` queues one item by hand
for the main project; test tickets come from the label.

- Repository: `wanaku-ai/wanaku` (fork `orp-bot/wanaku`, branches `amaru/...`)
- Agent: Codex
- Checks: `pr-rust` (the wasm actions with cargo-component, build, tests,
  the OpenAPI snapshot, clippy; 90m) and `pr-ui` (yarn format check and
  tests in `ui/admin`; 15m), as Wanaku's PR build runs them
- Web interface: port 8765 in the container (publish it on any host port)
- Toolchain: Rust 1.96 with the `wasm32-wasip1` target, cargo-component
  0.21.1, Node.js 22, Yarn 1.22.22. Keep these in step with Wanaku CI.

`CARGO_BUILD_JOBS=2` and no debug info keep the build within a small
Podman VM. Raise the jobs on a bigger host.

To run it, see [Running a bot](../../docs/running-a-bot.md). Wanaku's own
account setup notes are in its `docs/contributing/coding-bot.md`.

## Build cache

The image ships [kache](https://github.com/kunobi-ninja/kache) 2.4.0, and
`RUSTC_WRAPPER` sends every rustc call through it, so a new worktree reuses
the crates an earlier ticket compiled. The cache lives in `~/.cache/kache`
on the home volume and survives a new image; its daemon starts with the
first compile. Run `podman exec <container> kache stats` to see the hit
rate. Set `KACHE_DISABLED=1` (with `-e`) to turn it off, or `KACHE_MAX_SIZE`
to change its disk budget (by default 5% of the disk, at least 5 GiB).
