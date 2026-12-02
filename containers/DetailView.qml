// Pattern: Strategy (see Panel.qml) — one container in depth: live usage with a
// CPU history graph, details, ports, mounts, logs and stop.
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
  property string containerId: ""
  property double now: Date.now()

  signal backRequested()

  readonly property var container: service ? service.containerById(containerId) : null
  readonly property var sample: service ? service.stats[containerId] : undefined
  readonly property var history: service ? (service.history[containerId] || []) : []
  readonly property bool hasSample: sample !== undefined && sample !== null
  readonly property bool isStopping: service ? service.stoppingIds[containerId] === true : false
  readonly property real peakCpu: history.length > 0 ? Math.max.apply(null, history) : 0
  readonly property bool isEditing: false

  // Strategy interface ----------------------------------------------------------

  function move(dy) {}
  function activate() {}

  function remove() {
    if (container) service.stop([containerId])
  }

  function textKey(text) {
    if (text === "s") { remove(); return true }
    if (text === "o") { service.openLogs(containerId); return true }
    if (text === "c") { service.copyText(containerId); return true }
    return false
  }

  function cancel() {
    backRequested()
    return true
  }

  // -----------------------------------------------------------------------------

  function uptimeText() {
    if (!container) return ""
    var parts = Model.uptimeParts(Model.uptimeSeconds(container.startedAt, now))
    return strings.tn("uptime." + parts.unit, parts.count).arg(parts.count)
  }

  // The container stopped (or was removed) while we were looking at it.
  onContainerChanged: if (!container && service && service.daemonState === "ok") backRequested()

  spacing: Style.space(16)

  Button {
    Layout.alignment: Qt.AlignLeft
    iconText: LayoutMirroring.enabled ? "\uf054" : "\uf053"
    text: root.strings.t("tabs.containers")
    bordered: true
    foreground: root.theme.foreground
    accent: root.theme.accent
    fontFamily: root.theme.fontFamily
    fontSize: Style.font.bodySmall
    onClicked: root.backRequested()
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: Style.space(14)
    visible: root.container !== null

    ColumnLayout {
      Layout.fillWidth: true
      spacing: Style.space(3)
      PlainText { theme: root.theme; Layout.fillWidth: true; text: root.container ? root.container.name : ""; font.pixelSize: Style.font.heading; font.bold: true }
      PlainText { theme: root.theme; isDim: true; Layout.fillWidth: true; text: root.container ? "\uf1b2  " + root.container.image : ""; font.pixelSize: Style.font.bodySmall }
    }

    Rectangle {
      visible: root.container !== null && root.container.health !== ""
      implicitWidth: healthLabel.implicitWidth + Style.space(18)
      implicitHeight: healthLabel.implicitHeight + Style.space(8)
      radius: height / 2
      color: Util.alpha(healthLabel.color, 0.15)
      PlainText {
        id: healthLabel
        anchors.centerIn: parent
        theme: root.theme
        text: root.container ? root.container.health : ""
        color: root.container && root.container.health === "unhealthy" ? root.theme.urgent : root.theme.accent
        font.pixelSize: Style.font.caption
        font.bold: true
      }
    }
  }

  // Usage ------------------------------------------------------------------------

  RowLayout {
    Layout.fillWidth: true
    PanelSectionHeader { text: root.strings.t("detail.usage"); foreground: root.theme.foreground; fontFamily: root.theme.fontFamily }
    Item { Layout.fillWidth: true }
    PlainText { theme: root.theme; isDim: true; text: root.strings.t("detail.live").arg(root.service ? root.service.statsIntervalSec : 0); font.pixelSize: Style.font.caption }
  }

  Tile {
    theme: root.theme
    ColumnLayout {
      anchors.fill: parent
      anchors.margins: Style.space(12)
      spacing: Style.space(6)

      RowLayout {
        Layout.fillWidth: true
        PlainText { theme: root.theme; isDim: true; text: "CPU"; font.pixelSize: Style.font.caption }
        Item { Layout.fillWidth: true }
        PlainText { theme: root.theme; text: root.hasSample ? Model.formatPercent(root.sample.cpu) : "—"; font.bold: true }
      }

      Canvas {
        id: graph
        Layout.fillWidth: true
        implicitHeight: Style.space(48)
        Accessible.role: Accessible.Graphic
        Accessible.name: root.strings.t("detail.cpuGraph").arg(Model.formatPercent(root.peakCpu))
        onPaint: {
          var context = getContext("2d")
          context.reset()
          var samples = root.history
          if (samples.length < 2) return
          var top = Math.max(root.peakCpu, 1)
          context.strokeStyle = root.theme.accent
          context.lineWidth = 1.6
          context.lineJoin = "round"
          context.beginPath()
          for (var i = 0; i < samples.length; i++) {
            var x = i / (samples.length - 1) * width
            var y = height - 2 - (samples[i] / top) * (height - 4)
            if (i === 0) context.moveTo(x, y)
            else context.lineTo(x, y)
          }
          context.stroke()
        }
        Connections {
          target: root
          function onHistoryChanged() { graph.requestPaint() }
        }
      }

      RowLayout {
        Layout.fillWidth: true
        PlainText { theme: root.theme; isDim: true; text: root.strings.t("detail.graphStart"); font.pixelSize: Style.font.caption }
        Item { Layout.fillWidth: true }
        PlainText { theme: root.theme; isDim: true; text: root.strings.t("detail.peak").arg(Model.formatPercent(root.peakCpu)); font.pixelSize: Style.font.caption }
        Item { Layout.fillWidth: true }
        PlainText { theme: root.theme; isDim: true; text: root.strings.t("detail.now"); font.pixelSize: Style.font.caption }
      }
    }
  }

  Tile {
    theme: root.theme
    ColumnLayout {
      anchors.fill: parent
      anchors.margins: Style.space(12)
      spacing: Style.space(6)

      Meter {
        Layout.fillWidth: true
        theme: root.theme
        label: root.strings.t("detail.memory")
        value: root.hasSample ? root.strings.t("detail.memoryOf").arg(Model.formatBytes(root.sample.memBytes)).arg(Model.formatBytes(root.sample.memLimitBytes)) : "—"
        fraction: root.hasSample && root.sample.memLimitBytes > 0 ? root.sample.memBytes / root.sample.memLimitBytes : 0
        barColor: Qt.lighter(root.theme.accent, 1.3)
      }
    }
  }

  GridLayout {
    Layout.fillWidth: true
    columns: 3
    columnSpacing: Style.space(8)

    SmallTile { theme: root.theme; label: root.strings.t("detail.network"); first: root.hasSample ? "↓ " + Model.formatBytes(root.sample.netIn) : "—"; second: root.hasSample ? "↑ " + Model.formatBytes(root.sample.netOut) : "" }
    SmallTile { theme: root.theme; label: root.strings.t("detail.disk"); first: root.hasSample ? root.strings.t("detail.read").arg(Model.formatBytes(root.sample.blockRead)) : "—"; second: root.hasSample ? root.strings.t("detail.write").arg(Model.formatBytes(root.sample.blockWrite)) : "" }
    SmallTile { theme: root.theme; label: root.strings.t("detail.processes"); first: root.hasSample ? String(root.sample.pids) : "—"; second: "PIDs" }
  }

  PanelSeparator { Layout.fillWidth: true; foreground: root.theme.foreground }

  // Details ----------------------------------------------------------------------

  PanelSectionHeader { text: root.strings.t("detail.details"); foreground: root.theme.foreground; fontFamily: root.theme.fontFamily }

  GridLayout {
    Layout.fillWidth: true
    columns: 2
    columnSpacing: Style.space(12)
    rowSpacing: Style.space(8)
    visible: root.container !== null

    DetailKey { theme: root.theme; text: root.strings.t("detail.status") }
    DetailValue { theme: root.theme; text: root.uptimeText() }

    DetailKey { theme: root.theme; text: root.strings.t("detail.id") }
    RowLayout {
      Layout.fillWidth: true
      DetailValue { theme: root.theme; Layout.fillWidth: false; text: root.container ? root.container.shortId : "" }
      PanelActionButton {
        iconText: "\uf0c5"
        tooltipText: root.strings.t("detail.copyId")
        foreground: root.theme.foreground
        fontFamily: root.theme.fontFamily
        fontSize: Style.font.caption
        bordered: true
        onClicked: root.service.copyText(root.containerId)
      }
      Item { Layout.fillWidth: true }
    }

    DetailKey { theme: root.theme; text: root.strings.t("detail.command") }
    DetailValue { theme: root.theme; text: root.container ? root.container.command : "" }

    DetailKey { theme: root.theme; text: root.strings.t("detail.restart") }
    DetailValue { theme: root.theme; text: root.container ? root.strings.tn("detail.restarts", root.container.restartCount).arg(root.container.restartPolicy).arg(root.container.restartCount) : "" }

    DetailKey { theme: root.theme; visible: root.container !== null && root.container.composeProject !== ""; text: "Compose" }
    DetailValue { theme: root.theme; visible: root.container !== null && root.container.composeProject !== ""; text: root.container ? root.container.composeProject + " / " + root.container.composeService : "" }

    DetailKey { theme: root.theme; visible: root.container !== null && root.container.networks.length > 0; text: root.strings.t("detail.network") }
    DetailValue { theme: root.theme;
      visible: root.container !== null && root.container.networks.length > 0
      text: root.container ? root.container.networks.map(function(n) { return n.ip !== "" ? n.name + " · " + n.ip : n.name }).join(", ") : ""
    }
  }

  PanelSectionHeader {
    visible: root.container !== null && root.container.ports.length > 0
    text: root.strings.t("detail.ports")
    foreground: root.theme.foreground
    fontFamily: root.theme.fontFamily
  }

  Repeater {
    model: root.container ? root.container.ports : []
    Line {
      required property var modelData
      theme: root.theme
      glyph: "\uf1e6"
      text: modelData.host + ":" + modelData.hostPort + " → " + modelData.containerPort
    }
  }

  PanelSectionHeader {
    visible: root.container !== null && root.container.mounts.length > 0
    text: root.strings.t("detail.mounts")
    foreground: root.theme.foreground
    fontFamily: root.theme.fontFamily
  }

  Repeater {
    model: root.container ? root.container.mounts : []
    Line {
      required property var modelData
      theme: root.theme
      glyph: modelData.type === "volume" ? "\uf1c0" : (modelData.type === "bind" ? "\uf07b" : "\uf2db")
      text: modelData.source + " → " + modelData.destination
      tag: modelData.readOnly ? "ro" : "rw"
    }
  }

  PanelSeparator { Layout.fillWidth: true; foreground: root.theme.foreground }

  RowLayout {
    Layout.fillWidth: true
    spacing: Style.space(8)

    Button {
      Layout.fillWidth: true
      iconText: "\uf489"
      text: root.strings.t("detail.logs")
      bordered: true
      foreground: root.theme.foreground
      accent: root.theme.accent
      fontFamily: root.theme.fontFamily
      onClicked: root.service.openLogs(root.containerId)
    }

    Button {
      Layout.fillWidth: true
      enabled: !root.isStopping
      iconText: root.isStopping ? "\uf110" : "\uf04d"
      iconSpinning: root.isStopping
      text: root.isStopping ? root.strings.t("containers.stopping") : root.strings.t("detail.stop")
      bordered: true
      foreground: root.theme.urgent
      accent: root.theme.urgent
      fontFamily: root.theme.fontFamily
      onClicked: root.remove()
    }
  }

  PlainText {
    theme: root.theme
    isDim: true
    Layout.fillWidth: true
    text: root.strings.t("detail.logsNote")
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
  }

  // Pieces used only by this view ------------------------------------------------

  component Tile: Rectangle {
    property QtObject theme: null
    default property alias content: holder.data
    Layout.fillWidth: true
    // The child fills the tile, so size from its implicit height instead of childrenRect.
    implicitHeight: holder.children.length > 0 ? holder.children[0].implicitHeight + Style.space(24) : 0
    radius: Style.cornerRadius
    color: Util.alpha(theme ? theme.foreground : "white", 0.04)
    border.width: 1
    border.color: Util.alpha(theme ? theme.foreground : "white", 0.1)
    Item { id: holder; anchors.fill: parent }
  }

  component SmallTile: Rectangle {
    id: smallTile
    property QtObject theme: null
    property string label: ""
    property string first: ""
    property string second: ""
    Layout.fillWidth: true
    implicitHeight: tileColumn.implicitHeight + Style.space(20)
    radius: Style.cornerRadius
    color: Util.alpha(theme ? theme.foreground : "white", 0.04)
    border.width: 1
    border.color: Util.alpha(theme ? theme.foreground : "white", 0.1)
    ColumnLayout {
      id: tileColumn
      anchors.fill: parent
      anchors.margins: Style.space(10)
      spacing: Style.space(4)
      PlainText { theme: smallTile.theme; isDim: true; Layout.fillWidth: true; text: smallTile.label; font.pixelSize: Style.font.caption }
      PlainText { theme: smallTile.theme; Layout.fillWidth: true; text: smallTile.first; font.pixelSize: Style.font.bodySmall; font.bold: true }
      PlainText { theme: smallTile.theme; Layout.fillWidth: true; text: smallTile.second; font.pixelSize: Style.font.bodySmall; font.bold: true }
    }
  }

  component DetailKey: PlainText {
    isDim: true
    font.pixelSize: Style.font.bodySmall
    Layout.preferredWidth: Style.space(100)
  }

  component DetailValue: PlainText {
    Layout.fillWidth: true
    font.pixelSize: Style.font.bodySmall
  }

  component Line: Rectangle {
    id: line
    property QtObject theme: null
    property string glyph: ""
    property string text: ""
    property string tag: ""
    Layout.fillWidth: true
    implicitHeight: lineRow.implicitHeight + Style.space(18)
    radius: Style.cornerRadius
    color: Util.alpha(theme ? theme.foreground : "white", 0.03)
    border.width: 1
    border.color: Util.alpha(theme ? theme.foreground : "white", 0.1)
    RowLayout {
      id: lineRow
      anchors.fill: parent
      anchors.margins: Style.space(9)
      spacing: Style.space(8)
      PlainText { theme: line.theme; isDim: true; text: line.glyph; font.pixelSize: Style.font.caption }
      PlainText { theme: line.theme; Layout.fillWidth: true; text: line.text; font.pixelSize: Style.font.bodySmall }
      PlainText { theme: line.theme; isDim: true; visible: line.tag !== ""; text: line.tag; font.pixelSize: Style.font.caption; font.bold: true }
    }
  }
}
