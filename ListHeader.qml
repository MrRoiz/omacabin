// Section label, a short meta line and a filter button; the filter field opens
// beneath it. Esc in the field clears it, a second Esc closes it.
import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

ColumnLayout {
  id: root

  property QtObject theme: null
  property string label: ""
  property string meta: ""
  property string filterLabel: ""
  property string placeholder: ""
  property bool isOpen: false
  readonly property alias field: filterField
  readonly property string query: isOpen ? filterField.text : ""

  function open() {
    isOpen = true
    Qt.callLater(function() { filterField.forceActiveFocus() })
  }

  function close() {
    filterField.text = ""
    isOpen = false
  }

  // Returns true when Esc was used here.
  function cancel() {
    if (!isOpen) return false
    if (filterField.text !== "") filterField.text = ""
    else close()
    return true
  }

  spacing: Style.space(10)

  RowLayout {
    Layout.fillWidth: true
    spacing: Style.space(10)

    PanelSectionHeader {
      text: root.label
      foreground: root.theme.foreground
      fontFamily: root.theme.fontFamily
    }

    PlainText { theme: root.theme; isDim: true; Layout.fillWidth: true; text: root.meta; font.pixelSize: Style.font.caption }

    PanelActionButton {
      iconText: "\uf0b0"
      tooltipText: root.filterLabel
      foreground: root.isOpen ? root.theme.accent : root.theme.foreground
      fontFamily: root.theme.fontFamily
      fontSize: Style.font.bodySmall
      bordered: true
      onClicked: root.isOpen ? root.close() : root.open()
    }
  }

  TextField {
    id: filterField
    Layout.fillWidth: true
    visible: root.isOpen
    placeholderText: root.placeholder
    foreground: root.theme.foreground
    accent: root.theme.accent
    font.family: root.theme.fontFamily
    Keys.onEscapePressed: function(event) {
      root.cancel()
      event.accepted = true
    }
  }
}
