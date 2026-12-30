#!/bin/sh
# Checks every bot folder under bots/ for the layout the build expects.
#
# Each bots/<name>/ must have a Containerfile, amaru.yaml, amaru-config.yaml,
# project.yaml and README.md, and:
# - <name> is lowercase letters, digits and dashes (it becomes the image name);
# - the Containerfile declares `ARG BASE_IMAGE=...`, builds its final stage
#   FROM ${BASE_IMAGE}, and copies the three YAML files to /config/;
# - the YAML files parse; amaru.yaml has a state_dir and none of the settings
#   that belong in the database (agents, projects, policy);
#   the project's agent is a runtime in amaru-config.yaml; and the project has
#   a repo, an intake label or assignee, and checks. A second project is an
#   entry under projects in amaru-config.yaml, with the same rules;
# - no image ships an agent CLI: the Containerfile does not install
#   @openai/codex, @anthropic-ai/claude-code or @ibm/bob (they are
#   installed from the web interface's Agents > Runtimes page, into the home volume),
#   and amaru-config.yaml defines a runtime with driver codex, one with
#   driver claude and one with driver bob;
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

# check_project <file> <expression> <name>: the project at <expression> in
# <file>. Its agent must be a runtime in $config.
check_project() {
    p_agent=$("$YQ" "$2 | .agent // \"\"" "$1")
    if [ -z "$p_agent" ]; then
        fail "$3: agent is missing"
    elif ! "$YQ" -e ".runtimes | has(\"$p_agent\")" "$config" >/dev/null 2>&1; then
        fail "$3: agent '$p_agent' is not a runtime in $config"
    fi

    "$YQ" "$2 | .repo // \"\"" "$1" | grep -Eq '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' \
        || fail "$3: repo must be owner/name"
    "$YQ" -e "$2 | (.intake.labels // [] | length) > 0 or (.intake.assignee // \"\") != \"\"" "$1" >/dev/null 2>&1 \
        || fail "$3: intake needs labels, an assignee or both"
    "$YQ" -e "$2 | (.checks // [] | length) > 0" "$1" >/dev/null 2>&1 \
        || fail "$3: no checks are defined"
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
    for f in Containerfile amaru.yaml amaru-config.yaml project.yaml README.md; do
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
    grep -Eq '^COPY .*amaru\.yaml.*amaru-config\.yaml.*project\.yaml.*[[:space:]]/config/[[:space:]]*$' "$cf" \
        || fail "$cf: must COPY amaru.yaml amaru-config.yaml project.yaml /config/"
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
    config=$dir/amaru-config.yaml
    project=$dir/project.yaml
    parsed=1
    for y in "$daemon" "$config" "$project"; do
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
    # amaru-light#624: the daemon file says how the daemon starts. What it
    # works with goes into the database from amaru-config.yaml and
    # project.yaml, which the image applies at each start; Amaru Light is
    # about to refuse these keys in the daemon file.
    for key in agents projects poll_interval max_parallel bot_login; do
        if "$YQ" -e "has(\"$key\")" "$daemon" >/dev/null 2>&1; then
            fail "$daemon: $key belongs in amaru-config.yaml (agents are its runtimes, the policy keys go under policy)"
        fi
    done
    [ -n "$("$YQ" '.policy.bot_login // ""' "$config")" ] \
        || fail "$config: policy.bot_login is missing"

    for driver in codex claude bob; do
        "$YQ" -e ".runtimes[] | select(.driver == \"$driver\")" "$config" >/dev/null 2>&1 \
            || fail "$config: needs a runtime with driver $driver (every bot defines Codex, Claude Code and IBM Bob)"
    done
    # amaru-light#72: a runtime names no model, and the daemon refuses to
    # start when one does. The model is set on an agent profile instead.
    with_model=$("$YQ" '.runtimes // {} | to_entries | .[] | select(.value | has("model")) | .key' "$config")
    for a in $with_model; do
        fail "$config: runtime '$a' sets model; a runtime names no model (set it on an agent profile on the web page)"
    done

    check_project "$project" . "$project"
    # The image applies no other project file, so a second project is an
    # entry in amaru-config.yaml.
    count=$("$YQ" '.projects // [] | length' "$config")
    i=0
    while [ "$i" -lt "$count" ]; do
        check_project "$config" ".projects[$i]" "$config: projects[$i]"
        i=$((i + 1))
    done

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
