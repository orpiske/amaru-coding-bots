# Wanaku Barn coding bot

This Amaru Light bot works on issues labelled `needs-implementation` in
[wanaku-ai/wanaku-barn](https://github.com/wanaku-ai/wanaku-barn). It uses
Codex and opens pull requests against `main` from its fork,
`orp-bot/wanaku-barn` (branches `feat/...`). It never merges. Review
feedback comes from `orpiske`.

It is separate from [wanaku-barn-reviewer](../wanaku-barn-reviewer), which
reviews pull requests there as `wanaku-bot`.

## Checks

- `maven-install` (60m) follows the pull request build,
  `.github/workflows/pr-builds.yml`: it installs the Wanaku Capabilities
  Java SDK from its `main` branch into the local Maven repository, with the
  SDK tests skipped, then runs `mvn -B -ntp install --file pom.xml`.
  `parent/pom.xml` uses a snapshot of the SDK, so the build needs that step.
- `formatting` (5m) runs `git diff --exit-code`. The Maven build formats the
  Java code, and this check fails when the change does not include the
  result.
- `static-analysis` (45m) runs PMD and SpotBugs:
  `mvn -B -ntp verify -Pstatic-analysis -DskipTests --file pom.xml`.
- `admin-ui-tests` (10m) runs `yarn test` in `apps/ui/admin`, as
  `.github/workflows/ui-e2e-tests.yml` does. It uses the Node.js and Yarn
  that the Maven build downloaded.

## Toolchain

Temurin JDK 21, as in the project's workflows, and Maven 3.9.11, from the
`maven:3.9.11-eclipse-temurin-21` image. The project's own workflows pin no
Maven version. The Maven build downloads the Node.js and Yarn versions
pinned in `parent/pom.xml`. The agent CLIs come from the Agents > Runtimes
page.

## Not run here

The image has no browser and no container runtime, so these are left to CI,
which the bot follows through `fix_ci`:

- the Playwright tests (`tests/e2e`);
- the container images, the native CLI and the operator's cluster (OLM)
  tests;
- the Markdown lint, the link check and the docs navigation check.

The bot changes only wanaku-barn. The project's AGENTS.md also asks for the
test plans in [wanaku-tests](https://github.com/wanaku-ai/wanaku-tests) to
follow a change in behavior; that part stays with you.

## Before the first start

Create the `orp-bot/wanaku-barn` fork and the `needs-implementation` label
in the upstream repository. See
[Running a bot](../../docs/running-a-bot.md) for the token and agent login.
The container listens on port 8765.
