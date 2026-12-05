{
  pkgs,
  lib,
  ...
}: {
  home.packages = [
    (
      pkgs.writeShellApplication {
        name = "waymon";
        runtimeInputs = with pkgs; [
          coreutils
          xdg-utils
          gnused
          jq
          wdisplays
          wlr-randr
        ];
        text =
          /*
          bash
          */
          ''
            #!/bin/sh

            self="$(basename "$0")"
            mode=""
            config_dir="$HOME/.local/share/$self/profiles"

            disable_mon() {
                wlr-randr --output "$1" --off
            }

            enable_mon() {
                res="$(echo "$1" | jq '.res')"
                fq="$(echo "$1" | jq '.fq')"
                pos="$(echo "$1" | jq '.pos')"
                scale="$(echo "$1" | jq '.scale')"
                tran="$(echo "$1" | jq '.tran')"

                # get rid of internal quotes
                eval "wlr-randr --output $2 --on --pos $pos --mode $res@$fq --scale $scale --transform $tran"
            }

            setup_mon() {
                if [ "$(echo "$1" | jq '.disable')" = "true" ]; then
                    disable_mon "$2"
                elif [ "$(echo "$1" | jq '.laptop')" = "true" ]; then
                    for f in /proc/acpi/button/lid/LID*/state; do
                        case "$(cat "$f")" in
                            *closed) disable_mon "$2" ;;
                            *) enable_mon "$1" "$2" ;;
                        esac
                        break
                    done
                else
                    enable_mon "$1" "$2"
                fi
            }

            reorder_monitors() {
                if [ -f "$filename" ]; then
                    config="$(cat "$filename")"
                    echo "$monitors" | jq -r '.[].serial' | while read -r m; do
                        mon_conf="$(echo "$config" | jq -r --arg m "$m" '.[] | select(.serial == $m)')"
                        name="$(echo "$monitors" | jq -r --arg m "$m" '.[] | select(.serial == $m) | .name')"
                        setup_mon "$mon_conf" "$name"
                    done
                fi
            }

            write_profile() {
                values="$(echo "$monitors" | jq -r 'reduce .[] as $i ([]; . + [{"model":$i.model,"serial":$i.serial,"res":"\($i.mode.width)x\($i.mode.height)","fq":$i.mode.refresh,"pos":"\($i.position.x),\($i.position.y)","scale":$i.scale,"tran":$i.transform,"disable":false,"laptop":false}])')"
                echo "$values" | jq | tee "$filename"
            }

            edit_mode() {
                xdg-open "$filename"
            }

            usage() {
                echo "usage: $self [options ..]

            config:
              location:  $config_dir
              format:    serial=settings...
              example:   SAMSUNG=preferred,auto,1,transform,1

            options:
              -a,--apply     apply configuration
              -e,--edit      edit current profile
              -h,--help      help
              -m,--manual    manual selection
              -w,--write     write current setting
              -v,--verbose   verbose"
              exit 1
            }

            while [ "$#" -gt 0 ]; do
              case "$1" in
                -a|--apply) mode="reorder_monitors"; shift ;;
                -e|--edit) mode="edit_mode"; shift ;;
                -h|--help) usage ;;
                -m|--manual) wdisplays && exit ;;
                -w|--write) mode="write_profile"; shift ;;
                -v|--verbose) set -x; shift ;;
              esac
            done

            [ -z "$mode" ] && usage

            # make sure config dir exist
            mkdir -p "$config_dir"

            # get info
            monitors="$(wlr-randr --json | jq '[.[] | .serial = (if .serial == null then "builtin" else .serial end) | .mode = ((.modes | map(select(.current)) | first) // (.modes | first)) | del(.modes)]')"
            profile="$(echo "$monitors" | jq -r '.[].serial' | sort | tr '\n' ',' | sed 's/.$//' | sha256sum | cut -d ' ' -f1)"
            filename="$config_dir/$profile"

            [ -n "$mode" ] && eval "$mode"

          '';
      }
    )
  ];
}
