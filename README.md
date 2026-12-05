# My multi-host NixOS configuration

This is mostly a reminder to myself so I don't forget how to use it.

## Updating

Run `./update.sh` to update public inputs.

## Build on other PC

1. Run `nh os build -d never . -- --store ssh-ng://<remote-host> --eval-store auto --print-out-paths`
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

## Adding a secret

Needs the Yubikey and `sops` (in `nix develop`). Never put a secret's value
in Nix; only pass its path (`/run/secrets/...`) to `...File` options.

**To an existing file**, e.g. `modules/services/ups/secrets.yaml`:

1. `sops modules/services/ups/secrets.yaml`, add `api-token: <value>`, save.
2. Declare it in the service's module and use its path:

   ```nix
   sops.secrets."ups/api-token" = {
     sopsFile = ./secrets.yaml;
     key = "api-token";
   };
   # config.sops.secrets."ups/api-token".path
   ```

**In a new file**, e.g. for a service `foo`:

1. Add a rule to `.sops.yaml` for who may decrypt it:

   ```yaml
   - path_regex: modules/services/foo/secrets\.yaml$
     key_groups:
       - pgp: [*admin]
         age: [*ron-desktop, *ron-laptop]
   ```

2. `sops modules/services/foo/secrets.yaml`, add `key: value` lines, save.
3. Declare and use it as above, then `git add` the new file.

To let another host read an existing file, add it to the file's rule in
`.sops.yaml`, then run `sops updatekeys <file>`.
