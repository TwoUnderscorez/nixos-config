# restart plasma commands

https://discuss.kde.org/t/are-kwin-crashes-on-wayland-still-expected-to-take-down-all-windows/13936
kwin_wayland_wrapper --replace &
plasmashell --replace &

# build on other PC

1. make sure configuration matches on local and remote
2. ssh to remote and `nh os build -H <local hostname> .`
3. run `readlink ./result` remember it and exit ssh.
4. run `nix copy --no-check-sigs --from ssh://<remote host> /nix/store/path/you/remember`
5. run `./deploy.sh`