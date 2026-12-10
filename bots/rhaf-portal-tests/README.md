# rhaf-portal-tests coding bot

Codex implements issues labeled `needs-implementation` in
[rhaf-ai/rhaf-portal-tests](https://github.com/rhaf-ai/rhaf-portal-tests). The bot pushes to
`orp-bot/rhaf-portal-tests` and opens pull requests against `main`.

## Toolchain and checks

The image uses Temurin 21, matching the upstream PR and static-analysis
workflows, and Maven 3.9.11 from the official Maven image.

- `mvn -B --no-transfer-progress verify --file pom.xml` runs the Java tests and builds the MCP fixture.
- `mvn -B --no-transfer-progress verify -Pstatic-analysis -DskipTests -DskipITs --file pom.xml` runs PMD and SpotBugs.

The Core integration profile requires a separately built Portal Core binary. The Saci worker image and end-to-end plans require their own runtime and environment.

## Setup

Ensure the bot fork and the upstream intake label exist. Pass `GH_TOKEN`
when starting the container and install and sign in to Codex under
**Agents > Runtimes**. See [Running a bot](../../docs/running-a-bot.md).
