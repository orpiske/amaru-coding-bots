# Amaru Light review bot

Reviews the pull requests other people open on
[amaru-oss/amaru-light](https://github.com/amaru-oss/amaru-light). Put the
label `needs-review` on a pull request and `orp-bot` reads it with Codex and
posts one review: it approves, requests changes when something must be fixed
before the merge, or comments when it cannot tell (`pr_review.verdict`). Each
review ends with a line that tells the bot's owner it is their turn
(`pr_review.footers`). The bot never pushes to the pull request or merges.

- A push after the review starts a second and last round, which checks what
  became of the first one's findings (`pr_review.max_rounds`). If
  that round still requests changes, the request stays until the bot is asked
  again or a person dismisses it.
- To ask again after that, remove the label, wait a minute, and add it back.
- It leaves alone drafts and `orp-bot`'s own pull requests.
- For a single pull request without the label, choose "Review only" when you
  claim it on the web page, or run `amaru claim <pull request> --review`.

## Who may ask for a review

A review is asked for with a label because a reviewer runs with the same
rights as any other agent turn, on code that anyone can write: only its
prompt tells it not to run that code
([amaru-light#556](https://github.com/amaru-oss/amaru-light/issues/556)).
Look at a stranger's pull request before you label it, and do not take the
bot's approval of one as your own review. With an empty
`pr_review.labels`, the bot reviews every pull request opened from then on,
including the owner's.

## Settings

- Repository: `amaru-oss/amaru-light`. A review needs no fork; the fork
  `orp-bot/amaru-light` (branches `feat/...`) is for issues.
- Agent: Codex (install it on the Agents > Runtimes page; Claude Code and
  IBM Bob are defined too, set `agent: claude` or `agent: bob` in
  `project.yaml` to switch). For several reviewers, such as architecture and
  security, make a profile for each on the web page and list them in
  `pr_review.agents`.
- Issues: the project's own coding bot implements them
  (`needs-implementation`). This one takes an issue only with the label
  `review-bot:implement`, so that the two never work on the same one.
- Checks, for those issues only:
  - `check`: `make check && make itest` (rustfmt, clippy, tests, and
    `amaru serve` end to end; 45m);
  - `web`: `make web-check` (20m).
- Web interface: port 8765 in the container (publish it on any host port)
- Toolchain: Rust 1.98.1 with clippy and rustfmt (from
  `rust-toolchain.toml`), Node.js 22 (as CI), gcc, g++ and cmake. Keep the
  Rust pin in step with `rust-toolchain.toml`.

The image cannot run `make image-check`: it has no container runtime. That
is left to Amaru Light CI.

To run it, see [Running a bot](../../docs/running-a-bot.md). The intake
label there is `needs-review` for this bot.

## Build cache

The image ships [kache](https://github.com/kunobi-ninja/kache) 2.4.0, and
`RUSTC_WRAPPER` sends every rustc call through it, so a new worktree reuses
the crates an earlier ticket compiled. The cache lives in `~/.cache/kache`
on the home volume and survives a new image; its daemon starts with the
first compile. Run `podman exec <container> kache stats` to see the hit
rate. Set `KACHE_DISABLED=1` (with `-e`) to turn it off, or `KACHE_MAX_SIZE`
to change its disk budget (by default 5% of the disk, at least 5 GiB).
