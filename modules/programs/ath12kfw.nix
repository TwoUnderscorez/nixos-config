{
  pkgs,
  lib,
  config,
  ...
}: {
  options = {
    patched-ath12k-firmware = {
      enable = lib.mkEnableOption "enables patched-ath12k-firmware";
      fw-name = lib.mkOption {
        type = lib.types.str;
        description = ''
          The device name of your WiFi card. That is, if your dmesg says
          "failed to fetch board data for X from ath12k/Y" then this is X
        '';
      };
      fw-board2 = lib.mkOption {
        type = lib.types.str;
        description = ''
          The path to the board-2.bin you'd like to patch RELATIVE TO the
          ath12k folder. That is, if your dmesg says
          "failed to fetch board data for X from ath12k/Y" then this is Y.
        '';
      };
      fw-file = lib.mkOption {
        type = lib.types.str;
        description = ''
          This is the firmware file you'd like to use. To see a list of
          available files TODO.
        '';
      };
    };
  };

  config = lib.mkIf config.patched-ath12k-firmware.enable {
    hardware.firmware = with pkgs; let
      fw-name = config.patched-ath12k-firmware.fw-name;
      fw-board2 = config.patched-ath12k-firmware.fw-board2;
      fw-file = config.patched-ath12k-firmware.fw-file;
    in [
      (pkgs.stdenvNoCC.mkDerivation
        rec {
          pname = "patched-ath12k-firmware";
          version = "0-unstable-2026-08-31";

          src = pkgs.fetchgit {
            url = "https://git.codelinaro.org/clo/ath-firmware/ath12k-firmware.git";
            hash = "sha256-HxycNv1RUY3tA6uewwjImWH8/hqbtT4AQQMYZhHwMKs=";
            rev = "e358faa3533a5fd5d816e77dde58b49495a16b99";
          };

          bdecoder = pkgs.fetchurl {
            url = "https://raw.githubusercontent.com/qca/qca-swiss-army-knife/99ecb87c5f808e98096eeddd5d804eeb0cf51d18/tools/scripts/ath12k/ath12k-bdencoder";
            hash = "sha256-/cyNyWKNZ+UA1Jah3iLoLhNt3q7DJmnqGzrdk/KYBlI=";
          };

          fw-repo = pkgs.fetchurl {
            url = "https://raw.githubusercontent.com/qca/qca-swiss-army-knife/99ecb87c5f808e98096eeddd5d804eeb0cf51d18/tools/scripts/ath12k/ath12k-fw-repo";
            hash = "sha256-7NvmddwqLiVeB+A2moll1YFH1/0j8rTtgDXGtmJ6hIA=";
          };

          nativeBuildInputs = with pkgs; [
            python3
          ];

          buildPhase = ''
            mkdir board-2 && cd $_
            export RES_DIR=$PWD
            python3 $bdecoder --extract $src/${fw-board2}
            python3 << EOF
            import json
            with open('board-2.json', 'r') as f:
                board2 = json.load(f)
            data = '${fw-file}'
            name = '${fw-name}'
            for b in board2[0]['board']:
                if b['data'] == data:
                    b['names'].append(name)
            with open('board-2.json', 'w') as f:
                json.dump(board2, f)
            EOF
            python3 $bdecoder -c ./board-2.json -o patched-board-2.bin
          '';

          installPhase = ''
            runHook preInstall

            cd $src
            mkdir -p $out//lib/firmware
            python3 ${fw-repo} --install $out//lib/firmware
            cp $RES_DIR/patched-board-2.bin $out/lib/firmware/ath12k/${fw-board2}

            runHook postInstall
          '';
        })
    ];
  };
}
