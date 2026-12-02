// A labelled usage bar: label and value on one line, a thin bar below.
import QtQuick
import QtQuick.Layouts
import qs.Commons
import "../components"

ColumnLayout {
  id: root

  property QtObject theme: null
  property string label: ""
  property string value: ""
  // 0..1; values above 1 cap the bar and switch it to the warning colour.
  property real fraction: 0
  property color barColor: theme ? theme.accent : "white"

  readonly property bool isOver: fraction > 1

  spacing: Style.space(5)

  RowLayout {
    Layout.fillWidth: true
    PlainText { theme: root.theme; isDim: true; text: root.label; font.pixelSize: Style.font.caption }
    Item { Layout.fillWidth: true }
    PlainText {
      theme: root.theme
      text: root.value
      font.pixelSize: Style.font.caption
      color: root.isOver ? root.theme.urgent : root.theme.foreground
    }
  }

  Rectangle {
    Layout.fillWidth: true
    implicitHeight: Style.space(4)
    radius: Style.cornerRadius
    color: Util.alpha(root.theme ? root.theme.foreground : "white", 0.12)

    Rectangle {
      width: parent.width * Math.max(0, Math.min(1, root.fraction))
      height: parent.height
      radius: parent.radius
      color: root.isOver ? root.theme.urgent : root.barColor
      Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
    }
  }
}
