# Wanaku Semantic Router coding bot

This Amaru Light bot works on issues labelled `needs-implementation` in
[wanaku-ai/wanaku-semantic-router](https://github.com/wanaku-ai/wanaku-semantic-router).
It uses Codex and opens pull requests against `main` from
`orp-bot/wanaku-semantic-router`. Review feedback comes from `orpiske`.

- **Check** follows the upstream PR workflow (`.github/workflows/pr-builds.yml`)
  for `main`, with a 30-minute timeout. It builds and installs the Wanaku
  Capabilities Java SDK from its `main` branch into the local Maven
  repository with the SDK tests skipped, then runs
  `mvn -B -ntp install --file pom.xml` for the router. That makes an SDK
  snapshot available when the router POM selects one. The router build runs
  the unit tests and the packaged integration tests with local fixtures.
- **Toolchain** uses Eclipse Temurin JDK 21, as in the upstream PR workflow,
  and Maven 3.9.11, as pinned in the upstream `Dockerfile`. The agent CLIs
  come from the Agents > Runtimes page.
- **Scope** covers the Linux Maven build. The image has no container runtime
  for the upstream container build or container smoke test. Publishing and
  signing need release credentials, and the optional Wolf Defender smoke
  test needs a provisioned model (`WOLF_MODEL_DIRECTORY`); Maven skips that
  test when the variable is unset.

Before running the bot, create the `orp-bot/wanaku-semantic-router` fork and
the upstream `needs-implementation` label. If you add assignee-based intake,
give `orp-bot` access to the upstream repository first. See
[Running a bot](../../docs/running-a-bot.md) for the token and agent login.
The container listens on port 8765.
