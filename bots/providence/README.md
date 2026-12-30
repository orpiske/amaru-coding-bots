# Providence coding bot

This Amaru Light bot works on issues labelled `needs-implementation` in
[orpiske/providence](https://github.com/orpiske/providence). It uses Codex
and opens pull requests against `main` from its fork, `orp-bot/providence`
(branches `feat/...`). It never merges. Review feedback comes from
`orpiske`.

## Checks

`maven-package` (20m) runs `mvn -B -ntp package --file pom.xml`, the build of
`.github/workflows/pr-builds.yml`. The project has no tests yet, so this
check only shows that a change compiles and packages: look at its behavior in
the review.

## Toolchain

Temurin JDK 21, as in the project's workflows, and Maven 3.9.11, from the
`maven:3.9.11-eclipse-temurin-21` image. The workflows run the `mvn` of the
CI runner, not the project's wrapper, which pins the old Maven 3.5.4. The
agent CLIs come from the Agents > Runtimes page.

## Not run here

- The macOS and Windows builds, which are left to CI. The bot follows it
  through `fix_ci`.
- The collectors against Reddit, RSS feeds and Pushover, which need accounts
  and keys.
- Releases, which need secrets.

## Before the first start

Create the `orp-bot/providence` fork and the `needs-implementation` label in
the upstream repository. See [Running a bot](../../docs/running-a-bot.md) for
the token and agent login. The container listens on port 8765.
