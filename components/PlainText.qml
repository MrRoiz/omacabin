// Text that never interprets markup: container names, images and docker errors
// are untrusted, so every label in OmaCabin goes through this.
import QtQuick
import qs.Commons

Text {
  property QtObject theme: null
  property bool isDim: false

  textFormat: Text.PlainText
  color: theme ? (isDim ? theme.dim : theme.foreground) : "white"
  font.family: theme ? theme.fontFamily : Style.font.family
  font.pixelSize: Style.font.body
  elide: Text.ElideRight
}
