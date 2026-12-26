# Apache Camel review bot

Reviews pull requests on [apache/camel](https://github.com/apache/camel) for
`orpiske`, and only those where GitHub shows a review requested from
`orpiske` (`pr_review.requested_from`). It runs **as `orpiske`**, not as
`orp-bot`: Codex reads the pull request, and the review is posted from that
account. It never pushes to a pull request or merges.

- One request gives one review (`pr_review.max_rounds: 1`). A push alone
  starts none. Request the review again to get another.
- GitHub drops the request when the review is posted. Wait a minute before
  you ask again: the bot has to see that the request was gone.
- It leaves alone drafts, `orpiske`'s own pull requests, and requests to a
  team that `orpiske` is in.
- On its first start it reviews every pull request that waits for `orpiske`
  at that time.

## What Camel's rules ask of it

From the "Doing a review" and "Attribution" sections of
[Camel's AGENTS.md](https://github.com/apache/camel/blob/main/AGENTS.md):

- Each review ends with a line that says it is AI-generated and on whose
  behalf (`pr_review.footers`).
- It only comments (`pr_review.verdict: false`). Camel counts an approval
  from a committer's account as the human approval that a merge needs, so
  with `verdict: true` the bot could give it without `orpiske` reading the
  code. Its text still says what must be fixed before the merge.
- Not covered yet: findings are listed in the review with their file and
  line, not as inline comments, and the bot does not wait for green checks.

When a review stops on an error, Amaru puts the label `amaru:blocked` on the
pull request and says why in a comment, also as `orpiske` and without the
AI-generated line. Delete both there, and fix the cause on the web page.

## Settings

- Repository: `apache/camel`. A review needs no fork; `orpiske/camel` is set
  so that nothing could ever be pushed to `apache/camel`.
- Agent: Codex (install it on the Agents > Runtimes page; Claude Code and
  IBM Bob are defined too, set `agent: claude` or `agent: bob` in
  `project.yaml` to switch).
- Issues: none. Camel's tickets are in Jira, and [bots/camel](../camel)
  works on those.
- Checks: `git diff --check`, only because every bot needs one. A review
  builds and runs nothing, and the image has no JDK or Maven: Camel's build
  and tests are left to its CI.
- Web interface: port 8765 in the container (publish it on any host port)

## Token

The bot needs `orpiske`'s token, not `orp-bot`'s: a classic token with
`public_repo`. In the config file of `amaru-bot`, set it for this bot only:

```
camel-reviewer.gh_token = <orpiske's token>
```

To run it, see [Running a bot](../../docs/running-a-bot.md). It needs no
intake label. It needs an Amaru Light with
[amaru-light#608](https://github.com/amaru-oss/amaru-light/pull/608).
