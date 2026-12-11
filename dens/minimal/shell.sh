#!/usr/bin/env bash
# Enter the container as the dev user, in a login shell.
#
# The container has no terminal emulator and no terminfo entry for every
# terminal: Ghostty's xterm-ghostty, for example, is newer than Ubuntu 24.04's
# ncurses-term. Ask the container whether it knows this TERM and fall back if it
# does not, so TUIs start instead of printing "unknown terminal".
#
# COLORTERM is passed through so programs can detect truecolor.
set -euo pipefail
cd "$(dirname "$0")"

term="${TERM:-xterm-256color}"

if ! docker compose exec --no-TTY dev infocmp "$term" >/dev/null 2>&1; then
  echo "shell.sh: '$term' is not known inside the container, using xterm-256color" >&2
  term="xterm-256color"
fi

exec docker compose exec \
  --user dev \
  --env "TERM=$term" \
  --env "COLORTERM=${COLORTERM:-truecolor}" \
  dev bash --login
