# wanaku-tests coding bot

Codex implements issues labeled `needs-implementation` in
[wanaku-ai/wanaku-tests](https://github.com/wanaku-ai/wanaku-tests). The bot pushes to
`orp-bot/wanaku-tests` and opens pull requests against `main`.

## Toolchain and checks

The image uses Temurin 21, matching the upstream PR and static-analysis
workflows, and Maven 3.9.11 from the official Maven image.

- `mvn -DskipTests -B package --file pom.xml` builds the Maven reactor and compiles its tests.
- `mvn -B --no-transfer-progress verify -Pstatic-analysis -DskipTests -DskipITs --file pom.xml` runs PMD and SpotBugs.

The integration suite requires Wanaku and its capabilities and fixtures. Saci plans, load tests, and container image builds use separate infrastructure.

## Setup

Ensure the bot fork and the upstream intake label exist. Pass `GH_TOKEN`
when starting the container and install and sign in to Codex under
**Agents > Runtimes**. See [Running a bot](../../docs/running-a-bot.md).
