# Wanaku Barn review bot

Reviews the pull requests other people open on
[wanaku-ai/wanaku-barn](https://github.com/wanaku-ai/wanaku-barn). Put the
label `needs-review:bot-review` on a pull request and `orp-bot` reads it with
Codex and posts one review: it approves, requests changes when something must
be fixed before the merge, or comments when it cannot tell
(`pr_review.verdict`). It never pushes to the pull request or merges.

- A push after the review starts a second and last round, which checks what
  became of the first one's findings (`pr_review.max_rounds`). If
  that round still requests changes, the request stays until the bot is asked
  again or a person dismisses it.
- To ask again after that, remove the label, wait a minute, and add it back.
- It leaves alone drafts and `orp-bot`'s own pull requests.
- For a single pull request without the label, choose "Review only" when you
  claim it on the web page, or run `amaru claim <pull request> --review`.

## Who may ask for a review

A review is asked for with a label because a reviewer reads code that anyone
can write, and only its prompt tells it not to run that code
([amaru-light#556](https://github.com/amaru-oss/amaru-light/issues/556)).
Look at a stranger's pull request before you label it, and do not take the
bot's approval of one as your own review.

The label is not plain `needs-review` because the repository's own labeler
(`.github/labeler.yml`) puts that one on most pull requests, whoever opened
them. With `pr_review.labels: [needs-review]`, the bot would review all of
those without anyone asking.

## Settings

- Repository: `wanaku-ai/wanaku-barn`. A review needs no fork; the fork
  `orp-bot/wanaku-barn` (branches `feat/...`) is for issues.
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

To run it, see [Running a bot](../../docs/running-a-bot.md). The intake
label there is `needs-review:bot-review` for this bot.
