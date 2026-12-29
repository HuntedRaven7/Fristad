echo "Install the speaker tuning for XPS 2026 14/16"

# Speaker tunings are PipeWire filter-chain drop-ins gated on a hardware
# predicate, so this is a no-op on machines without one. The limiter is an LV2
# plugin and the graph will not instantiate without it.

if fristad-audio-tuning match >/dev/null 2>&1; then
  fristad-pkg-add lsp-plugins-lv2
  fristad-audio-tuning on
fi
