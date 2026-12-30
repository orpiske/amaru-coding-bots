# Camel Kafka Connector coding bot

The bot works on issues labelled `needs-implementation` in
[apache/camel-kafka-connector](https://github.com/apache/camel-kafka-connector).
It uses Codex and opens pull requests against `main` from
`orp-bot/camel-kafka-connector`. Review feedback comes from `orpiske`.

- **Checks** run the three Maven commands of the project's
  [CI workflow](https://github.com/apache/camel-kafka-connector/blob/main/.github/workflows/ci-build.yml),
  in the same order: the build tools, the core and the connector generator,
  then every other module with Checkstyle and the unit tests. A last check,
  `git diff --exit-code`, fails when the build regenerated a connector, its
  docs or the catalog and the change does not include the result.
- **Toolchain** uses Eclipse Temurin 17, the Java version whose CI job must
  pass (the Java 21 job is experimental), and Maven 3.9.9 from the project's
  [wrapper configuration](https://github.com/apache/camel-kafka-connector/blob/main/.mvn/wrapper/maven-wrapper.properties).
  The agent CLIs come from the Agents > Runtimes page.
- **Not run here**: the integration tests (`tests/itests-*`, the `*ITCase`
  classes). They start Kafka and the services they talk to in containers,
  and the image has no container runtime. The checks compile them; the
  project's CI runs them on the pull request, and the bot follows it
  through `fix_ci`. The Salesforce and Slack tests also need accounts, and
  CI skips them too.

Before running the bot, create the `orp-bot/camel-kafka-connector` fork and
the `needs-implementation` label in the upstream repository. The project's
[rules for AI agents](https://github.com/apache/camel-kafka-connector/blob/main/AGENTS.md)
leave some steps to you: label only issues that nobody is assigned to,
comment on the issue that you are taking it, and ask at least two
committers to review the pull request. See
[Running a bot](../../docs/running-a-bot.md) for the token and agent login.
The container listens on port 8765.
