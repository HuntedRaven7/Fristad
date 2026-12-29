import QtQuick
import qs.Commons

// Static table of the shell's built-in components. There is no manifest
// scanning, no user plugin directory, and no dynamic third-party code:
// every service, panel, overlay, menu, bar widget and bar comes from this
// table and is compiled into the packaged shell.
QtObject {
  property string shellPath: ""

  readonly property var components: ({
    "omarchy.active-window": {"barWidget": {"allowMultiple": false, "category": "Compositor", "defaultSection": "left", "description": "Title of the focused window", "displayName": "Active window"}, "entryPoints": {"barWidget": "bar/widgets/ActiveWindow.qml"}, "id": "omarchy.active-window", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Active window"},
    "omarchy.agents": {"barWidget": {"aliases": ["agents", "model-usage"], "allowMultiple": false, "category": "AI", "defaults": {"providers": {"agy": {"enabled": true}, "claude": {"enabled": true}, "codex": {"enabled": true}, "copilot": {"enabled": true}, "cursor": {"enabled": true}, "deepseek": {"enabled": true}, "devin": {"enabled": true}, "fireworks": {"enabled": true}, "grok": {"enabled": true}, "grokbot": {"enabled": true}, "hermes": {"enabled": true}, "kimchi": {"enabled": true}, "kimi": {"enabled": true}, "local": {"enabled": true}, "minimax": {"enabled": true}, "muse": {"enabled": true}, "ollama": {"enabled": true}, "opencode": {"enabled": true}, "openrouter": {"enabled": true}, "qwen": {"enabled": true}, "synthetic": {"enabled": true}, "vibe": {"enabled": true}, "zai": {"enabled": true}}, "refreshIntervalSec": 900, "syncDeviceId": "", "syncDir": "", "syncFileName": "", "syncMode": "Off"}, "description": "One bar icon and one panel: rate-limit meters with pace, today, the last week, and the all-time model breakdown for every subscription.", "displayName": "Agents", "schema": [{"defaultValue": 900, "key": "refreshIntervalSec", "label": "Refresh interval (seconds)", "max": 3600, "min": 30, "step": 30, "type": "integer"}, {"defaultValue": "Off", "description": "When On, write this machine's local usage snapshot and merge snapshots from other machines.", "key": "syncMode", "label": "Synced aggregation", "options": ["Off", "On"], "type": "enum"}, {"defaultValue": "", "description": "A folder synced by Syncthing, Dropbox, rsync, etc.", "key": "syncDir", "label": "Sync folder", "type": "path"}, {"defaultValue": "", "description": "Optional. Defaults to <hostname>.json. Use a different file name on each machine, such as laptop.json or desktop.json.", "key": "syncFileName", "label": "Snapshot file name", "type": "string"}, {"defaultValue": "", "description": "Optional stable device name used inside synced aggregate snapshots.", "key": "syncDeviceId", "label": "Device id", "type": "string"}]}, "entryPoints": {"barWidget": "agents/Panel.qml"}, "id": "omarchy.agents", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Agents"},
    "omarchy.audio": {"barWidget": {"allowMultiple": false, "category": "Audio", "description": "Volume slider, output picker, per-app mixer", "displayName": "Audio"}, "entryPoints": {"barWidget": "panels/audio/Panel.qml"}, "id": "omarchy.audio", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Audio"},
    "omarchy.background": {"entryPoints": {"service": "background/Background.qml"}, "id": "omarchy.background", "keepLoaded": false, "kinds": ["service"], "name": "Background"},
    "omarchy.bar": {"entryPoints": {"bar": "bar/Bar.qml"}, "id": "omarchy.bar", "keepLoaded": false, "kinds": ["bar"], "name": "Bar"},
    "omarchy.battery": {"entryPoints": {"service": "services/battery/Service.qml"}, "id": "omarchy.battery", "keepLoaded": false, "kinds": ["service"], "name": "Battery"},
    "omarchy.bluetooth": {"barWidget": {"allowMultiple": false, "category": "Network", "description": "Bluetooth device list with connect/disconnect", "displayName": "Bluetooth"}, "entryPoints": {"barWidget": "panels/bluetooth/Panel.qml"}, "id": "omarchy.bluetooth", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Bluetooth"},
    "omarchy.camera": {"barWidget": {"allowMultiple": false, "category": "Media", "defaultSection": "right", "description": "Live webcam gamma, contrast, and saturation controls while the camera is active.", "displayName": "Camera"}, "entryPoints": {"barWidget": "panels/camera/Panel.qml"}, "id": "omarchy.camera", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Camera"},
    "omarchy.clipboard": {"entryPoints": {"overlay": "clipboard/Clipboard.qml"}, "id": "omarchy.clipboard", "keepLoaded": true, "kinds": ["overlay"], "name": "Clipboard"},
    "omarchy.clock": {"barWidget": {"allowMultiple": false, "category": "Time", "description": "Date/time label with a calendar popup", "displayName": "Clock"}, "entryPoints": {"barWidget": "panels/clock/BarWidget.qml"}, "id": "omarchy.clock", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Clock"},
    "omarchy.dev-gallery": {"entryPoints": {"panel": "dev-gallery/GalleryPanel.qml"}, "id": "omarchy.dev-gallery", "keepLoaded": false, "kinds": ["panel"], "name": "Dev gallery"},
    "omarchy.disk-speedtest": {"entryPoints": {"panel": "panels/disk-speedtest/Panel.qml"}, "id": "omarchy.disk-speedtest", "keepLoaded": false, "kinds": ["panel"], "name": "Disk speed test"},
    "omarchy.dock": {"entryPoints": {"service": "dock/Dock.qml"}, "id": "omarchy.dock", "keepLoaded": false, "kinds": ["service"], "name": "Dock"},
    "omarchy.dropbox": {"barWidget": {"allowMultiple": false, "category": "Files", "defaultSection": "right", "defaults": {"refreshIntervalSec": 60}, "description": "Log in to Dropbox, view storage usage, and open recent synced files.", "displayName": "Dropbox", "schema": [{"defaultValue": 60, "key": "refreshIntervalSec", "label": "Refresh interval (seconds)", "max": 3600, "min": 10, "step": 5, "type": "integer"}]}, "entryPoints": {"barWidget": "panels/dropbox/Panel.qml"}, "id": "omarchy.dropbox", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Dropbox"},
    "omarchy.elsewhen": {"barWidget": {"aliases": ["worldclock", "world clock", "timezones"], "allowMultiple": false, "category": "Time", "defaultSection": "right", "defaults": {"globeEnabled": true, "offsetMode": "home", "smoothMotion": true, "units": ""}, "description": "A world clock: one row per city, and a globe.", "displayName": "Elsewhen", "schema": [{"key": "hour24", "label": "24-hour time (unset follows the system)", "type": "boolean"}, {"defaultValue": "home", "key": "offsetMode", "label": "Row offsets: home (distance from you) or utc", "type": "string"}, {"defaultValue": "", "key": "units", "label": "Temperature units (F or C; blank follows the system)", "type": "string"}, {"defaultValue": true, "key": "globeEnabled", "label": "Globe mode (tap the hero globe)", "type": "boolean"}, {"defaultValue": true, "key": "smoothMotion", "label": "Drop labels and detail while the globe moves", "type": "boolean"}]}, "entryPoints": {"barWidget": "panels/elsewhen/Panel.qml"}, "id": "omarchy.elsewhen", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Elsewhen"},
    "omarchy.emojis": {"entryPoints": {"overlay": "emojis/Emojis.qml"}, "id": "omarchy.emojis", "keepLoaded": false, "kinds": ["overlay"], "name": "Emojis"},
    "omarchy.fingerprint": {"entryPoints": {"panel": "panels/fingerprint/Panel.qml"}, "id": "omarchy.fingerprint", "keepLoaded": false, "kinds": ["panel"], "name": "Fingerprint"},
    "omarchy.idle": {"entryPoints": {"service": "services/idle/Service.qml"}, "id": "omarchy.idle", "keepLoaded": true, "kinds": ["service"], "name": "Idle"},
    "omarchy.image-picker": {"entryPoints": {"overlay": "image-picker/ImagePicker.qml"}, "id": "omarchy.image-picker", "keepLoaded": true, "kinds": ["overlay"], "name": "Image picker"},
    "omarchy.indicators": {"barWidget": {"allowMultiple": true, "category": "Status", "description": "Manual state indicators", "displayName": "Indicators", "schema": [{"description": "Choose which indicators this widget instance should show. Leave empty to show all indicators.", "emptyText": "No indicators", "key": "items", "label": "Indicators", "noSelectionText": "All indicators", "options": [{"description": "Warning while passwordless root access is enabled", "label": "Passwordless sudo", "value": "PasswordlessSudo"}, {"description": "Warning while passwordless disk unlock is enabled", "label": "Passwordless login", "value": "PasswordlessLogin"}, {"description": "GPU screen recorder status", "label": "Screen recording", "value": "ScreenRecording"}, {"description": "Warning while someone is connected through gliff", "label": "Remote session", "value": "RemoteSession"}, {"description": "Queued reminder status", "label": "Reminder", "value": "Reminder"}, {"description": "Blue-light filter", "label": "Night light", "value": "NightLight"}, {"description": "Notification silencing", "label": "Do not disturb", "value": "Dnd"}, {"description": "Idle lock and screensaver override", "label": "Stay awake", "value": "StayAwake"}], "placeholderText": "Search indicators...", "type": "multiselect"}, {"defaultValue": false, "description": "Show inactive indicators without waiting for hover.", "key": "alwaysShow", "label": "Always Show", "type": "boolean"}]}, "entryPoints": {"barWidget": "bar/widgets/Indicators.qml"}, "id": "omarchy.indicators", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Indicators"},
    "omarchy.keyboard-layout": {"barWidget": {"allowMultiple": false, "category": "Compositor", "defaultSection": "right", "description": "Current keyboard layout and input language, click cycles", "displayName": "Keyboard layout"}, "entryPoints": {"barWidget": "bar/widgets/KeyboardLayout.qml"}, "id": "omarchy.keyboard-layout", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Keyboard layout"},
    "omarchy.local-models": {"entryPoints": {"service": "local-models/Models.qml"}, "id": "omarchy.local-models", "keepLoaded": false, "kinds": ["service"], "name": "Local Models"},
    "omarchy.lock": {"authentication": true, "entryPoints": {"service": "lock/Service.qml"}, "id": "omarchy.lock", "keepLoaded": true, "kinds": ["service"], "name": "Lock Screen"},
    "omarchy.media": {"barWidget": {"allowMultiple": false, "category": "Media", "description": "MPRIS now-playing with playback controls", "displayName": "Media"}, "entryPoints": {"barWidget": "services/media/BarWidget.qml", "service": "services/media/Service.qml"}, "id": "omarchy.media", "keepLoaded": true, "kinds": ["service", "bar-widget"], "name": "Media"},
    "omarchy.menu": {"barWidget": {"allowMultiple": false, "category": "Compositor", "description": "Launches the Omarchy menu", "displayName": "Omarchy menu"}, "entryPoints": {"barWidget": "menu/BarWidget.qml", "menu": "menu/Menu.qml"}, "id": "omarchy.menu", "keepLoaded": true, "kinds": ["menu", "bar-widget"], "name": "Omarchy menu"},
    "omarchy.microphone": {"barWidget": {"allowMultiple": false, "category": "Audio", "description": "Mic input state and mute toggle", "displayName": "Microphone"}, "entryPoints": {"barWidget": "bar/widgets/Microphone.qml"}, "id": "omarchy.microphone", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Microphone"},
    "omarchy.monitor": {"barWidget": {"allowMultiple": false, "category": "System", "description": "Brightness slider and laptop display controls", "displayName": "Display"}, "entryPoints": {"barWidget": "panels/monitor/Panel.qml"}, "id": "omarchy.monitor", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Display"},
    "omarchy.mv7plus": {"barWidget": {"allowMultiple": false, "category": "Audio", "defaultSection": "right", "description": "Shure MV7+ microphone DSP panel; appears in the bar whenever the MV7+ is connected.", "displayName": "Shure MV7+"}, "entryPoints": {"barWidget": "panels/mv7plus/Panel.qml"}, "id": "omarchy.mv7plus", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Shure MV7+"},
    "omarchy.network": {"barWidget": {"allowMultiple": false, "category": "Network", "description": "Wi-Fi list and connection state", "displayName": "Network"}, "entryPoints": {"barWidget": "panels/network/Panel.qml"}, "id": "omarchy.network", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Network"},
    "omarchy.nightlight": {"entryPoints": {"service": "services/nightlight/Service.qml"}, "id": "omarchy.nightlight", "keepLoaded": false, "kinds": ["service"], "name": "Night Light"},
    "omarchy.notifications": {"entryPoints": {"service": "notifications/Service.qml"}, "id": "omarchy.notifications", "keepLoaded": true, "kinds": ["service"], "name": "Notifications"},
    "omarchy.osd": {"entryPoints": {"panel": "osd/Osd.qml"}, "id": "omarchy.osd", "keepLoaded": true, "kinds": ["panel"], "name": "On-screen display"},
    "omarchy.polkit": {"authentication": true, "entryPoints": {"service": "polkit/PolkitAgent.qml"}, "id": "omarchy.polkit", "keepLoaded": true, "kinds": ["service"], "name": "Polkit Agent"},
    "omarchy.power": {"barWidget": {"allowMultiple": false, "category": "System", "description": "Battery, power profile, and system stats", "displayName": "Power"}, "entryPoints": {"barWidget": "panels/power/Panel.qml"}, "id": "omarchy.power", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Power"},
    "omarchy.reminders": {"entryPoints": {"overlay": "reminders/ReminderFlow.qml"}, "id": "omarchy.reminders", "keepLoaded": false, "kinds": ["overlay"], "name": "Reminders"},
    "omarchy.remote-session": {"entryPoints": {"service": "services/remote-session/Service.qml"}, "id": "omarchy.remote-session", "keepLoaded": false, "kinds": ["service"], "name": "Remote Session"},
    "omarchy.spacer": {"barWidget": {"allowMultiple": true, "category": "Layout", "description": "Configurable blank space", "displayName": "Spacer", "settingsForm": "spacerSettings"}, "entryPoints": {"barWidget": "bar/widgets/Spacer.qml"}, "id": "omarchy.spacer", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Spacer"},
    "omarchy.speedtest": {"entryPoints": {"panel": "panels/speedtest/Panel.qml"}, "id": "omarchy.speedtest", "keepLoaded": false, "kinds": ["panel"], "name": "Speed Test"},
    "omarchy.system-update": {"barWidget": {"allowMultiple": false, "category": "System", "description": "Indicates available Omarchy updates", "displayName": "Omarchy update"}, "entryPoints": {"barWidget": "services/system-update/BarWidget.qml", "service": "services/system-update/Service.qml"}, "id": "omarchy.system-update", "keepLoaded": true, "kinds": ["service", "bar-widget"], "name": "Omarchy update"},
    "omarchy.tailscale": {"barWidget": {"allowMultiple": false, "category": "Network", "defaultSection": "right", "defaults": {"refreshIntervalSec": 30}, "description": "Toggle Tailscale, switch connections, browse machines, and copy machine IPs or names.", "displayName": "Tailscale", "schema": [{"defaultValue": 30, "key": "refreshIntervalSec", "label": "Refresh interval (seconds)", "max": 3600, "min": 5, "step": 5, "type": "integer"}]}, "entryPoints": {"barWidget": "panels/tailscale/Panel.qml"}, "id": "omarchy.tailscale", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Tailscale"},
    "omarchy.tray": {"barWidget": {"allowMultiple": false, "category": "Status", "description": "Status notifier items", "displayName": "System tray"}, "entryPoints": {"barWidget": "bar/widgets/Tray.qml"}, "id": "omarchy.tray", "keepLoaded": false, "kinds": ["bar-widget"], "name": "System tray"},
    "omarchy.weather": {"barWidget": {"allowMultiple": false, "category": "Info", "description": "Weather pill with detail popup", "displayName": "Weather", "settingsForm": "weatherSettings"}, "entryPoints": {"barWidget": "panels/weather/BarWidget.qml"}, "id": "omarchy.weather", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Weather"},
    "omarchy.wifiqr": {"entryPoints": {"panel": "panels/wifiqr/Panel.qml"}, "id": "omarchy.wifiqr", "keepLoaded": false, "kinds": ["panel"], "name": "Wi-Fi QR"},
    "omarchy.workspaces": {"barWidget": {"allowMultiple": false, "category": "Compositor", "description": "Workspace number indicators", "displayName": "Workspaces"}, "entryPoints": {"barWidget": "bar/widgets/Workspaces.qml"}, "id": "omarchy.workspaces", "keepLoaded": false, "kinds": ["bar-widget"], "name": "Workspaces"}
  })

  function url(id, kind) {
    var component = components[String(id || "")]
    var entry = component && component.entryPoints ? component.entryPoints[String(kind || "")] : ""
    return entry ? Util.fileUrl(shellPath + "/plugins/" + entry) : ""
  }

  function ids(kind) {
    var out = []
    for (var id in components) {
      if (!kind || isKind(id, kind)) out.push(id)
    }
    return out.sort()
  }

  function isKind(id, kind) {
    var component = components[String(id || "")]
    return !!component && Array.isArray(component.kinds) && component.kinds.indexOf(String(kind || "")) !== -1
  }

  function isWidget(id) {
    return isKind(id, "bar-widget")
  }

  function widgetMetadata(id) {
    var component = components[String(id || "")]
    return component && component.barWidget ? component.barWidget : null
  }

  function defaultSection(id) {
    var meta = widgetMetadata(id)
    var section = meta ? String(meta.defaultSection || "centerEnd") : "centerEnd"
    return ["left", "centerBegin", "center", "centerEnd", "tray", "right"].indexOf(section) !== -1 ? section : "centerEnd"
  }

  function keepLoaded(id) {
    var component = components[String(id || "")]
    return !!component && component.keepLoaded === true
  }
}
