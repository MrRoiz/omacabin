// Scaffold: shows Berth's bar icon only. The panel (containers, images and
// volumes tabs) follows the design in design/ and replaces this stub.
import QtQuick
import qs.Ui

BarWidget {
  id: root
  moduleName: "roiz.berth"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: ""
    tooltipText: "Berth is in development"
  }
}
