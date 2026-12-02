// Pattern: Strategy (see Panel.qml) — the Images tab: local images, newest
// first, with run, remove and a clean-up of dangling images.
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

  readonly property var rows: Model.filterImages(listHeader.query, service ? service.images : [])
  readonly property var namesByImage: Model.containerNamesByImage(service ? service.containers : [])
  readonly property var dangling: (service ? service.images : []).filter(function(image) { return image.isDangling })
  readonly property bool isEditing: download.field.activeFocus || listHeader.field.activeFocus
  readonly property var selected: cursorIndex >= 0 && cursorIndex < rows.length ? rows[cursorIndex] : null

  // Strategy interface ----------------------------------------------------------

  function move(dy) {
    if (rows.length === 0) return
    cursorIndex = Math.max(0, Math.min(rows.length - 1, cursorIndex + dy))
  }

  function activate() {
    if (selected && !selected.isDangling) service.run(selected.ref)
  }

  function remove() {
    if (selected && !isInUse(selected)) service.removeImage(selected.id)
  }

  function textKey(text) {
    if (text === "d") { remove(); return true }
    if (text === "/") { download.focusField(); return true }
    if (text === "f") { listHeader.open(); return true }
    return false
  }

  function cancel() {
    return listHeader.cancel()
  }

  // -----------------------------------------------------------------------------

  function usedBy(image) {
    return namesByImage[Model.shortId(image.id)] || []
  }

  function isInUse(image) {
    return image.containerCount > 0 || usedBy(image).length > 0
  }

  function usageText(image) {
    var names = usedBy(image)
    if (names.length > 0) return strings.t("images.usedBy").arg(names.join(", "))
    if (image.containerCount > 0) return strings.tn("images.usedByStopped", image.containerCount).arg(image.containerCount)
    return image.isDangling ? strings.t("images.dangling") : strings.t("images.unused")
  }

  function confirmCleanUp() {
    var count = dangling.length
    confirmRequested(strings.tn("images.cleanUpConfirm", count).arg(count), strings.t("images.cleanUp"), function() { service.pruneDanglingImages() })
  }

  onRowsChanged: if (cursorIndex >= rows.length) cursorIndex = rows.length - 1

  spacing: Style.space(16)

  ImageDownload {
    id: download
    Layout.fillWidth: true
    theme: root.theme
    strings: root.strings
    service: root.service
  }

  PanelSeparator { Layout.fillWidth: true; foreground: root.theme.foreground }

  ListHeader {
    id: listHeader
    Layout.fillWidth: true
    theme: root.theme
    label: root.strings.t("images.label")
    meta: root.strings.t("images.newestFirst")
    filterLabel: root.strings.t("images.filter")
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
        glyph: "\uf1b2"
        title: modelData.isDangling ? "<none> " + Model.shortId(modelData.id) : modelData.ref
        isTitleDim: modelData.isDangling
        details: Model.formatBytes(modelData.sizeBytes) + " · " + modelData.created + " ·"
        usage: root.usageText(modelData)
        isInUse: root.isInUse(modelData)
        canRun: !modelData.isDangling
        runLabel: root.strings.t("images.run").arg(modelData.ref)
        removeLabel: root.isInUse(modelData) ? root.strings.t("images.inUse") : root.strings.t("images.remove").arg(title)
        hasCursor: index === root.cursorIndex
        onPointed: root.cursorIndex = index
        onRunRequested: root.service.run(modelData.ref)
        onRemoveRequested: root.service.removeImage(modelData.id)
      }
    }
  }

  PlainText {
    theme: root.theme
    isDim: true
    Layout.fillWidth: true
    visible: root.rows.length === 0
    horizontalAlignment: Text.AlignHCenter
    text: root.strings.t("images.empty")
  }

  PanelSeparator { Layout.fillWidth: true; visible: root.dangling.length > 0; foreground: root.theme.foreground }

  RowLayout {
    Layout.fillWidth: true
    visible: root.dangling.length > 0
    spacing: Style.space(12)

    ColumnLayout {
      Layout.fillWidth: true
      spacing: Style.space(3)
      PlainText { theme: root.theme; Layout.fillWidth: true; text: root.strings.tn("images.danglingCount", root.dangling.length).arg(root.dangling.length); font.pixelSize: Style.font.bodySmall }
      PlainText { theme: root.theme; isDim: true; Layout.fillWidth: true; text: root.strings.t("images.danglingNote"); font.pixelSize: Style.font.caption }
    }

    TintedButton {
      iconText: "\uf1f8"
      text: root.strings.t("images.cleanUp")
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
