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

  # Fristad ships x86_64 only; every hardware leaf in this tree is x86.
  case "$1" in
    hardware/* | user/hardware/*)
      _platform_out=x86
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

  [[ $(fristad-hw-platform) != "$required" ]]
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
