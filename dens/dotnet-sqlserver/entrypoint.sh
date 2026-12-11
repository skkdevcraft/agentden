#!/bin/sh
# Container entrypoint. Runs as the dev user, then hands over to the command.
#
# Two pieces of per-start work, both because a volume replaces a directory the
# image filled in and both cheap enough to run every time:
#   1. the agent skills (A8), which ~/.local/state stamps;
#   2. Herdr's Pi integration, which is a file inside ~/.pi.
# Failures are warnings: nothing here may stop the container from starting.
set -eu

# The runtime sets HOME from the passwd entry; fall back in case it did not.
HOME="${HOME:-/home/dev}"
export HOME

if [ -x /usr/local/bin/install-skills ]; then
  /usr/local/bin/install-skills || printf '%s\n' \
    "entrypoint: install-skills failed; starting anyway" >&2
fi

# Herdr writes an extension into ~/.pi/agent/extensions so it can show each
# agent's state. ~/.pi is a volume, so the copy baked into the image is hidden
# once the volume exists; reinstall it. Idempotent and needs no network.
if command -v herdr >/dev/null 2>&1 && [ -d "$HOME/.pi/agent/extensions" ]; then
  herdr integration install pi >/dev/null 2>&1 || printf '%s\n' \
    "entrypoint: could not install the Herdr Pi integration; starting anyway" >&2
fi

exec "$@"
