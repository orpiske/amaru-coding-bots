#!/bin/sh
# Checks every bot folder under bots/ for the layout the build expects.
#
# Each bots/<name>/ must have a Containerfile, amaru.yaml, project.yaml and
# README.md, and:
# - <name> is lowercase letters, digits and dashes (it becomes the image name);
# - the Containerfile declares `ARG BASE_IMAGE=...`, builds its final stage
#   FROM ${BASE_IMAGE}, and copies amaru.yaml and project.yaml to /config/;
# - amaru.yaml and project.yaml parse, amaru.yaml has a state_dir and lists
#   project.yaml, the project's agent is defined in amaru.yaml, and the
#   project has a repo, an intake label or assignee, and checks;
# - no image ships an agent CLI: the Containerfile does not install
#   @openai/codex, @anthropic-ai/claude-code or @ibm/bob (they are
#   installed from the web interface's Agents > Runtimes page, into the home volume),
#   and amaru.yaml defines an agent with driver codex, one with driver
#   claude and one with driver bob;
# - the image keeps the base image's user, amaru (home /home/amaru), and
#   state_dir is inside that home, where the volume is mounted;
# - the web interface listens on 0.0.0.0:8765 (web.listen) and the
#   Containerfile EXPOSEs 8765: every bot uses the same container port, and
#   the host port is picked at run time with -p.
#
# It checks the layout only. CI builds the images, and Amaru Light checks
# every key when the daemon starts. Needs yq v4 (github.com/mikefarah/yq).
set -eu

cd "$(dirname "$0")/.."

YQ=${YQ:-yq}
if ! "$YQ" --version 2>/dev/null | grep -q 'mikefarah'; then
    echo "check-bots: needs yq v4 from https://github.com/mikefarah/yq (set YQ=<path> to point at it)" >&2
    exit 2
fi

errors=0
fail() {
    echo "error: $*" >&2
    errors=$((errors + 1))
}

WEB_PORT=8765
found=0
ok=''
for dir in bots/*/; do
    [ -d "$dir" ] || continue
    found=1
    dir=${dir%/}
    name=${dir#bots/}

    echo "$name" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' \
        || fail "$dir: the name must be lowercase letters, digits and dashes"

    missing=0
    for f in Containerfile amaru.yaml project.yaml README.md; do
        if [ ! -f "$dir/$f" ]; then
            fail "$dir: $f is missing"
            missing=1
        fi
    done
    [ "$missing" -eq 0 ] || continue

    cf=$dir/Containerfile
    grep -Eq '^ARG BASE_IMAGE=[^ ]+' "$cf" \
        || fail "$cf: needs 'ARG BASE_IMAGE=<default>' before FROM"
    # shellcheck disable=SC2016 # a literal ${BASE_IMAGE}
    [ "$(grep -E '^FROM ' "$cf" | tail -n 1 | sed 's/[[:space:]]*$//')" = 'FROM ${BASE_IMAGE}' ] \
        || fail "$cf: the final stage must be 'FROM \${BASE_IMAGE}'"
    grep -Eq '^COPY .*amaru\.yaml.*project\.yaml.*[[:space:]]/config/[[:space:]]*$' "$cf" \
        || fail "$cf: must COPY amaru.yaml project.yaml /config/"
    # No image ships an agent CLI: their licenses differ, and IBM Bob's
    # grants no right to redistribute it. They are installed from the
    # web interface's Agents > Runtimes page instead.
    for pkg in @openai/codex @anthropic-ai/claude-code @ibm/bob; do
        if grep -q "$pkg" "$cf"; then
            fail "$cf: must not install $pkg (agent CLIs are installed from the Agents > Runtimes page)"
        fi
    done

    # The base image's user is amaru, home /home/amaru (amaru-light#61);
    # mini-amaru no longer exists there. Only comments and the link that
    # keeps old volumes' paths working may name it.
    if grep -v '^[[:space:]]*#' "$cf" | grep -v '^RUN ln -s /home/amaru /home/mini-amaru$' | grep -q 'mini-amaru'; then
        fail "$cf: the base image's user is amaru (home /home/amaru), not mini-amaru"
    fi

    daemon=$dir/amaru.yaml
    project=$dir/project.yaml
    parsed=1
    for y in "$daemon" "$project"; do
        if ! "$YQ" -e 'tag == "!!map"' "$y" >/dev/null 2>&1; then
            fail "$y: does not parse as a YAML mapping"
            parsed=0
        fi
    done
    [ "$parsed" -eq 1 ] || continue

    state_dir=$("$YQ" '.state_dir // ""' "$daemon")
    case "$state_dir" in
        /home/amaru/?*) ;;
        *) fail "$daemon: state_dir must be inside the home volume, under /home/amaru/ (got '$state_dir')" ;;
    esac
    "$YQ" -e '.projects[] | select(. == "project.yaml")' "$daemon" >/dev/null 2>&1 \
        || fail "$daemon: projects must list project.yaml"

    for driver in codex claude bob; do
        "$YQ" -e ".agents[] | select(.driver == \"$driver\")" "$daemon" >/dev/null 2>&1 \
            || fail "$daemon: needs an agent with driver $driver (every bot defines Codex, Claude Code and IBM Bob)"
    done
    # amaru-light#72: a runtime names no model, and the daemon refuses to
    # start when one does. The model is set on an agent profile instead.
    with_model=$("$YQ" '.agents // {} | to_entries | .[] | select(.value | has("model")) | .key' "$daemon")
    for a in $with_model; do
        fail "$daemon: agent '$a' sets model; a runtime names no model (set it on an agent profile on the web page)"
    done

    agent=$("$YQ" '.agent // ""' "$project")
    if [ -z "$agent" ]; then
        fail "$project: agent is missing"
    elif ! "$YQ" -e ".agents | has(\"$agent\")" "$daemon" >/dev/null 2>&1; then
        fail "$project: agent '$agent' is not defined in $daemon"
    fi

    "$YQ" '.repo // ""' "$project" | grep -Eq '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' \
        || fail "$project: repo must be owner/name"
    "$YQ" -e '(.intake.labels // [] | length) > 0 or (.intake.assignee // "") != ""' "$project" >/dev/null 2>&1 \
        || fail "$project: intake needs labels, an assignee or both"
    "$YQ" -e '(.checks // [] | length) > 0' "$project" >/dev/null 2>&1 \
        || fail "$project: no checks are defined"

    listen=$("$YQ" '.web.listen // ""' "$daemon")
    [ "$listen" = "0.0.0.0:$WEB_PORT" ] \
        || fail "$daemon: web.listen must be 0.0.0.0:$WEB_PORT (got '$listen'); pick the host port with -p"
    grep -Eq "^EXPOSE[[:space:]]+$WEB_PORT([[:space:]]|\$)" "$cf" \
        || fail "$cf: must EXPOSE $WEB_PORT"
    ok="$ok $name"
done

[ "$found" -eq 1 ] || fail "bots/: no bots found"

if [ "$errors" -gt 0 ]; then
    echo "$errors problem(s) found" >&2
    exit 1
fi
for name in $ok; do
    echo "ok  $name"
done
