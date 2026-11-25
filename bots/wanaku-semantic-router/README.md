# Wanaku Semantic Router coding bot

This Amaru Light bot works on issues labeled `needs-implementation` in
[wanaku-ai/wanaku-semantic-router](https://github.com/wanaku-ai/wanaku-semantic-router).
It uses Codex, pushes branches to `orp-bot/wanaku-semantic-router`, and opens
pull requests against `main` for `orpiske` to review. Claude Code is also
installed.

The image uses Eclipse Temurin JDK 21, as in the upstream PR workflow, and
Maven 3.9.11, as pinned in the upstream Dockerfile. Node.js 22 runs the
agent CLIs. The check follows the upstream PR workflow for `main`. It
builds and installs the Wanaku Capabilities Java SDK from `main` into the
local Maven repository with SDK tests skipped, then runs
`mvn -B -ntp install --file pom.xml` for the router. This makes the SDK
snapshot available if the router POM selects it. The router build runs unit
and packaged integration tests with local fixtures.

The image has no container runtime for the upstream container build or
container smoke test. Publishing and signing require release credentials,
and the optional Wolf Defender smoke test requires a provisioned model
(`WOLF_MODEL_DIRECTORY`). Maven skips that test when the variable is unset.

Before running the bot, make sure the `orp-bot/wanaku-semantic-router` fork
and the upstream `needs-implementation` label exist. Supply the bot's
classic GitHub token with `public_repo` scope through `GH_TOKEN`.
If you later enable assignee-based intake, give the bot upstream access
first. See [Running a bot](../../docs/running-a-bot.md) for startup and
sign-in instructions.
