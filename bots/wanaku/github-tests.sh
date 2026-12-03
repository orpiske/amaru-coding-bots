#!/bin/sh
# Verify a branch of the tests repository on GitHub, the only verification
# its integration tests accept: push the ticket's commit to a branch of its
# own in the bot's fork, start the workflow on it, wait for it to pass, and
# comment the result.
#
#   github-tests.sh [--repo-input NAME] [--ref-input NAME] [--ref sha|branch]
#                   <fork owner/name> <workflow file> <source owner/name> [-f input=value ...]
#
# <source> is the repository whose issue or pull request asked for the tests
# (tickets_from). The result goes there as a comment, and on the tests pull
# request once it exists.
#
# The tests run against the code that asked for them: for a pull request,
# its head (from its fork when it comes from one); for an issue, or a pull
# request that is merged already, the source's default branch. The workflow
# gets that code through two of its inputs: --repo-input names the one that
# takes the owner/name of the repository, --ref-input the one that takes the
# revision, a commit (--ref sha, the default) or a branch name (--ref branch,
# for a workflow that clones with --branch).
#
# Started again before the run it started reported, as after a container
# restart, it follows that run instead of starting another.
#
# Runs as a project check, in the ticket's worktree. Needs GH_TOKEN and
# GitHub Actions turned on in the fork.
set -eu

repo_input=""
ref_input=""
ref_kind=sha
while [ $# -gt 0 ]; do
    case "$1" in
        --repo-input) repo_input=$2; shift 2 ;;
        --ref-input) ref_input=$2; shift 2 ;;
        --ref)
            case "$2" in sha | branch) ref_kind=$2 ;; *) echo "github-tests: --ref takes sha or branch" >&2; exit 2 ;; esac
            shift 2 ;;
        --) shift; break ;;
        *) break ;;
    esac
done
[ $# -ge 3 ] || { echo "usage: github-tests.sh [--repo-input NAME] [--ref-input NAME] [--ref sha|branch] <fork> <workflow> <source> [-f input=value ...]" >&2; exit 2; }

fork=$1
workflow=$2
source=$3
shift 3

ticket_branch=$(git branch --show-current)
[ -n "$ticket_branch" ] || { echo "github-tests: not on a branch" >&2; exit 1; }

# The item that asked for the tests: its number starts the branch name after
# the prefix, as in amaru/42-title.
number=$(printf '%s\n' "$ticket_branch" | sed -E 's#^.*/##; s#^([0-9]+)-.*$#\1#')
case "$number" in '' | *[!0-9]*) number="" ;; esac

# The code under test. A lookup that fails fails the check: testing main by
# mistake would report on the wrong code.
code_repo=$source
code_ref=""
is_pr=false
head_sha=""
if [ -n "$number" ]; then
    is_pr=$(gh api "repos/$source/issues/$number" --jq '.pull_request != null')
fi
if [ "$is_pr" = true ]; then
    pr=$(gh api "repos/$source/pulls/$number" \
        --jq '[(.merged_at != null), (.head.repo.full_name // "-"), .head.ref, .head.sha] | map(tostring) | join(" ")')
    read -r merged head_repo head_ref head_sha <<END
$pr
END
    if [ "$merged" = true ]; then
        echo "$source#$number is merged: testing $source's default branch"
    elif [ "$head_repo" = - ]; then
        echo "github-tests: the head repository of $source#$number is gone" >&2
        exit 1
    else
        code_repo=$head_repo
        if [ "$ref_kind" = branch ]; then code_ref=$head_ref; else code_ref=$head_sha; fi
        echo "$source#$number is a pull request: testing $head_repo@$head_ref ($head_sha)"
    fi
fi
if [ -z "$code_ref" ]; then
    code_ref=$(gh api "repos/$source" --jq .default_branch)
fi
[ -z "$repo_input" ] || set -- "$@" -f "$repo_input=$code_repo"
[ -z "$ref_input" ] || set -- "$@" -f "$ref_input=$code_ref"

# A branch of the check's own, never the ticket's: the daemon pushes that
# one, and refuses to overwrite it when it moved since its last push.
branch="amaru-check/$ticket_branch"
head=$(git rev-parse HEAD)

# The workflow run of this check, if it already started one: started again
# after the container restarted, the check follows that run instead of
# starting another. The run is kept in the worktree's git directory until its
# result is reported, and only for the same commits and inputs.
state=$(git rev-parse --path-format=absolute --git-path \
    "amaru-github-tests/$(printf '%s' "$workflow" | tr -c 'A-Za-z0-9._-' _)")
mkdir -p "$(dirname "$state")"
key="$fork $workflow $head $code_repo $code_ref $head_sha $*"
since=""
run=""
save() { printf '%s\n%s\n%s\n%s\n' "$key" "$since" "$run" "${1:-}" >"$state"; }
find_run() {
    gh run list --repo "$fork" --workflow "$workflow" --branch "$branch" \
        --event workflow_dispatch --created ">=$since" --commit "$head" --limit 1 \
        --json databaseId --jq '.[0].databaseId // empty'
}
if [ -f "$state" ] && [ "$(sed -n 1p "$state")" = "$key" ] && [ -z "$(sed -n 4p "$state")" ]; then
    since=$(sed -n 2p "$state")
    run=$(sed -n 3p "$state")
    # Stopped between starting the run and finding it.
    [ -n "$run" ] || [ -z "$since" ] || run=$(find_run)
    if [ -n "$run" ]; then
        status=$(gh run view "$run" --repo "$fork" --json status,conclusion \
            --jq '.status + " " + .conclusion' || true)
        case "$status" in
            "completed success" | "completed failure") echo "the run this check started before ended: ${status#completed }" ;;
            completed* | "") run="" ;;
            *) echo "following the run this check started before: $status" ;;
        esac
    fi
fi

git push --quiet --force "https://github.com/$fork.git" "HEAD:refs/heads/$branch"
trap 'git push --quiet --delete "https://github.com/$fork.git" "$branch" >/dev/null 2>&1 || true' EXIT
if [ -z "$run" ]; then
    since=$(date -u +%Y-%m-%dT%H:%M:%SZ)
    save
    gh workflow run "$workflow" --repo "$fork" --ref "$branch" "$@"
    echo "started $workflow on $fork@$branch ($head) against $code_repo@$code_ref"
    tries=0
    while [ -z "$run" ] && [ "$tries" -lt 30 ]; do
        sleep 10
        tries=$((tries + 1))
        run=$(find_run)
    done
    [ -n "$run" ] || { echo "github-tests: the workflow run did not appear" >&2; exit 1; }
    save
fi
url=$(gh run view "$run" --repo "$fork" --json url --jq .url)
echo "waiting for $url"

# Comment the result on the item that asked for the tests and on the tests
# pull request, when there is one. A comment that fails does not fail the
# check.
report() {
    save "$1"
    upstream=$(gh api "repos/$fork" --jq '.parent.full_name // empty' 2>/dev/null || true)
    body="Amaru ran \`$workflow\` on the tests in ${upstream:-$fork} (branch \`$ticket_branch\`, commit ${head%"${head#???????}"}) against \`$code_repo@$code_ref\`: **$1**. $url"
    [ -z "$number" ] || gh api "repos/$source/issues/$number/comments" -f body="$body" >/dev/null 2>&1 || true
    [ -n "$upstream" ] || return 0
    pr=$(gh api "repos/$upstream/pulls?state=open&head=${fork%%/*}:$ticket_branch" \
        --jq '.[0].number // empty' 2>/dev/null || true)
    [ -z "$pr" ] || gh api "repos/$upstream/issues/$pr/comments" -f body="$body" >/dev/null 2>&1 || true
}

# Wait for the run to end, and judge it by its conclusion, not by how
# `gh run watch` exited: a dropped connection or an API error ends the watch
# early, and that must not fail a run that is still going. Watch again then,
# a few times.
conclusion=""
watches=0
while [ -z "$conclusion" ]; do
    gh run watch "$run" --repo "$fork" --interval 60 >/dev/null 2>&1 || true
    state=$(gh run view "$run" --repo "$fork" --json status,conclusion --jq '"\(.status) \(.conclusion)"' 2>/dev/null || true)
    case "$state" in
        "completed "*) conclusion=${state#completed } ;;
        *)
            watches=$((watches + 1))
            if [ "$watches" -ge 5 ]; then
                echo "github-tests: lost track of $url (${state:-no answer from GitHub})" >&2
                exit 1
            fi
            echo "the watch of $url ended early (${state:-no answer from GitHub}); watching again"
            sleep 30
            ;;
    esac
done

if [ "$conclusion" = success ]; then
    echo "passed: $url"
    report passed
else
    echo "failed ($conclusion): $url"
    report failed
    gh run view "$run" --repo "$fork" --log-failed | tail -n 300
    exit 1
fi
