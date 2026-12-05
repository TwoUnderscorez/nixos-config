{inputs, ...}: {
  imports = [inputs.sops-nix.nixosModules.sops];

  # Secrets are sops-encrypted in the repo (recipients in /.sops.yaml) and
  # decrypted at activation into /run/secrets, so they never enter the Nix
  # store. Every host decrypts with its ed25519 SSH host key, whether or not
  # it runs sshd. The key is put in place when the host is installed and is
  # backed up in hosts/<host>/ssh-host-key.yaml (see installer/README.md).
  sops = {
    gnupg.sshKeyPaths = [];
    age.sshKeyPaths = ["/etc/ssh/ssh_host_ed25519_key"];
  };
}
