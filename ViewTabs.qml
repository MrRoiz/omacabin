// Segmented control for the Containers, Images and Volumes tabs.
import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

Rectangle {
  id: root

  property QtObject theme: null
  // [{ value, label }]
  property var tabs: []
  property string current: ""

  signal selected(string value)

  implicitHeight: row.implicitHeight + Style.space(6)
  radius: Style.cornerRadius
  color: Util.alpha(theme ? theme.foreground : "white", 0.04)
  border.width: 1
  border.color: Util.alpha(theme ? theme.foreground : "white", 0.1)

  RowLayout {
    id: row
    anchors.fill: parent
    anchors.margins: Style.space(3)
    spacing: Style.space(3)

    Repeater {
      model: root.tabs
      Button {
        required property var modelData
        Layout.fillWidth: true
        text: modelData.label
        selected: modelData.value === root.current
        foreground: root.theme.foreground
        accent: root.theme.accent
        fontFamily: root.theme.fontFamily
        fontSize: Style.font.bodySmall
        onClicked: root.selected(modelData.value)
      }
    }
  }
}
