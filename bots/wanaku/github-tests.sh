#!/bin/sh
# Verify a branch of the tests repository on GitHub, the only verification
# its integration tests accept: push the ticket's branch to the bot's fork,
# start the workflow on that branch, and wait for it to pass.
#
#   github-tests.sh <fork owner/name> <workflow file> [-f input=value ...]
#
# Runs as a project check, in the ticket's worktree. Needs GH_TOKEN and
# GitHub Actions turned on in the fork.
set -eu

fork=$1
workflow=$2
shift 2

branch=$(git branch --show-current)
[ -n "$branch" ] || { echo "github-tests: not on a branch" >&2; exit 1; }

# The daemon pushes the same commits after the checks pass.
git push --quiet --force "https://github.com/$fork.git" "HEAD:refs/heads/$branch"
head=$(git rev-parse HEAD)
since=$(date -u +%Y-%m-%dT%H:%M:%SZ)
gh workflow run "$workflow" --repo "$fork" --ref "$branch" "$@"
echo "started $workflow on $fork@$branch ($head)"

run=""
tries=0
while [ -z "$run" ] && [ "$tries" -lt 30 ]; do
    sleep 10
    tries=$((tries + 1))
    run=$(gh run list --repo "$fork" --workflow "$workflow" --branch "$branch" \
        --event workflow_dispatch --created ">=$since" --limit 1 \
        --json databaseId --jq '.[0].databaseId // empty')
done
[ -n "$run" ] || { echo "github-tests: the workflow run did not appear" >&2; exit 1; }
url=$(gh run view "$run" --repo "$fork" --json url --jq .url)
echo "waiting for $url"

if gh run watch "$run" --repo "$fork" --exit-status --interval 60 >/dev/null; then
    echo "passed: $url"
else
    echo "failed: $url"
    gh run view "$run" --repo "$fork" --log-failed | tail -n 300
    exit 1
fi
