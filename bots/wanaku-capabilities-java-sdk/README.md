# Wanaku Capabilities Java SDK coding bot

This Amaru Light bot works on issues labelled `needs-implementation` in
[wanaku-ai/wanaku-capabilities-java-sdk](https://github.com/wanaku-ai/wanaku-capabilities-java-sdk).
It uses Codex and opens pull requests against `main` from its fork,
`orp-bot/wanaku-capabilities-java-sdk` (branches `feat/...`). It never
merges. Review feedback comes from `orpiske`.

## Checks

- `maven-install` (30m) runs `mvn -B -ntp install --file pom.xml`, the build
  and tests of `.github/workflows/pr-builds.yml`.
- `formatting` (5m) runs `git diff --exit-code`. The Maven build formats the
  Java code, and this check fails when the change does not include the
  result.
- `static-analysis` (30m) runs PMD and SpotBugs, as
  `.github/workflows/static-analysis.yml` does:
  `mvn -B -ntp verify -Pstatic-analysis -DskipTests --file pom.xml`.

## Toolchain

Temurin JDK 21, as in the project's workflows, and Maven 3.9.11, from the
`maven:3.9.11-eclipse-temurin-21` image. The project pins no Maven version
and has no wrapper. The agent CLIs come from the Agents > Runtimes page.

## Not run here

These are left to CI, which the bot follows through `fix_ci`:

- the macOS and Windows builds;
- the Markdown lint, the link check and the docs navigation check
  (`.github/check-docs-nav.py`; the image has no Python);
- releases and early-access builds, which need secrets.

## Before the first start

Create the `orp-bot/wanaku-capabilities-java-sdk` fork and the
`needs-implementation` label in the upstream repository. See
[Running a bot](../../docs/running-a-bot.md) for the token and agent login.
The container listens on port 8765.
