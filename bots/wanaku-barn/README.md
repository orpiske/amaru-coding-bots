# Wanaku Barn coding bot

This Amaru Light bot works on issues labelled `needs-implementation` in
[wanaku-ai/wanaku-barn](https://github.com/wanaku-ai/wanaku-barn). It uses
Codex and opens pull requests against `main` from its fork,
`orp-bot/wanaku-barn` (branches `feat/...`). It never merges. Review
feedback comes from `orpiske`.

It is separate from [wanaku-barn-reviewer](../wanaku-barn-reviewer), which
reviews pull requests there as `wanaku-bot`.

## Checks

The project's CI does the checking, not this bot. The Quarkus tests listen
on port 8081, which the Wanaku gateway of the Amaru Light image already
holds in the container, so they fail here with "Port already bound: 8081".

- The bot opens the pull request without running the tests, and `fix_ci`
  brings a failed CI job back to the agent.
- The only local check, `whitespace`, is `git diff --check`.
- `agent-instructions.md` differs from the other bots' copy: it tells the
  agent to leave the tests to CI, and to compile and format the change with
  `mvn -B -ntp install -DskipTests` before it commits.

## Toolchain

Temurin JDK 21, as in the project's workflows, and Maven 3.9.11, from the
`maven:3.9.11-eclipse-temurin-21` image. The project's own workflows pin no
Maven version. The Maven build downloads the Node.js and Yarn versions
pinned in `parent/pom.xml`. The agent CLIs come from the Agents > Runtimes
page.

The bot changes only wanaku-barn. The project's AGENTS.md also asks for the
test plans in [wanaku-tests](https://github.com/wanaku-ai/wanaku-tests) to
follow a change in behavior; that part stays with you.

## Before the first start

Create the `orp-bot/wanaku-barn` fork and the `needs-implementation` label
in the upstream repository. See
[Running a bot](../../docs/running-a-bot.md) for the token and agent login.
The container listens on port 8765.
