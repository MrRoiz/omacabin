// One running container: name, image, uptime, a stop button and its usage.
// Clicking the row opens the detail view.
import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui
import "../components"
import "../docker/Model.js" as Model

CursorSurface {
  id: root

  property QtObject theme: null
  property var container: ({})
  // docker stats sample for this container, or undefined before the first one.
  property var sample: undefined
  property bool isStopping: false
  property string uptimeText: ""
  property string stopLabel: ""
  property string stoppingText: ""

  signal opened()
  signal stopRequested()
  signal pointed()

  readonly property bool hasSample: sample !== undefined && sample !== null
  readonly property real memFraction: hasSample && sample.memLimitBytes > 0 ? sample.memBytes / sample.memLimitBytes : 0

  foreground: theme.foreground
  accent: theme.accent
  color: hasCursor ? theme.surfaceCursor : "transparent"
  borderSpec: Border.flat(hasCursor ? theme.accent : theme.line, 1)
  opacity: isStopping ? 0.6 : 1
  implicitHeight: content.implicitHeight + Style.space(24)

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onEntered: root.pointed()
    onClicked: root.opened()
  }

  ColumnLayout {
    id: content
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.leftMargin: Style.space(14)
    anchors.rightMargin: Style.space(12)
    spacing: Style.space(9)

    RowLayout {
      Layout.fillWidth: true
      spacing: Style.space(9)

      Rectangle {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: Style.space(8)
        implicitHeight: Style.space(8)
        radius: width / 2
        color: root.isStopping ? root.theme.warning : root.theme.success
      }

      ColumnLayout {
        Layout.fillWidth: true
        spacing: Style.space(3)

        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(8)

          PlainText {
            theme: root.theme
            Layout.fillWidth: true
            Layout.maximumWidth: implicitWidth
            text: root.container.name
            font.bold: true
          }

          Rectangle {
            visible: root.container.autoRemove === true
            implicitWidth: rmLabel.implicitWidth + Style.space(12)
            implicitHeight: rmLabel.implicitHeight + Style.space(4)
            radius: Style.cornerRadius
            color: Util.alpha(root.theme.accent, 0.15)
            PlainText {
              id: rmLabel
              anchors.centerIn: parent
              theme: root.theme
              text: "--rm"
              color: root.theme.accent
              font.pixelSize: Style.font.caption
              font.bold: true
            }
          }

          Item { Layout.fillWidth: true }
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(6)
          PlainText { theme: root.theme; isDim: true; text: "\uf1b2"; font.pixelSize: Style.font.caption }
          PlainText { theme: root.theme; isDim: true; Layout.fillWidth: true; text: root.container.image; font.pixelSize: Style.font.bodySmall }
        }
      }

      PlainText {
        theme: root.theme
        isDim: true
        text: root.isStopping ? root.stoppingText : root.uptimeText
        font.pixelSize: Style.font.caption
      }

      PlainText { theme: root.theme; isDim: true; text: "›"; font.pixelSize: Style.font.heading }

      PanelActionButton {
        iconText: root.isStopping ? "\uf110" : "\uf04d"
        tooltipText: root.stopLabel
        foreground: root.theme.foreground
        hoverColor: root.theme.urgent
        fontFamily: root.theme.fontFamily
        fontSize: Style.font.bodySmall
        hasCursor: root.hasCursor
        bordered: true
        enabled: !root.isStopping
        onClicked: root.stopRequested()
      }
    }

    GridLayout {
      Layout.fillWidth: true
      columns: 2
      uniformCellWidths: true
      columnSpacing: Style.space(12)

      Meter {
        Layout.fillWidth: true
        theme: root.theme
        label: "CPU"
        value: root.hasSample ? Model.formatPercent(root.sample.cpu) : "—"
        fraction: root.hasSample ? root.sample.cpu / 100 : 0
      }

      Meter {
        Layout.fillWidth: true
        theme: root.theme
        label: "MEM"
        value: root.hasSample ? Model.formatBytes(root.sample.memBytes) : "—"
        fraction: root.memFraction
        barColor: root.theme.memory
      }
    }
  }
}
