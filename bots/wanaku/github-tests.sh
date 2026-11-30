#!/bin/sh
# Verify a branch of the tests repository on GitHub, the only verification
# its integration tests accept: push the ticket's commit to a branch of its
# own in the bot's fork, start the workflow on it, wait for it to pass, and
# comment the result.
#
#   github-tests.sh <fork owner/name> <workflow file> <source owner/name> [-f input=value ...]
#
# <source> is the repository whose issue or pull request asked for the tests
# (tickets_from). The result goes there as a comment, and on the tests pull
# request once it exists.
#
# Runs as a project check, in the ticket's worktree. Needs GH_TOKEN and
# GitHub Actions turned on in the fork.
set -eu

fork=$1
workflow=$2
source=$3
shift 3

ticket_branch=$(git branch --show-current)
[ -n "$ticket_branch" ] || { echo "github-tests: not on a branch" >&2; exit 1; }

# A branch of the check's own, never the ticket's: the daemon pushes that
# one, and refuses to overwrite it when it moved since its last push.
branch="amaru-check/$ticket_branch"
git push --quiet --force "https://github.com/$fork.git" "HEAD:refs/heads/$branch"
trap 'git push --quiet --delete "https://github.com/$fork.git" "$branch" >/dev/null 2>&1 || true' EXIT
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

# Comment the result on the item that asked for the tests (its number starts
# the branch name after the prefix, as in amaru/42-title) and on the tests
# pull request, when there is one. A comment that fails does not fail the
# check.
report() {
    upstream=$(gh api "repos/$fork" --jq '.parent.full_name // empty' 2>/dev/null || true)
    body="Amaru ran \`$workflow\` on the tests in ${upstream:-$fork} (branch \`$ticket_branch\`, commit ${head%"${head#???????}"}): **$1**. $url"
    number=$(printf '%s\n' "$ticket_branch" | sed -E 's#^.*/##; s#^([0-9]+)-.*$#\1#')
    case "$number" in
        '' | *[!0-9]*) ;;
        *) gh api "repos/$source/issues/$number/comments" -f body="$body" >/dev/null 2>&1 || true ;;
    esac
    [ -n "$upstream" ] || return 0
    pr=$(gh api "repos/$upstream/pulls?state=open&head=${fork%%/*}:$ticket_branch" \
        --jq '.[0].number // empty' 2>/dev/null || true)
    [ -z "$pr" ] || gh api "repos/$upstream/issues/$pr/comments" -f body="$body" >/dev/null 2>&1 || true
}

if gh run watch "$run" --repo "$fork" --exit-status --interval 60 >/dev/null; then
    echo "passed: $url"
    report passed
else
    echo "failed: $url"
    report failed
    gh run view "$run" --repo "$fork" --log-failed | tail -n 300
    exit 1
fi
