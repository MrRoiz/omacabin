// The panel's keyboard hints as a status bar: keys in the accent colour, each
// followed by what it does, wrapping onto a second line when the panel is narrow.
// `bleed` stretches the bar over the panel's padding to its edges.
import QtQuick
import qs.Commons

Rectangle {
  id: root

  property QtObject theme: null
  // [{ key: "⏎", label: "details" }]
  property var hints: []
  property real bleed: 0

  readonly property real innerPadding: Style.space(10)

  implicitHeight: hintFlow.implicitHeight + innerPadding * 2 + topLine.height
  color: theme.inset

  Rectangle {
    id: topLine
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 1
    color: root.theme.line
  }

  Flow {
    id: hintFlow
    anchors.top: topLine.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.topMargin: root.innerPadding
    anchors.leftMargin: root.bleed
    anchors.rightMargin: root.bleed
    spacing: Style.space(4)

    Repeater {
      model: root.hints

      Row {
        spacing: Style.space(5)
        rightPadding: Style.space(10)

        PlainText {
          theme: root.theme
          text: modelData.key
          color: root.theme.accent
          font.pixelSize: Style.font.caption
          font.bold: true
        }

        PlainText {
          theme: root.theme
          isDim: true
          text: modelData.label
          font.pixelSize: Style.font.caption
        }
      }
    }
  }
}
