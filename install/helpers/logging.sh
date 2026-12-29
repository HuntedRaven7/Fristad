fristad_log_to_stdout() {
  [[ ${FRISTAD_LOG_TO_STDOUT:-} == "1" || -z ${FRISTAD_INSTALL_LOG_FILE:-} ]]
}

fristad_log_line() {
  if fristad_log_to_stdout; then
    echo "$1"
  else
    echo "$1" >>"$FRISTAD_INSTALL_LOG_FILE"
  fi
}

fristad_log_timestamp() {
  printf -v "$1" '%(%Y-%m-%d %H:%M:%S)T' -1
}

start_install_log() {
  local start_time

  if ! fristad_log_to_stdout; then
    mkdir -p "$(dirname "$FRISTAD_INSTALL_LOG_FILE")"
    touch "$FRISTAD_INSTALL_LOG_FILE"
    chmod 666 "$FRISTAD_INSTALL_LOG_FILE" 2>/dev/null || true
  fi

  fristad_log_timestamp start_time
  export FRISTAD_START_TIME="${FRISTAD_START_TIME:-$start_time}"
  export FRISTAD_START_EPOCH="${FRISTAD_START_EPOCH:-$EPOCHSECONDS}"

  fristad_log_line "=== Fristad Setup Started: $FRISTAD_START_TIME ==="
}

stop_install_log() {
  local end_time end_epoch duration mins secs
  fristad_log_timestamp end_time
  end_epoch=$EPOCHSECONDS

  fristad_log_line "=== Fristad Setup Completed: $end_time ==="

  if [[ -n ${FRISTAD_START_EPOCH:-} ]]; then
    duration=$((end_epoch - FRISTAD_START_EPOCH))
    mins=$((duration / 60))
    secs=$((duration % 60))
    fristad_log_line "Fristad setup: ${mins}m ${secs}s"
  fi
}

fristad_leaf_platform() {
  local -n _platform_out="$2"

  case "$1" in
    hardware/amd/* | \
      hardware/intel/* | \
      hardware/apple/* | \
      hardware/asus-rog.sh | \
      hardware/framework16.sh | \
      hardware/framework/qmk-hid.sh | \
      hardware/surface.sh | \
      hardware/asus/fix-asus-ptl-display-backlight.sh | \
      hardware/asus/fix-asus-ptl-b9406-display.sh | \
      hardware/asus/fix-asus-ptl-b9406-touchpad.sh | \
      hardware/asus/fix-z13-touchpad.sh | \
      hardware/hp/fix-hp-zbook-ultra-g3a-sleep.sh | \
      hardware/hp/fix-hp-zbook-ultra-g3a-display.sh | \
      hardware/lenovo/fix-yoga-pro7-bass-speakers.sh | \
      hardware/fix-bcm43xx.sh | \
      hardware/fix-surface-keyboard.sh | \
      user/hardware/asus/fix-audio-mixer.sh | \
      user/hardware/asus/fix-mic.sh | \
      user/hardware/framework/fix-f13-amd-audio-input.sh | \
      user/hardware/dell/xps13-text-scaling.sh)
      _platform_out=x86
      return 0
      ;;
    hardware/gb10/* | \
      hardware/nvidia/dgx-spark-boot.sh)
      _platform_out=aarch64-gb10
      return 0
      ;;
    hardware/n1x.sh | \
      hardware/fix-n1x-gpu-memory.sh | \
      hardware/asus/fix-asus-proart-p14-speakers.sh | \
      hardware/asus/fix-asus-proart-p16-speakers.sh)
      _platform_out=aarch64-n1x
      return 0
      ;;
    hardware/raspberrypi/* | \
      hardware/radxa/*)
      _platform_out=aarch64
      return 0
      ;;
    hardware/qualcomm/* | \
      hardware/anduril/* | \
      hardware/acer/fix-acer-aspire-16-ai-speakers.sh | \
      hardware/acer/fix-acer-aspire-16-ai-boot.sh | \
      hardware/asus/fix-asus-zenbook-a16-speakers.sh | \
      hardware/asus/fix-asus-zenbook-a16-boot.sh | \
      hardware/asus/fix-asus-zenbook-a16-nvme.sh | \
      hardware/asus/fix-asus-zenbook-a16-firmware.sh | \
      hardware/asus/fix-asus-zenbook-14-ux3480qa-audio.sh | \
      hardware/asus/fix-asus-zenbook-14-ux3480qa-boot.sh | \
      hardware/asus/fix-asus-zenbook-14-ux3480qa-power.sh | \
      hardware/asus/fix-asus-zenbook-a14-boot.sh | \
      hardware/asus/fix-asus-zenbook-a14-ux3407na-boot.sh | \
      hardware/asus/fix-asus-zenbook-a14-ux3407na-camera.sh | \
      hardware/asus/fix-asus-proart-pz13-speakers.sh | \
      hardware/asus/vivobook-s14.sh | \
      hardware/asus/fix-asus-vivobook-s15-boot.sh | \
      hardware/asus/fix-asus-vivobook-s16-boot.sh | \
      hardware/hp/fix-hp-omnibook-3-16-ct0-boot.sh | \
      hardware/hp/fix-hp-omnibook-3-speakers.sh | \
      hardware/hp/fix-hp-omnibook-3-16-ct0-speakers.sh | \
      hardware/hp/fix-hp-omnibook-5-sleep.sh | \
      hardware/hp/fix-hp-omnibook-ultra-14-speakers.sh | \
      hardware/hp/fix-hp-omnibook-ultra-14-sleep.sh | \
      hardware/hp/fix-hp-omnibook-x14-boot.sh | \
      hardware/hp/fix-hp-omnibook-x14-kr1-sleep.sh | \
      hardware/lenovo/fix-lenovo-ideacentre-mini-boot.sh | \
      hardware/lenovo/yoga-slim7x.sh | \
      hardware/lenovo/thinkpad-t14s-camera.sh | \
      hardware/lenovo/ideapad-slim-5x.sh | \
      hardware/microsoft/surface-pro-11.sh | \
      hardware/microsoft/fix-surface-pro-11-boot.sh | \
      hardware/microsoft/surface-pro-12th-edition.sh | \
      hardware/microsoft/surface-pro-12.sh | \
      hardware/microsoft/surface-laptop-7.sh | \
      hardware/microsoft/surface-laptop8.sh | \
      hardware/samsung/galaxy-book4-edge-14.sh | \
      user/hardware/qualcomm/video-decode.sh)
      _platform_out=aarch64-qualcomm
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

fristad_skip_leaf() {
  local install_root="${FRISTAD_INSTALL:-}"
  [[ -n $install_root ]] || return 1
  local rel="${1#"${install_root%/}/"}"
  local required=""

  fristad_leaf_platform "$rel" required || return 1

  if [[ -z ${_fristad_hw_platform:-} ]]; then
    if ! fristad-hw-aarch64; then
      _fristad_hw_platform=x86
    else
      _fristad_hw_platform=$(fristad-hw-platform 2>/dev/null || echo aarch64)
    fi
  fi

  [[ $_fristad_hw_platform != "$required" ]]
}

run_logged() {
  local script="$1"
  local exit_code errexit_was_set=0 ts

  if fristad_skip_leaf "$script"; then
    return 0
  fi

  fristad_log_timestamp ts
  fristad_log_line "[$ts] Starting: $script"

  case $- in
    *e*)
      errexit_was_set=1
      set +e
      ;;
  esac

  local runner=(bash -eE)
  if [[ ${FRISTAD_INSTALL_DEBUG:-} == "1" ]]; then
    runner=(bash -x -eE)
  fi

  if fristad_log_to_stdout; then
    PS4='+ ${BASH_SOURCE[0]##*/}:${LINENO}:${FUNCNAME[0]:-main}: ' \
      "${runner[@]}" -c 'source "$1"' bash "$script" </dev/null 2>&1
  else
    PS4='+ ${BASH_SOURCE[0]##*/}:${LINENO}:${FUNCNAME[0]:-main}: ' \
      "${runner[@]}" -c 'source "$1"' bash "$script" </dev/null >>"$FRISTAD_INSTALL_LOG_FILE" 2>&1
  fi

  exit_code=$?
  (( errexit_was_set )) && set -e

  fristad_log_timestamp ts
  if (( exit_code == 0 )); then
    fristad_log_line "[$ts] Completed: $script"
  else
    fristad_log_line "[$ts] Failed: $script (exit code: $exit_code)"
  fi

  return $exit_code
}
