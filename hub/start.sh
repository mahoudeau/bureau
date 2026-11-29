#!/bin/sh
# Start wrapper for hosts whose site command is a shell line (common on shared
# Node hosting). Point the host's site command at this file:
#   sh /path/to/bureau/hub/start.sh
# The hub itself loads ./.env and maps a host-injected IP to its listen
# address (lib/env.js), so this only moves into the hub folder and starts it.
# `node server.js` does the same on any OS.
# Secrets (BUREAU_BOSS_TOKEN, BUREAU_TOKEN, BUREAU_OIDC_CLIENT_SECRET, the backup
# password) belong in hub/.env with mode 600, never in the repo. Keep them out of
# the host's environment settings too: some hosts write those into their logs
# every time the site starts (alwaysdata does). The host's settings are fine for
# the rest, like BUREAU_PUBLIC_URL.
cd "$(dirname "$0")" || exit 1
exec node server.js
