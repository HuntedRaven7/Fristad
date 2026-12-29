# Dein eigenes Theme erstellen

Du kannst eigene Themes zu `~/.config/fristad/themes` hinzufügen. Kopiere einfach eines der vorhandenen Themes als Grundlage (sieh dir `/usr/share/fristad/themes` an) und passe es dann nach Herzenslust an. Solange dein Theme in diesem Ordner liegt, wird es im Menü zur Theme-Auswahl angezeigt.

Die wichtigste Datei, die du anpassen musst, ist `colors.toml`. Sie definiert das Farbset, aus dem dann Konfigurationen für das Terminal (Foot/Alacritty/Ghostty/Kitty), btop, Chromium, Hyprland, Neovim, Helix, VSCode, Obsidian, Qt-Apps, die Tastaturhintergrundbeleuchtung, die Eingabemethode, die Auswahl für die Bildschirmfreigabe, die App-Symbole, mehrere KI-Tools (Claude, Pi, Hermes, T3 Code, Herdr) und die gesamte Fristad-Shell (obere Leiste, Menü, Benachrichtigungen, OSD und Sperrbildschirm) generiert werden.

Du kannst auch die mitgelieferte Anwendung Aether verwenden, um mit einer hübschen GUI-Oberfläche ein neues Theme zu erstellen, mit Farben zu spielen und nach Hintergründen zu suchen. Starte sie einfach über das App-Raster mit `Super + Alt + Space`.

### Was ein installiertes Theme enthalten kann

Ein Theme, das du selbst in `~/.config/fristad/themes` schreibst, kann enthalten, was immer du willst — es ist dein Rechner und deine Datei, und Fristad wendet alles davon an.

Ein Theme, das du mit `fristad theme install` aus dem Repo einer anderen Person installierst, behält alles, was Farbe ist, und verliert die Handvoll Dateien, die Code auf deinem Rechner ausführen würden: jede `.lua`-Datei, die Terminal-Konfigurationen (`alacritty.toml`, `foot.ini`, `ghostty.conf`, `kitty.conf`) und `vscode.json`. Die `hyprland.lua` eines Themes ist Lua, das dein Compositor beim Anmelden ausführt, eine Terminal-Konfiguration benennt das Programm, das dein Terminal startet, und `vscode.json` benennt eine zu installierende VSCode-Erweiterung. Die Installation eines fremden Themes sollte ändern, wie dein Desktop aussieht, niemals, was er ausführt.

Alles andere funktioniert weiterhin genau so, wie der Autor des Themes es geschrieben hat — `btop.theme`, `chromium.theme`, `helix.toml`, `shell.toml`, die Hintergründe und die Vorschauen bleiben alle erhalten. Nur das, was entfernt wurde, wird auf deinem Rechner aus `colors.toml` neu generiert.

Fristad unterscheidet die beiden danach, ob das Theme ein eigenes Git-Repo in sich trägt, was `fristad theme install` beim Klonen zurücklässt. So bleibt ein Theme, das du geschrieben hast, deines, und bei einem, das du aus dem Internet geholt hast, bleibt es bei Farben.

### Heller Modus

Wenn du ein Theme mit hellem Modus erstellst, setze `mode = "light"` an den Anfang deiner `colors.toml`. Dann wird es automatisch für alle Apps mit dem hellen Modus gekoppelt. (Die alte Methode, eine leere Datei namens `light.mode` im Stammverzeichnis deines Themes abzulegen, funktioniert auch weiterhin.)

### Start- und Anmeldebildschirme

Der Bildschirm, der beim Start das Laufwerkspasswort abfragt, und der Anmeldebildschirm zeichnen das Fristad-Logo in der `accent`-Farbe deines Themes auf dessen `background`, mit dem Passwortfeld in dessen `foreground` und `red` für ein falsches Passwort. Dafür musst du nichts Zusätzliches mitliefern: Fristad verwendet die `unlock.png` oder `preview-unlock.png` eines Themes nicht mehr. Auf Apple Silicon Macs behält der Bildschirm für das Laufwerkspasswort unabhängig vom Theme das Standardaussehen von Fristad.

### Themes für Apps, die Fristad nicht abdeckt

Wenn du eine App verwendest, die nicht in dieser Liste steht, kannst du Fristad selbst beibringen, sie zu thematisieren, und zwar mit einer Vorlage. Lege eine Datei in `~/.config/fristad/themed/` ab, die nach der Konfiguration benannt ist, die sie generiert, plus der Erweiterung `.tpl`, und schreibe die Konfiguration mit `{{ background }}`, `{{ foreground }}`, `{{ accent }}`, `{{ red }}`, `{{ color0 }}` bis `{{ color15 }}` und dem Rest der Palette als Platzhalter. Jedes Mal, wenn du das Theme wechselst, wird die Datei mit den Farben dieses Themes neu generiert.

In diesem Ordner liegt eine vollständig kommentierte `alacritty.toml.tpl.sample` zum Kopieren — sie listet jede Variable auf, die du verwenden kannst, plus die Modifikatoren `_strip` und `_rgb` für Apps, die ihre Farben ohne das `#` oder als dezimale RGB-Werte wollen. Deine Vorlagen haben Vorrang vor denen von Fristad, sodass du damit auch überschreiben kannst, wie eine eingebaute App thematisiert wird.

### Dein Theme verteilen

Wenn du dein Theme verteilen möchtest, damit andere es verwenden können, musst du es auf einen öffentlichen Git-Server legen, wie GitHub. Dann können Leute es über _Install > Style > Theme_ im Fristad-Menü mit dieser URL installieren. Es wird empfohlen, der Namenskonvention `fristad-[themename]-theme` zu folgen, da das Theme nach der Installation im Menü zur Theme-Auswahl korrekt nur als `[themename]` angezeigt wird.

Dieser übrig bleibende Teil `[themename]` wird zum Verzeichnisnamen des Themes, also muss es einer sein, den Fristad sicher weitergeben kann: Er muss mit einem Buchstaben, einer Ziffer oder einem Unterstrich beginnen, und der Rest darf Buchstaben, Ziffern, `.`, `_`, `+` und `-` enthalten. Großbuchstaben werden für dich in Kleinbuchstaben umgewandelt, aber alles andere — ein Leerzeichen, ein Anführungszeichen, ein nicht-englisches Zeichen — wird bei der Installation abgelehnt, statt in einen Verzeichnisnamen verwandelt zu werden. So lassen sich `fristad-tokyo-night-theme`, `fristad-flexoki_light-theme` und `fristad-c++-theme` alle problemlos installieren.

Denke daran, dass nach der Installation aus einem Repo jede mitgelieferte `.lua`-Datei, Terminal-Konfiguration oder `vscode.json` entfernt wird, also baue das Theme nicht um diese herum auf.

