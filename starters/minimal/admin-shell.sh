#!/usr/bin/env bash
# Root shell in the container, for maintenance only.
#
# This is the one way in as root, and it works only from the host, through
# Docker: whoever can run this can already change the image, so it is not an
# escalation path an agent has. Agents inside the container get no sudo (see
# rootfs/usr/local/bin/sudo).
set -euo pipefail
cd "$(dirname "$0")"

exec docker compose exec --user root dev bash --login
