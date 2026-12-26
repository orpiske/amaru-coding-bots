# Wanaku Barn review bot

Reviews the pull requests other people open on
[wanaku-ai/wanaku-barn](https://github.com/wanaku-ai/wanaku-barn). Put the
label `needs-review` on a pull request and `wanaku-bot` reads it with
Codex and posts one review: it approves, requests changes when something must
be fixed before the merge, or comments when it cannot tell
(`pr_review.verdict`). It never pushes to the pull request or merges.

- A push after the review starts a second and last round, which checks what
  became of the first one's findings (`pr_review.max_rounds`). If
  that round still requests changes, the request stays until the bot is asked
  again or a person dismisses it.
- To ask again after that, remove the label, wait a minute, and add it back.
- It leaves alone drafts and `wanaku-bot`'s own pull requests.
- For a single pull request without the label, choose "Review only" when you
  claim it on the web page, or run `amaru claim <pull request> --review`.

## Who gets a review

The repository's own labeler (`.github/labeler.yml`) puts `needs-review` on
most pull requests, whoever opened them, so the bot reviews those without
anyone asking. A reviewer reads code that anyone can write, and only its prompt
tells it not to run that code
([amaru-light#556](https://github.com/amaru-oss/amaru-light/issues/556)). Do
not take the bot's approval of a stranger's pull request as your own review.
To choose each pull request yourself, set `pr_review.labels` to a label that
the labeler does not add.

## Settings

- Repository: `wanaku-ai/wanaku-barn`. A review needs no fork; the fork
  `wanaku-bot/wanaku-barn` (branches `feat/...`) is for issues.
- Agent: Codex (install it on the Agents > Runtimes page; Claude Code and
  IBM Bob are defined too, set `agent: claude` or `agent: bob` in
  `project.yaml` to switch). For several reviewers, such as architecture and
  security, make a profile for each on the web page and list them in
  `pr_review.agents`.
- Issues: it takes one only with the label `review-bot:implement`.
- Checks, for those issues only:
  - `maven-install`: `mvn -B -ntp install --file pom.xml` (the build and
    tests of `pr-builds.yml`; 45m);
  - `static-analysis`: `mvn -B -ntp verify -Pstatic-analysis -DskipTests --file pom.xml`
    (PMD and SpotBugs; 30m).
- Web interface: port 8765 in the container (publish it on any host port)
- Toolchain: Temurin JDK 21 (from the repository's workflows) and Maven
  3.9.11. The Maven build downloads the Node.js and Yarn versions pinned in
  `parent/pom.xml`.

CI also builds the Wanaku Capabilities Java SDK from source first. The bot
does not: `parent/pom.xml` uses a released version, which comes from Maven
Central. If it moves to a snapshot, the checks need that step too.

The image has no browser and no container runtime, so the Playwright tests,
the container images and the operator's cluster tests are left to CI.

The bot runs as `wanaku-bot`, not `orp-bot`, so it needs that account's token. In
the config file of `amaru-bot`, set it for this bot only:

```
wanaku-barn-reviewer.gh_token = <wanaku-bot token>
```

To run it, see [Running a bot](../../docs/running-a-bot.md). The intake
label there is `needs-review` for this bot.
