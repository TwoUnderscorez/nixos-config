#!/usr/bin/env bash
nix run github:nix-community/plasma-manager/trunk > ./users/$USER/plasma/plasma-config.nix
