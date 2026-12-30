# RHAF Portal Core coding bot

Amaru Light uses Codex to work on issues labelled `needs-implementation` in
`rhaf-ai/rhaf-portal-core`. It pushes branches to `orp-bot/rhaf-portal-core`
and opens pull requests against `main`. Install the agent on the Agents > Runtimes page.

Issues labelled `needs-analysis` are analyzed instead: the bot reads the
code, posts its analysis as a comment on the issue and stops there, with no
branch or pull request. `amaru claim <issue> --analyze` does the same for
one issue.

## Tests in rhaf-ai/rhaf-portal-tests

Issues and pull requests on `rhaf-ai/rhaf-portal-core` labelled
`needs-test` get tests instead, written in
[rhaf-ai/rhaf-portal-tests](https://github.com/rhaf-ai/rhaf-portal-tests)
(the second project of this daemon, in `amaru-config.yaml`). The bot designs the
tests against the code that asked for them: a pull request's head, or `main`
for an issue. It pushes to its
fork `orp-bot/rhaf-portal-tests` and opens a pull request titled
`Tests for rhaf-ai/rhaf-portal-core#N: ...`, which it links on the issue or
pull request.

These tests are verified only on GitHub, never in the container. When the
container restarts while the check waits for its run, the check started again
follows that run instead of starting another (it keeps the run id in the
worktree's git directory until it has reported the result). The check,
`github-tests.sh`, pushes the ticket's commit to an `amaru-check/<branch>` branch
of `orp-bot/rhaf-portal-tests` (deleted afterwards), runs
the `Full Integration Test` workflow there on it with Portal Core from
that same code (`core_repo` and `core_ref` set to the pull request's head
repository and commit; `main` for an issue or a merged pull request), waits for it (75m), comments the result (passed or failed, with the run's
link) on the issue or pull request that asked for the tests and on the tests
pull request once it exists, and hands the failed jobs' log to the agent
when it fails. GitHub Actions must be turned on in the fork. The image
also has JDK 21 (Temurin) and Maven 3.9.11, from the
`maven:3.9.11-eclipse-temurin-21` image, so the agent can compile the tests. `amaru claim rhaf-ai/rhaf-portal-core#N`
queues one item by hand for the main project; test tickets come from the
label.

The image pins Rust 1.96.0 with Clippy and rustfmt to match the project's
`rust-toolchain.toml` and `.github/workflows/pr-build.yml`. The agent CLIs
come from the Agents > Runtimes page. The bot runs the PR workflow's workspace lint
inheritance, formatting, Clippy, build, test, and OpenAPI snapshot checks.

GitHub Actions runs the container build and smoke test, which require a
container runtime. It also runs the Portal integration suite, which uses
Java 21, Maven, and a fixture built from the separate `rhaf-ai/rhaf-portal-tests`
checkout. The image has Java 21 and Maven for the tests project, but not
that fixture.

Before running the bot, create the fork and the intake label upstream, and
supply the bot account's token in `GH_TOKEN`. Give the bot upstream access
if you want to use assignee-based intake. See [Running a bot](../../docs/running-a-bot.md).

## Build cache

The image ships [kache](https://github.com/kunobi-ninja/kache) 2.4.0, and
`RUSTC_WRAPPER` sends every rustc call through it, so a new worktree reuses
the crates an earlier ticket compiled. The cache lives in `~/.cache/kache`
on the home volume and survives a new image; its daemon starts with the
first compile. Run `podman exec <container> kache stats` to see the hit
rate. Set `KACHE_DISABLED=1` (with `-e`) to turn it off, or `KACHE_MAX_SIZE`
to change its disk budget (by default 5% of the disk, at least 5 GiB).
