# Working on amaru-coding-bots

This repository holds one coding bot per project: a folder `bots/<name>/`
with the image and settings of an [Amaru Light](https://github.com/amaru-oss/amaru-light)
daemon that works on that project's issues. CI builds every bot image for
linux/amd64 and linux/arm64 and pushes it to quay.io
(`.github/workflows/build-bots.yml`).

Most issues here ask for a new bot ("New coding bot" template) or a change
to an existing one. You work unattended: there is nobody to answer a
question while you work. When the issue leaves out something you cannot
find out yourself and cannot pick a safe default for, stop and say what is
missing, rather than guess.

## Sources of truth

Read these before you write a bot. When this file and those docs disagree,
follow the docs and say so in the pull request.

The Amaru Light documentation is at
<https://amaru-oss.github.io/docs/amaru-light>; read its pages with
`curl -fsSL <url>`:

- reference/daemon-file and reference/project-file: every key. Both YAML
  files are checked strictly, and an unknown key fails at startup.
- operate/run-in-container (derived images, login, verification) and
  operate/github-access (fork or direct push, token, labels).

From the main branch of amaru-oss/amaru-light, with
`gh api repos/amaru-oss/amaru-light/contents/<path> --jq .content | base64 -d`
or a shallow clone into /tmp:

- docs/coding-bot-prompt.md: the full recipe for a bot. Follow its steps 1
  and 3 ("Inspect this project", "Write the files"); this file replaces
  steps 2, 4 and 5.
- examples/amaru.yaml, examples/daemon.yaml (the shape of
  `amaru-config.yaml`) and examples/project.yaml.
- coding-bot/ in amaru-light, and the existing folders under `bots/` here:
  copy their shape.

## Adding a bot

1. Read the issue. It names the repository, and may name the base branch,
   the setup (fork or direct push), the intake label, the agent, the check
   command and the reviewers. Use these defaults for what it leaves out.
   The bot account and the reviewers belong to whoever owns this copy of
   the repository: take them from this repository's own bot,
   `bots/amaru-coding-bots/amaru-config.yaml` (`policy.bot_login`) and `project.yaml`
   (`review.reviewers`), never from another bot's folder or an example.
   - folder name: the repository name, lowercase (`bots/<name>/`);
   - the same `bot_login`, fork setup with fork `<bot login>/<repo name>`;
   - intake `labels: [needs-implementation]`, no assignee;
   - three runtimes defined in `amaru-config.yaml`: `codex` (driver codex,
     `args: [--dangerously-bypass-approvals-and-sandbox]`), `claude`
     (driver claude, `args: [--permission-mode, bypassPermissions]`) and
     `bob` (driver bob, `args: [--accept-license]`), with `agent: codex` in
     `project.yaml` unless the issue picks another; no runtime sets `model`
     (the daemon refuses it: a model belongs to an agent profile, chosen on
     the web page), and `make check` fails on one;
   - in the codex and claude runtimes, the `setup` steps that install the AI Agents OSS
     Helper plugin, copied from this repository's own bot
     (`bots/amaru-coding-bots/amaru-config.yaml`), plus any plugin the issue
     asks for (see README.md, "Agent plugins and instructions");
   - in all three runtimes, `instructions: agent-instructions.md`, with
     `agent-instructions.md` copied unchanged from
     `bots/amaru-coding-bots/` into the new folder;
   - the same `review.reviewers`, `review.self: same_agent`;
   - `state_dir: /home/amaru/amaru`, `max_parallel: 1`,
     `poll_interval: 60s`, `branch_prefix: feat/`.
2. Inspect the target project: `git clone --depth 1 https://github.com/<owner>/<repo> /tmp/<repo>`.
   Read its AGENTS.md, CLAUDE.md, CONTRIBUTING, README, build manifests,
   toolchain pins and `.github/workflows`. Find the toolchains and exact
   versions CI uses, the system packages, and the one command (or short
   chain) that validates a change the way CI does. Prefer the project's own
   Makefile target or script. Leave out of the checks anything a container
   cannot run (a container runtime, a browser, a database, secrets) and
   list it in the bot's README.
3. The web port is always 8765 inside the container (`web.listen:
   0.0.0.0:8765`, `EXPOSE 8765`). Each bot runs in its own container, so
   the host port is chosen at run time with `-p`; `make check` enforces it.
4. Write `bots/<name>/`:
   - `Containerfile`: `ARG BASE_IMAGE=ghcr.io/amaru-oss/amaru-light:nightly`
     (built from amaru-light's main branch; `latest` moves only on
     releases), final stage `FROM ${BASE_IMAGE}`; right after `USER root`,
     the `RUN ln -s /home/amaru /home/mini-amaru` block copied from
     `bots/amaru-coding-bots/Containerfile`; the toolchain with `microdnf` (the
     base is Fedora Minimal) or from official images with `COPY --from=`;
     no agent CLI: Codex, Claude Code and IBM Bob are installed from the web
     interface's Agents > Runtimes page into the home volume (the base image has
     Node.js and npm for that, and puts `/home/amaru/.local/bin` first
     on `PATH`; extend it with `ENV PATH=/opt/.../bin:$PATH` rather than
     replacing it), and `make check` fails on
     an image that installs one; Node.js only when the project needs it, in
     the version its CI uses; the gh Git credential helper; toolchains
     under /opt owned by `amaru`; `COPY --chown=amaru:amaru amaru.yaml amaru-config.yaml project.yaml agent-instructions.md /config/`;
     `USER amaru`; a final RUN that prints every tool's version; and
     `EXPOSE 8765`. A header comment with the build and run commands, and a
     line saying to install and sign in the agent on the Agents > Runtimes page.
     Everything must install on both x86_64 and aarch64: no downloads of a
     single-architecture binary. Pick the download by
     `uname -m` or `$TARGETARCH` when a tool has per-architecture releases.
     For a Rust project, also install the kache build cache the way the
     other Rust bots do (copy the block from `bots/wanaku/Containerfile`:
     the same `KACHE_VERSION` and checksums, `/opt/kache/bin` on `PATH`,
     and `ENV RUSTC_WRAPPER=/opt/kache/bin/kache` after the last `cargo`
     step of the build), and the "Build cache" section of its README.
   - `amaru.yaml`: how the daemon starts, and nothing else: `state_dir` and
     `web.listen: 0.0.0.0:8765`. `make check` fails when it holds agents,
     projects or policy.
   - `amaru-config.yaml`: the policy (`policy.bot_login`,
     `policy.max_parallel`, `policy.poll_interval`) and the runtimes. The
     image applies it and `project.yaml` at each start, and no other file: a
     second project goes under `projects:` here, as in
     `bots/wanaku/amaru-config.yaml`.
   - `project.yaml`: the project file, with the checks from step 2 and
     timeouts that fit how long the project's CI takes.
   - `README.md`: what the bot does, its repository, agent, checks,
     and what its image cannot run.
5. Add a row for the bot to the table in README.md.
6. Run `make check`. It checks the layout, not the image: you have no
   container runtime here. CI builds the image on both architectures on
   your pull request; when that fails, read the job log and fix the
   Containerfile.
7. In the pull request, list the toolchain versions you pinned and where
   they come from, the check command, and what the owner still
   has to do: create the fork `<bot login>/<repo>`, give the bot a role if
   intake should use an assignee, and create the intake label on the
   target repository.

## Changing a bot

Change only the folder the issue is about. When a
target project moves to a new toolchain version, update the pin in the
Containerfile and say which file of the project you took it from.

## Rules

- Never put a token or any other secret in a file. The token comes from
  `GH_TOKEN` when the container starts.
- Do not change `.github/workflows/build-bots.yml` or `scripts/` unless the
  issue asks for it: a change there rebuilds every bot.
- Do not start, claim work for, or run any bot.
