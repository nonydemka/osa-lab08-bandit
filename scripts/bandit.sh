#!/usr/bin/env bash
# Lab 8 -- connect to an OverTheWire Bandit level.
#
#   ./bandit.sh <level>
#
# <level> is a whole number 0..34. The password is typed at the SSH prompt;
# this script never stores or prints it.
# BANDIT_DRY_RUN=1 ./bandit.sh 5   prints the ssh command instead of running it.
set -euo pipefail

readonly HOST="bandit.labs.overthewire.org"
readonly PORT=2220
readonly MAX_LEVEL=34

trap 'echo "bandit.sh: failed at line $LINENO" >&2' ERR

usage() {
    echo "usage: $(basename "$0") <level>   (level is a number from 0 to $MAX_LEVEL)" >&2
}

if [[ $# -ne 1 ]]; then
    echo "bandit.sh: expected exactly one argument, the level number; got $#." >&2
    usage
    exit 2
fi

level="$1"

if ! [[ "$level" =~ ^[0-9]+$ ]]; then
    echo "bandit.sh: '$level' is not a level number. Use digits only, e.g. 5." >&2
    usage
    exit 2
fi

# strip leading zeros so "07" means level 7, not octal
level=$((10#$level))

if (( level > MAX_LEVEL )); then
    echo "bandit.sh: level $level does not exist; Bandit goes from 0 to $MAX_LEVEL." >&2
    exit 2
fi

user="bandit${level}"
cmd=(ssh -p "$PORT" "${user}@${HOST}")

echo "Connecting to level ${level} as ${user} on ${HOST}:${PORT} ..."
if [[ "${BANDIT_DRY_RUN:-0}" == "1" ]]; then
    echo "dry run: ${cmd[*]}"
    exit 0
fi
exec "${cmd[@]}"
