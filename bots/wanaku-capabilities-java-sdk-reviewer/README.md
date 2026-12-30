# Wanaku Capabilities Java SDK review bot

Reviews pull requests on
[wanaku-ai/wanaku-capabilities-java-sdk](https://github.com/wanaku-ai/wanaku-capabilities-java-sdk).
Put the label `needs-review` on a pull request and `wanaku-bot` reads it
with Codex and posts one review: it approves, requests changes when something
must be fixed before the merge, or comments when it cannot tell
(`pr_review.verdict`). The bot never pushes to a pull request or merges.

- A push after the review starts a second and last round, which checks what
  became of the first one's findings (`pr_review.max_rounds`).
- For another review after that, request one from `wanaku-bot` on GitHub, or
  remove the label, wait a minute, and add it back.
- It leaves alone drafts and `wanaku-bot`'s own pull requests. It does review
  those of `orp-bot`, the coding bot
  ([bots/wanaku-capabilities-java-sdk](../wanaku-capabilities-java-sdk)), which
  is why it runs under another account.
- On its first start it reviews every open pull request that already has the
  label.
- For a single pull request without the label, choose "Review only" when you
  claim it on the web page, or run `amaru claim <pull request> --review`.

The coding bot answers only the reviewers in its own `review.reviewers`,
which is `orpiske`. It does not act on what `wanaku-bot` writes on its pull
requests unless `wanaku-bot` is added there.

## Who may ask for a review

Only someone who may set labels on the repository: no workflow
there adds `needs-review`. The reviewer reads the pull request
and writes only its review (`pr_review.access: read_only`). Do
not take its approval of a stranger's pull request as your own review: the
code can try to talk it into one.

## Settings

- Repository: `wanaku-ai/wanaku-capabilities-java-sdk`. A review needs no fork;
  `wanaku-bot/wanaku-capabilities-java-sdk` is set so that nothing could
  ever be pushed to the repository itself.
- Agent: Codex (install it on the Agents > Runtimes page; Claude Code and
  IBM Bob are defined too, set `agent: claude` or `agent: bob` in
  `project.yaml` to switch; Bob also needs `pr_review.access: full`). For
  several reviewers, such as architecture and security, make a profile for
  each on the web page and list them in `pr_review.agents`.
- Issues: none. [bots/wanaku-capabilities-java-sdk](../wanaku-capabilities-java-sdk)
  works on those.
- Checks: `git diff --check`, only because every bot needs one. A review
  builds and runs nothing, and the image has no Java toolchain:
  the project's build and tests are left to its CI.
- Web interface: port 8765 in the container (publish it on any host port)

Codex keeps a reviewer to reading with its own sandbox, which must be able to
start in the container. If it cannot, the review is blocked and says which
container option it needs.

## Token

The bot needs `wanaku-bot`'s token, not `orp-bot`'s: a classic token with
`public_repo`. In the config file of `amaru-bot`, set it for this bot only:

```
wanaku-capabilities-java-sdk-reviewer.gh_token = <wanaku-bot token>
```

To run it, see [Running a bot](../../docs/running-a-bot.md). The intake
label there is `needs-review` for this bot.
