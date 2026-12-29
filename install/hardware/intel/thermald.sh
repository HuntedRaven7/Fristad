# Enable thermald for Intel laptops (Sandy Bridge and newer)
# Thermald is useful for Intel Sandy Bridge (2nd gen Core, model 42/45) and newer CPUs,
# except ThinkPads with Lenovo DYTC lapmode where thermald refuses to run.

if fristad-hw-intel && [[ ! -e /sys/devices/platform/thinkpad_acpi/dytc_lapmode ]]; then
  # Check if Sandy Bridge or newer (model >= 42). Sandy Bridge: model 42 (mobile), 45 (desktop)
  cpu_model=$(grep -m1 "^model\s*:" /proc/cpuinfo 2>/dev/null | cut -d: -f2 | tr -d ' ')
  cpu_model=${cpu_model:-0}
  if ((cpu_model >= 42)) && fristad-battery-present; then
    if [[ -n ${FRISTAD_PKG_QUEUE_FILE:-} && -n ${FRISTAD_SERVICE_QUEUE_FILE:-} ]]; then
      FRISTAD_PKG_DEFER=1 fristad-pkg-add thermald
      printf '%s\n' thermald.service >>"$FRISTAD_SERVICE_QUEUE_FILE"
    else
      fristad-pkg-add thermald
      sudo systemctl enable thermald.service
    fi
  fi
fi
