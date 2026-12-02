// The panel's header: the Docker icon in a framed tile, a title and one meta
// line. Children (Stop all) line up on the right.
import QtQuick
import QtQuick.Layouts
import qs.Commons
import "components"

RowLayout {
  id: root

  property QtObject theme: null
  property string title: ""
  property string meta: ""
  property color metaColor: theme ? theme.dim : "white"
  property bool isActive: true

  spacing: Style.space(14)

  Rectangle {
    implicitWidth: Style.space(46)
    implicitHeight: implicitWidth
    radius: Style.cornerRadius
    color: root.theme.surface
    border.width: 1
    border.color: root.theme.controlLine

    PlainText {
      anchors.centerIn: parent
      theme: root.theme
      text: ""
      color: root.isActive ? root.theme.accent : root.theme.dim
      font.pixelSize: Style.space(26)
    }
  }

  ColumnLayout {
    Layout.fillWidth: true
    spacing: Style.space(3)

    PlainText {
      theme: root.theme
      Layout.fillWidth: true
      text: root.title
      font.pixelSize: Style.font.heading
      font.bold: true
    }

    PlainText {
      theme: root.theme
      Layout.fillWidth: true
      text: root.meta
      color: root.metaColor
      font.pixelSize: Style.font.bodySmall
    }
  }
}
