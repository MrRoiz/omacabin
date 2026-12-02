// An Omarchy Button with OmaCabin's own fill and border colours instead of the
// shell's grey control states; hover lightens both. Leave `selected` unset:
// it repaints the label in the shell's selected colour.
import QtQuick
import qs.Commons
import qs.Ui

Button {
  id: root

  property color fill: "transparent"
  property color borderColor: "transparent"

  readonly property real hoverLightness: 1.25

  color: hot && enabled ? Qt.lighter(fill, hoverLightness) : fill
  borderSpec: Border.flat(hot && enabled ? Qt.lighter(borderColor, hoverLightness) : borderColor, 1)
}
