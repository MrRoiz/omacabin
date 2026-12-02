// One image or volume: icon, name with an optional tag, a details line, and
// run / remove buttons. Remove is disabled while something uses the item.
import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui
import "../components"

CursorSurface {
  id: root

  property QtObject theme: null
  property string glyph: ""
  property string title: ""
  property bool isTitleDim: false
  property string tag: ""
  property string details: ""
  property string usage: ""
  property bool isInUse: false
  property bool canRun: false
  property string runLabel: ""
  property string removeLabel: ""

  signal runRequested()
  signal removeRequested()
  signal pointed()

  foreground: theme.foreground
  accent: theme.accent
  color: hasCursor ? theme.surfaceCursor : "transparent"
  borderSpec: Border.flat(hasCursor ? theme.accent : theme.line, 1)
  implicitHeight: row.implicitHeight + Style.space(24)

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.NoButton
    onEntered: root.pointed()
  }

  RowLayout {
    id: row
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.leftMargin: Style.space(14)
    anchors.rightMargin: Style.space(12)
    spacing: Style.space(10)

    PlainText { theme: root.theme; isDim: true; text: root.glyph; font.pixelSize: Style.font.body }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: Style.space(3)

      RowLayout {
        Layout.fillWidth: true
        spacing: Style.space(8)

        PlainText {
          theme: root.theme
          isDim: root.isTitleDim
          Layout.fillWidth: true
          Layout.maximumWidth: implicitWidth
          text: root.title
          font.bold: true
        }

        Rectangle {
          visible: root.tag !== ""
          implicitWidth: tagLabel.implicitWidth + Style.space(12)
          implicitHeight: tagLabel.implicitHeight + Style.space(4)
          radius: Style.cornerRadius
          color: Util.alpha(root.theme.foreground, 0.1)
          PlainText {
            id: tagLabel
            anchors.centerIn: parent
            theme: root.theme
            isDim: true
            text: root.tag
            font.pixelSize: Style.font.caption
            font.bold: true
          }
        }

        Item { Layout.fillWidth: true }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: Style.space(4)
        PlainText { theme: root.theme; isDim: true; text: root.details; font.pixelSize: Style.font.bodySmall }
        PlainText {
          theme: root.theme
          Layout.fillWidth: true
          text: root.usage
          color: root.isInUse ? root.theme.success : root.theme.dim
          font.pixelSize: Style.font.bodySmall
        }
      }
    }

    PanelActionButton {
      visible: root.canRun
      iconText: "\uf04b"
      tooltipText: root.runLabel
      foreground: root.theme.accent
      fontFamily: root.theme.fontFamily
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.runRequested()
    }

    PanelActionButton {
      iconText: "\uf1f8"
      tooltipText: root.removeLabel
      foreground: root.theme.foreground
      hoverColor: root.theme.urgent
      fontFamily: root.theme.fontFamily
      fontSize: Style.font.bodySmall
      bordered: true
      hasCursor: root.hasCursor && !root.isInUse
      enabled: !root.isInUse
      opacity: root.isInUse ? 0.35 : 1
      onClicked: root.removeRequested()
    }
  }
}
