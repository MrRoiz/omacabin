// Segmented control for the Containers, Images and Volumes tabs.
import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui
import "components"

Rectangle {
  id: root

  property QtObject theme: null
  // [{ value, label }]
  property var tabs: []
  property string current: ""

  signal selected(string value)

  implicitHeight: row.implicitHeight + Style.space(6)
  radius: Style.cornerRadius
  color: theme.inset
  border.width: 1
  border.color: theme.line

  RowLayout {
    id: row
    anchors.fill: parent
    anchors.margins: Style.space(3)
    spacing: Style.space(3)

    Repeater {
      model: root.tabs
      TintedButton {
        required property var modelData
        readonly property bool isCurrent: modelData.value === root.current
        Layout.fillWidth: true
        text: modelData.label
        fill: isCurrent ? root.theme.accentSoft : "transparent"
        foreground: isCurrent ? root.theme.accent : root.theme.foreground
        accent: root.theme.accent
        fontFamily: root.theme.fontFamily
        fontSize: Style.font.bodySmall
        onClicked: root.selected(modelData.value)
      }
    }
  }
}
