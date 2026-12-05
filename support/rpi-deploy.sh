#!/usr/bin/env bash
# Deploy a Pi's config over SSH: support/rpi-deploy.sh <host>
set -euo pipefail
cd "$(dirname "$0")/.."

# Pretty build logs
nh os build -H "$1" .
# The Pi decrypts its secrets with its host key, so it must be in place
# before switching. Does nothing once it is.
installer/restore-host-key.sh "$1"
# For some reason nh doesn't work, so use nixos-rebuild to apply the configuration
nixos-rebuild switch --flake ".#$1" --target-host "$1" --sudo
