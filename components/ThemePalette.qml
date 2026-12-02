// Theme colours the shell doesn't hand to plugins (green, yellow, cyan...),
// read from the active theme's colors.toml and re-read when it changes.
import QtQuick
import Quickshell.Io
import qs.Commons as Commons

QtObject {
  id: root

  // Colour name -> "#rrggbb", from the lines `name = "#rrggbb"`.
  property var colors: ({})

  // The theme's colour, or the fallback when the theme doesn't define it.
  function pick(name, fallback) {
    return colors[name] || fallback
  }

  function parse(raw) {
    var found = {}
    var lines = String(raw || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var match = lines[i].match(/^\s*([A-Za-z0-9_-]+)\s*=\s*["']?(#[0-9A-Fa-f]{6})/)
      if (match) found[match[1]] = match[2]
    }
    return found
  }

  property FileView file: FileView {
    path: Commons.Color.currentThemePath + "/colors.toml"
    watchChanges: true
    printErrors: false
    onLoaded: root.colors = root.parse(text())
    onFileChanged: reload()
    onLoadFailed: root.colors = ({})
  }
}
