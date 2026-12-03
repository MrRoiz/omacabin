// Pattern: Strategy (see Panel.qml) — the Volumes tab: volumes, largest first,
// with remove and a clean-up of unused volumes. Both ask first: data is lost.
import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui
import "../components"
import "../docker/Model.js" as Model

ColumnLayout {
  id: root

  property QtObject theme: null
  property var strings: null
  property var service: null

  property int cursorIndex: -1

  signal confirmRequested(string message, string confirmText, var action)

  readonly property var rows: Model.filterVolumes(listHeader.query, service ? service.volumes : [])
  readonly property var namesByVolume: Model.containerNamesByVolume(service ? service.containers : [])
  readonly property var unused: (service ? service.volumes : []).filter(function(volume) { return !isInUse(volume) })
  readonly property bool isEditing: listHeader.field.activeFocus
  readonly property var selected: cursorIndex >= 0 && cursorIndex < rows.length ? rows[cursorIndex] : null

  // Strategy interface ----------------------------------------------------------

  function move(dy) {
    if (rows.length === 0) return
    cursorIndex = Math.max(0, Math.min(rows.length - 1, cursorIndex + dy))
  }

  function activate() {}

  function remove() {
    if (selected && !isInUse(selected)) confirmRemove(selected)
  }

  function textKey(text) {
    if (text === "d") { remove(); return true }
    if (text === "f") { listHeader.open(); return true }
    return false
  }

  function cancel() {
    return listHeader.cancel()
  }

  // -----------------------------------------------------------------------------

  function usedBy(volume) {
    return namesByVolume[volume.name] || []
  }

  function isInUse(volume) {
    return volume.links > 0 || usedBy(volume).length > 0
  }

  function usageText(volume) {
    var names = usedBy(volume)
    if (names.length > 0) return strings.t("volumes.usedBy").arg(names.join(", "))
    if (volume.links > 0) return strings.tn("volumes.usedByStopped", volume.links).arg(volume.links)
    return strings.t("volumes.unused")
  }

  function confirmRemove(volume) {
    confirmRequested(strings.t("volumes.removeConfirm").arg(volume.label), strings.t("common.remove"), function() { service.removeVolume(volume.name) })
  }

  function confirmCleanUp() {
    var names = unused.map(function(volume) { return volume.name })
    var count = names.length
    confirmRequested(strings.tn("volumes.cleanUpConfirm", count).arg(count), strings.t("volumes.cleanUp"), function() { service.removeVolumes(names) })
  }

  Component.onCompleted: if (service) service.refreshVolumes()
  onRowsChanged: if (cursorIndex >= rows.length) cursorIndex = rows.length - 1

  spacing: Style.space(16)

  ListHeader {
    id: listHeader
    Layout.fillWidth: true
    theme: root.theme
    label: root.strings.t("volumes.label")
    meta: root.service && root.service.hasVolumes ? root.strings.t("volumes.largestFirst") : root.strings.t("volumes.measuring")
    filterLabel: root.strings.t("volumes.filter")
    placeholder: root.strings.t("filter.placeholder")
  }

  ColumnLayout {
    Layout.fillWidth: true
    spacing: Style.space(8)

    Repeater {
      model: root.rows
      StorageRow {
        required property var modelData
        required property int index
        Layout.fillWidth: true
        theme: root.theme
        glyph: "\uf1c0"
        title: modelData.label
        tag: modelData.isAnonymous ? root.strings.t("volumes.anonymous") : ""
        details: Model.formatBytes(modelData.sizeBytes) + " ·"
        usage: root.usageText(modelData)
        isInUse: root.isInUse(modelData)
        removeLabel: root.isInUse(modelData) ? root.strings.t("volumes.inUse") : root.strings.t("volumes.remove").arg(modelData.label)
        hasCursor: index === root.cursorIndex
        onPointed: root.cursorIndex = index
        onRemoveRequested: root.confirmRemove(modelData)
      }
    }
  }

  PlainText {
    theme: root.theme
    isDim: true
    Layout.fillWidth: true
    visible: root.service && root.service.hasVolumes && root.rows.length === 0
    horizontalAlignment: Text.AlignHCenter
    text: root.strings.t("volumes.empty")
  }

  PanelSeparator { Layout.fillWidth: true; visible: root.unused.length > 0; foreground: root.theme.foreground }

  RowLayout {
    Layout.fillWidth: true
    visible: root.unused.length > 0
    spacing: Style.space(12)

    ColumnLayout {
      Layout.fillWidth: true
      spacing: Style.space(3)
      PlainText { theme: root.theme; Layout.fillWidth: true; text: root.strings.tn("volumes.unusedCount", root.unused.length).arg(root.unused.length); font.pixelSize: Style.font.bodySmall }
      PlainText { theme: root.theme; isDim: true; Layout.fillWidth: true; text: root.strings.t("volumes.unusedNote"); font.pixelSize: Style.font.caption; wrapMode: Text.WordWrap; elide: Text.ElideNone }
    }

    TintedButton {
      iconText: "\uf1f8"
      text: root.strings.t("volumes.cleanUp")
      foreground: root.theme.urgent
      accent: root.theme.urgent
      fill: root.theme.urgentSoft
      borderColor: root.theme.urgentLine
      fontFamily: root.theme.fontFamily
      fontSize: Style.font.bodySmall
      onClicked: root.confirmCleanUp()
    }
  }
}
