#!/bin/sh
# Prints, one per line, the tags that a build of a Git ref publishes for
# every bot image. The first line is the main tag: the architecture images
# are pushed as <main tag>-x86_64 and -aarch64.
#
#   scripts/image-tags.sh branch main        latest
#   scripts/image-tags.sh branch <name>      <name>       (ci-* branches)
#   scripts/image-tags.sh tag X.Y.Z          X.Y.Z        (a release)
#   scripts/image-tags.sh tag X.Y.Z-<label>  X.Y.Z-<label> and early-access
#
# The build workflow also pushes the commit SHA. Any other tag is refused.
set -eu

usage='Usage: scripts/image-tags.sh branch|tag NAME'
kind=${1:?$usage}
name=${2:?$usage}

case "$kind" in
    branch)
        if [ "$name" = main ]; then echo latest; else printf '%s\n' "$name"; fi ;;
    tag)
        case "$name" in *"
"*) name=; esac # one line only
        release=$(printf '%s\n' "$name" | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' || true)
        early=$(printf '%s\n' "$name" | grep -E '^[0-9]+\.[0-9]+\.[0-9]+-[A-Za-z0-9][A-Za-z0-9._-]*$' || true)
        if [ -n "$release" ]; then
            printf '%s\n' "$release"
        elif [ -n "$early" ]; then
            printf '%s\n' "$early" early-access
        else
            printf 'image-tags: %s is not X.Y.Z or X.Y.Z-<label>\n' "$2" >&2
            exit 1
        fi ;;
    *)
        printf 'image-tags: unknown ref kind %s\n%s\n' "$kind" "$usage" >&2
        exit 2 ;;
esac
