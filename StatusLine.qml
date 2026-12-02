// One-line outcome under the panel header: started, stopped, removed or an error.
import QtQuick
import QtQuick.Layouts
import qs.Commons

RowLayout {
  id: root

  property QtObject theme: null
  // success, done, busy or error.
  property string tone: "done"
  property string text: ""

  readonly property color toneColor: {
    if (!theme) return "white"
    if (tone === "error") return theme.urgent
    if (tone === "success" || tone === "busy") return theme.accent
    return theme.foreground
  }
  readonly property string glyph: tone === "error" ? "\uf071" : (tone === "busy" ? "\uf110" : "\uf00c")

  spacing: Style.space(8)
  visible: text !== ""

  PlainText {
    theme: root.theme
    Layout.alignment: Qt.AlignTop
    text: root.glyph
    color: root.tone === "done" ? root.theme.dim : root.toneColor
    font.pixelSize: Style.font.bodySmall
  }

  PlainText {
    theme: root.theme
    Layout.fillWidth: true
    text: root.text
    color: root.toneColor
    font.pixelSize: Style.font.bodySmall
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
  }
}
