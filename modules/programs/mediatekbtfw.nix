{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    mediatek-bt-firmware = {
      enable = lib.mkEnableOption "enables mediatek-bt-firmware";
      source = lib.mkOption {
        type = lib.types.enum ["linux-firmware-mr" "vendor-package"];
        default = "linux-firmware-mr";
        description = ''
          Where to get the firmware. Only the selected one is ever built.

          "linux-firmware-mr" takes the blob straight from linux-firmware
          MR !946. This is the default because it is the one actually in
          service, and it works: hci0 sets up in ~2.6s with no coredump.

          "vendor-package" extracts the blob from the motherboard vendor's
          Windows driver package, which ships firmware roughly a year newer.
          Kept ready but not in use. Switch to it if the MR blob ever starts
          crashing the controller, which looks like "Mediatek coredump end"
          followed by wmt timeouts and the USB device dropping off.

          Note the two sources leave you with different Wi-Fi/Bluetooth
          firmware pairings. That has not mattered in practice: the default
          runs a ~10 month gap between the two halves with no ill effect.
          The chip halves do share a power domain, but that coupling is
          about runtime PM, not firmware versions.
        '';
      };
      fw-dir = lib.mkOption {
        type = lib.types.str;
        default = "mt7927";
        description = ''
          The chip directory under mediatek/ that the kernel looks in. That is,
          if your dmesg says "Direct firmware load for mediatek/X/Y failed with
          error -2" then this is X.
        '';
      };
      fw-file = lib.mkOption {
        type = lib.types.str;
        default = "BT_RAM_CODE_MT6639_2_1_hdr.bin";
        description = ''
          The firmware file the kernel is asking for. That is, if your dmesg
          says "Direct firmware load for mediatek/X/Y failed with error -2"
          then this is Y.

          With source = "vendor-package" this is also the name looked up inside
          the driver package's firmware container, so it must match verbatim.
        '';
      };

      mr = {
        url-base = lib.mkOption {
          type = lib.types.str;
          default = "https://gitlab.com/jetm/linux-firmware/-/raw";
          description = "Base of the raw-file URL, without the rev or file path.";
        };
        rev = lib.mkOption {
          type = lib.types.str;
          default = "77ad2a92acf2ac3e5ea47432b43d925ff99db909";
          description = ''
            Commit in the linux-firmware fork carrying the blob: the single
            commit of MR !946, still a Draft pending MediaTek redistribution
            sign-off. Pin a commit, not a branch, so a force-push cannot change
            what you fetch.

            Delete this module once !946 merges and linux-firmware ships it.
          '';
        };
        hash = lib.mkOption {
          type = lib.types.str;
          default = "sha256-ZpxcmaDFnIXBKF09G4sxkVwtMTQaIkT07dy/1g/7vHY=";
          description = ''
            SRI hash of the blob. The default matches the 688341-byte
            BT_RAM_CODE_MT6639_2_1_hdr.bin of build 20250606201235.
          '';
        };
      };

      vendor = {
        url = lib.mkOption {
          type = lib.types.str;
          default = "https://dlcdnets.asus.com/pub/ASUS/mb/02BT/DRV_Bluetooth_MTK_MT7925_27_TP_W11_64_V111470610_20260706R.zip";
          description = ''
            The vendor's Windows Bluetooth driver package.

            Use the unsigned dlcdnets.asus.com host. The URL the support page
            hands you points at dlcdnta.asus.com and carries Signature/Expires
            query parameters that stop working within the hour; stripping the
            query and swapping the host yields the same bytes with no expiry.

            To update: take the newer package's filename from the board's
            support page, build the dlcdnets URL, and set the new hash.
          '';
        };
        hash = lib.mkOption {
          type = lib.types.str;
          default = "sha256-/AiJZvI1evZfFvSBeOBH+lU+1eq600vPDHq0ziAzQ1o=";
          description = ''
            SRI hash of the driver zip. The default matches the 7142068-byte
            20260706R package, whose MT6639 Bluetooth firmware is build
            20260611041233.
          '';
        };
        container = lib.mkOption {
          type = lib.types.str;
          default = "BT/mtkbt_v2.dat";
          description = ''
            Path, relative to the root of the unpacked driver zip, of the
            MediaTek firmware container. It starts with the magic "MTK-" and
            holds an index of 76-byte entries: 48-byte name, 16-byte build
            timestamp, then u32 offset and u32 size.
          '';
        };
      };
    };
  };

  config = lib.mkIf config.mediatek-bt-firmware.enable {
    hardware.firmware = let
      cfg = config.mediatek-bt-firmware;

      # Fetch the blob as published in the linux-firmware merge request.
      fromMergeRequest =
        pkgs.runCommand "mediatek-bt-firmware-mr" {
          pname = "mediatek-bt-firmware-mr";
          version = "0-unstable-2026-03-26";
        } ''
          install -Dm444 ${pkgs.fetchurl {
            url = "${cfg.mr.url-base}/${cfg.mr.rev}/mediatek/${cfg.fw-dir}/${cfg.fw-file}";
            inherit (cfg.mr) hash;
          }} $out/lib/firmware/mediatek/${cfg.fw-dir}/${cfg.fw-file}
        '';

      # Carve the blob out of the vendor's Windows driver package. Unused while
      # source = "linux-firmware-mr"; Nix never evaluates it in that case.
      fromVendorPackage = pkgs.stdenvNoCC.mkDerivation {
        pname = "mediatek-bt-firmware-vendor";
        version = "20260706R";

        src = pkgs.fetchurl {inherit (cfg.vendor) url hash;};

        nativeBuildInputs = with pkgs; [python3 unzip];

        dontUnpack = true;

        buildPhase = ''
          runHook preBuild

          unzip -q $src -d pkg
          python3 - <<'PYEOF'
          import struct

          blob = open("pkg/${cfg.vendor.container}", "rb").read()
          if blob[:4] != b"MTK-":
              raise SystemExit("unexpected container magic: %r" % blob[:4])

          count = struct.unpack_from("<H", blob, 4)[0]
          found = False
          for i in range(count):
              entry = 0x10 + i * 76
              name = blob[entry : entry + 48].split(b"\0")[0].decode()
              stamp = blob[entry + 48 : entry + 64].split(b"\0")[0].decode()
              off, size = struct.unpack_from("<II", blob, entry + 64)
              print("  %-38s %-16s off=%-9d size=%d" % (name, stamp, off, size))
              if name == "${cfg.fw-file}":
                  open("${cfg.fw-file}", "wb").write(blob[off : off + size])
                  found = True

          if not found:
              raise SystemExit("${cfg.fw-file} not present in ${cfg.vendor.container}")
          PYEOF

          runHook postBuild
        '';

        installPhase = ''
          runHook preInstall

          install -Dm444 ${cfg.fw-file} \
            $out/lib/firmware/mediatek/${cfg.fw-dir}/${cfg.fw-file}

          runHook postInstall
        '';
      };
    in [
      (
        if cfg.source == "linux-firmware-mr"
        then fromMergeRequest
        else fromVendorPackage
      )
    ];
  };
}
