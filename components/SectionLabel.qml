// Small uppercase, letter-spaced label that heads a section of the panel.
import QtQuick
import qs.Commons

PlainText {
  isDim: true
  font.pixelSize: Style.font.caption
  font.bold: true
  font.capitalization: Font.AllUppercase
  font.letterSpacing: Style.space(1.2)
}
