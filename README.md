# My multi-host NixOS configuration

This is mostly a reminder to myself so I don't forget how to use it.

## Updating

Run `./update.sh` to update public inputs.

## Build on other PC

1. Run `nh os build -d never -H <local-host> . -- --store ssh-ng://<remote-host> --eval-store auto --print-out-paths`
1. run `nix copy --no-check-sigs --from ssh://<remote host> /nix/store/path/printed/above`
1. run `./deploy.sh`

## Raspberry Pis

To install rpis with their host keys:

```sh
support/rpi-sdimage.sh home-pi /dev/sdX   # build, flash, then add the host key
support/rpi-deploy.sh home-pi             # later updates over SSH
```

## Installing

See installer directory.
