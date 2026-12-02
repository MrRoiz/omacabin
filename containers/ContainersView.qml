// Pattern: Strategy (see Panel.qml) — the Containers tab: quick run, the list
// of running containers, the filter, and stop actions.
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
  property double now: Date.now()

  property int cursorIndex: -1

  signal detailRequested(string id)
  signal stopAllRequested()

  readonly property var rows: Model.filterContainers(listHeader.query, service ? service.containers : [])
  readonly property bool isEditing: quickRun.field.activeFocus || listHeader.field.activeFocus
  readonly property var selected: cursorIndex >= 0 && cursorIndex < rows.length ? rows[cursorIndex] : null

  // Strategy interface ----------------------------------------------------------

  function move(dy) {
    if (rows.length === 0) return
    cursorIndex = Math.max(0, Math.min(rows.length - 1, cursorIndex + dy))
  }

  function activate() {
    if (selected) detailRequested(selected.id)
  }

  function remove() {
    if (selected) service.stop([selected.id])
  }

  function textKey(text) {
    if (text === "s") { remove(); return true }
    if (text === "S") { stopAllRequested(); return true }
    if (text === "/") { quickRun.focusField(); return true }
    if (text === "f") { listHeader.open(); return true }
    return false
  }

  function cancel() {
    return listHeader.cancel()
  }

  // -----------------------------------------------------------------------------

  function uptimeText(container) {
    var parts = Model.uptimeParts(Model.uptimeSeconds(container.startedAt, now))
    return strings.tn("uptime." + parts.unit, parts.count).arg(parts.count)
  }

  onRowsChanged: if (cursorIndex >= rows.length) cursorIndex = rows.length - 1

  spacing: Style.space(16)

  QuickRun {
    id: quickRun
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
    label: root.strings.t("containers.running")
    meta: query !== ""
      ? root.strings.t("filter.count").arg(root.rows.length).arg(root.service.containers.length)
      : ""
    filterLabel: root.strings.t("containers.filter")
    placeholder: root.strings.t("filter.placeholder")
  }

  ColumnLayout {
    Layout.fillWidth: true
    spacing: Style.space(8)

    Repeater {
      model: root.rows
      ContainerRow {
        required property var modelData
        required property int index
        Layout.fillWidth: true
        theme: root.theme
        container: modelData
        sample: root.service.stats[modelData.id]
        isStopping: root.service.stoppingIds[modelData.id] === true
        hasCursor: index === root.cursorIndex
        uptimeText: root.uptimeText(modelData)
        stoppingText: root.strings.t("containers.stopping")
        stopLabel: root.strings.t("containers.stop").arg(modelData.name)
        onPointed: root.cursorIndex = index
        onOpened: root.detailRequested(modelData.id)
        onStopRequested: root.service.stop([modelData.id])
      }
    }
  }

  PlainText {
    theme: root.theme
    isDim: true
    Layout.fillWidth: true
    Layout.topMargin: Style.space(12)
    Layout.bottomMargin: Style.space(12)
    visible: root.rows.length === 0
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
    text: listHeader.query !== ""
      ? root.strings.t("containers.noMatch").arg(listHeader.query)
      : root.strings.t("containers.empty")
  }
}
