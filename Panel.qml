// Pattern: Strategy — each view (ContainersView, ImagesView, VolumesView,
// DetailView) implements move(dy), activate(), remove(), textKey(text) and
// cancel(), plus an isEditing flag; this panel routes keys to the active view.
// Extend: add a view with that interface, a tab in `tabs` and a Component below.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "components"
import "containers"
import "docker"
import "storage"
import "docker/Model.js" as Model

Panel {
  id: root
  moduleName: "roiz.omacabin"
  ipcTarget: "roiz.omacabin"
  manageIpc: false

  readonly property var tabOrder: ["containers", "images", "volumes"]

  // The keys each view answers to (handled in the key catcher below), shown
  // under the panel; the label is a `keys.*` string.
  readonly property var keyHints: ({
    containers: [["↑↓", "select"], ["⏎", "details"], ["s", "stop"], ["S", "stopAll"], ["/", "quickRun"], ["f", "filter"], ["1 2 3", "tabs"], ["r", "refresh"], ["esc", "close"]],
    images: [["↑↓", "select"], ["⏎", "run"], ["d", "remove"], ["/", "download"], ["f", "filter"], ["1 2 3", "tabs"], ["r", "refresh"], ["esc", "close"]],
    volumes: [["↑↓", "select"], ["d", "remove"], ["f", "filter"], ["1 2 3", "tabs"], ["r", "refresh"], ["esc", "close"]],
    detail: [["esc", "back"], ["o", "logs"], ["s", "stop"], ["c", "copyId"]]
  })
  property string currentTab: "containers"
  // Set while the detail view is open in place of the containers list.
  property string detailId: ""
  property double now: Date.now()

  property bool isConfirmOpen: false
  property string confirmMessage: ""
  property string confirmText: ""
  property var confirmAction: null

  readonly property QtObject theme: QtObject {
    readonly property color foreground: root.bar ? root.bar.foreground : Commons.Color.foreground
    readonly property color accent: Commons.Color.accent
    readonly property color urgent: root.bar ? root.bar.urgent : Commons.Color.urgent
    readonly property color muted: Commons.Color.muted
    readonly property color dim: Qt.darker(foreground, 1.55)
    readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family

    // From the theme's colors.toml; the shell itself only passes the colours above.
    readonly property color success: themeColors.pick("green", accent)
    readonly property color warning: themeColors.pick("yellow", urgent)
    readonly property color memory: themeColors.pick("cyan", Qt.lighter(accent, 1.3))

    // Cards, controls and tinted states, derived so any theme keeps its contrast.
    readonly property color surface: Util.alpha(foreground, 0.035)
    readonly property color surfaceCursor: Util.alpha(accent, 0.07)
    readonly property color inset: Util.alpha(Commons.Color.background, 0.7)
    readonly property color line: Util.alpha(foreground, 0.1)
    readonly property color controlLine: Util.alpha(foreground, 0.18)
    readonly property color accentSoft: Util.alpha(accent, 0.15)
    readonly property color urgentSoft: Util.alpha(urgent, 0.1)
    readonly property color urgentLine: Util.alpha(urgent, 0.45)
    readonly property color onAccent: Commons.Color.background
  }

  ThemePalette { id: themeColors }

  // The bar fits every glyph into one small square, which leaves the wide whale
  // short next to its neighbours, so OmaCabin draws it this much larger.
  readonly property real barIconScale: 1.25

  readonly property bool isDaemonOk: docker.daemonState === "ok"
  readonly property bool isDaemonUnreachable: docker.daemonState === "down" || docker.daemonState === "permission"
  readonly property int runningCount: docker.containers.length
  readonly property var tabs: [
    { value: "containers", label: translations.t("tabs.containers") + " " + runningCount },
    { value: "images", label: translations.t("tabs.images") + " " + docker.images.length },
    { value: "volumes", label: translations.t("tabs.volumes") + (docker.hasVolumes ? " " + docker.volumes.length : "") }
  ]

  // Text ------------------------------------------------------------------------

  function noticeText(notice) {
    if (!notice) return ""
    var text = translations.t(notice.key)
    for (var i = 0; i < notice.args.length; i++) text = text.arg(notice.args[i])
    return text
  }

  function heroMeta() {
    var state = docker.daemonState
    if (state === "unknown") return translations.t("hero.checking")
    if (state === "down") return translations.t("hero.down")
    if (state === "permission") return translations.t("hero.permission")
    if (state === "missing") return translations.t("hero.missing")
    if (currentTab === "images") return translations.tn("hero.images", docker.images.length).arg(docker.images.length)
    if (currentTab === "volumes") return translations.tn("hero.volumes", docker.volumes.length).arg(docker.volumes.length)
    if (runningCount === 0) return translations.t("hero.nothingRunning")
    var meta = translations.tn("hero.running", runningCount).arg(runningCount)
    if (Object.keys(docker.stats).length > 0) {
      meta += " · " + Model.formatPercent(docker.totals.cpu) + " CPU · " + Model.formatBytes(docker.totals.memBytes)
    }
    return meta
  }

  function tooltip() {
    if (!isDaemonOk) return heroMeta()
    if (runningCount === 0) return translations.t("hero.nothingRunning")
    return translations.tn("hero.running", runningCount).arg(runningCount)
  }

  // Red when Docker can't be reached, accent while anything runs or the panel is
  // open, the bar's own colour otherwise.
  function iconColor() {
    if (isDaemonUnreachable) return theme.urgent
    if (opened || runningCount > 0) return theme.accent
    return barForeground
  }

  function currentKeyHints() {
    var view = detailId !== "" ? "detail" : currentTab
    return keyHints[view].map(function(pair) {
      return { key: pair[0], label: translations.t("keys." + pair[1]) }
    })
  }

  // Navigation ------------------------------------------------------------------

  function showTab(tab) {
    if (!isDaemonOk) return
    detailId = ""
    currentTab = tab
    if (tab === "volumes") docker.refreshVolumes()
  }

  function stepTab(step) {
    var index = tabOrder.indexOf(currentTab)
    showTab(tabOrder[(index + step + tabOrder.length) % tabOrder.length])
  }

  function openDetail(id) {
    detailId = id
  }

  function confirm(message, confirmLabel, action) {
    confirmMessage = message
    confirmText = confirmLabel
    confirmAction = action
    isConfirmOpen = true
  }

  function confirmStopAll() {
    if (runningCount === 0) return
    confirm(translations.tn("confirm.stopAll", runningCount).arg(runningCount), translations.t("confirm.stopAllButton"), function() { docker.stopAll() })
  }

  function closeConfirm(isConfirmed) {
    var action = confirmAction
    isConfirmOpen = false
    confirmAction = null
    if (isConfirmed && action) action()
  }

  function focusKeys() {
    Qt.callLater(function() { if (panel.loadedContent) panel.loadedContent.forceActiveFocus() })
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  onOpenedChanged: if (opened) {
    now = Date.now()
    docker.refresh()
    if (currentTab === "volumes") docker.refreshVolumes()
    focusKeys()
  } else {
    isConfirmOpen = false
    detailId = ""
  }

  Commons.Translations {
    id: translations
    directory: Qt.resolvedUrl("i18n")
  }

  Service {
    id: docker
    settings: root.settings
    isWatchingUsage: root.opened && root.currentTab === "containers"
  }

  Timer {
    interval: 10000
    running: root.opened
    repeat: true
    onTriggered: root.now = Date.now()
  }

  ShellIpc {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function toggle(): void { root.toggle() }
    function refresh(): string { docker.refresh(); return "ok" }
  }

  // Bar icon ----------------------------------------------------------------------

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // An empty icon keeps the slot, hover and clicks; the glyph below draws the whale.
    iconComponent: Component { Item {} }
    foreground: root.iconColor()
    dimmed: docker.daemonState === "missing"
    tooltipText: root.tooltip()
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.RightButton) docker.refresh()
      else root.toggle()
    }
  }

  OpticalGlyph {
    anchors.centerIn: button
    // Center exactly, as the bar's own icons do: snapping to a whole pixel
    // lifts the 15 px whale half a pixel in the 26 px bar.
    anchors.alignWhenCentered: false
    width: paintedSize
    height: paintedSize
    text: "\uf308"
    fontFamily: button.fontFamily
    fontSize: button.fontSize
    paintedSize: Style.bar.iconSize * root.barIconScale
    color: root.iconColor()
    scale: button.pressScale
    opacity: button.opacity
  }

  // Panel -------------------------------------------------------------------------

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(400))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(680))

    // A FocusScope hands focus to the key catcher; keys it lets through bubble here.
    content: FocusScope {
      id: contentRoot
      readonly property Item view: viewLoader.item
      // The key hints sit below the scrolling content and reach into the panel's
      // bottom padding, so only the part above that padding adds height.
      readonly property real hintsGap: Style.space(12)
      implicitHeight: column.implicitHeight + hintsGap + keyHints.implicitHeight - panel.padding
      anchors.fill: parent

      // Keys reach the confirm dialog first while it is open.
      Keys.onPressed: function(event) {
        if (root.isConfirmOpen && confirmDialog.handleKey(event)) event.accepted = true
      }

      PanelKeyCatcher {
        id: keyCatcher
        anchors.fill: parent
        blocked: root.isConfirmOpen || (contentRoot.view !== null && contentRoot.view.isEditing)
        onMoveRequested: function(dx, dy) {
          if (!contentRoot.view) return
          if (dy !== 0) contentRoot.view.move(dy)
          else if (root.detailId === "") root.stepTab(LayoutMirroring.enabled ? -dx : dx)
        }
        onActivateRequested: if (contentRoot.view) contentRoot.view.activate()
        onDeleteRequested: if (contentRoot.view) contentRoot.view.remove()
        onCloseRequested: if (!contentRoot.view || !contentRoot.view.cancel()) root.close()
        onTabRequested: function(direction) { root.switchPanel(direction) }
        onTextKey: function(text) {
          if (text === "r") { docker.refresh(); if (root.currentTab === "volumes") docker.refreshVolumes(); return }
          if (text === "1" || text === "2" || text === "3") { root.showTab(root.tabOrder[parseInt(text, 10) - 1]); return }
          if (text === "[" || text === "]") { root.stepTab(text === "]" ? 1 : -1); return }
          if (contentRoot.view) contentRoot.view.textKey(text)
        }

        Flickable {
          id: flick
          // The thin scroll bar sits in the panel's right padding (left when
          // mirrored), so the content keeps its place and even margins.
          readonly property real scrollGutter: scrollBar.width + Style.space(4)
          anchors.top: parent.top
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: keyHints.top
          anchors.bottomMargin: contentRoot.hintsGap
          anchors.rightMargin: LayoutMirroring.enabled ? 0 : -scrollGutter
          anchors.leftMargin: LayoutMirroring.enabled ? -scrollGutter : 0
          contentWidth: width
          contentHeight: column.implicitHeight
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          interactive: contentHeight > height
          ScrollBar.vertical: ScrollBar {
            id: scrollBar
            policy: ScrollBar.AsNeeded
            width: Style.space(4)
            padding: 0
          }

          // A container's details start at the top, wherever the list was scrolled.
          Connections {
            target: root
            function onDetailIdChanged() { if (root.detailId !== "") flick.contentY = 0 }
          }

          ColumnLayout {
            id: column
            x: LayoutMirroring.enabled ? flick.scrollGutter : 0
            width: flick.width - flick.scrollGutter
            spacing: Style.space(16)

            Hero {
              Layout.fillWidth: true
              visible: root.detailId === ""
              theme: root.theme
              title: "Docker"
              meta: root.heroMeta()
              metaColor: root.isDaemonUnreachable ? root.theme.urgent : root.theme.dim
              isActive: root.isDaemonOk

              TintedButton {
                visible: root.currentTab === "containers" && root.runningCount > 0
                iconText: "\uf04d"
                text: translations.t("confirm.stopAllButton")
                foreground: root.theme.urgent
                accent: root.theme.urgent
                fill: root.theme.urgentSoft
                borderColor: root.theme.urgentLine
                fontFamily: root.theme.fontFamily
                fontSize: Style.font.bodySmall
                onClicked: root.confirmStopAll()
              }
            }

            ViewTabs {
              Layout.fillWidth: true
              visible: root.detailId === ""
              opacity: root.isDaemonOk ? 1 : 0.45
              enabled: root.isDaemonOk
              theme: root.theme
              tabs: root.tabs
              current: root.currentTab
              onSelected: function(value) { root.showTab(value) }
            }

            StatusLine {
              Layout.fillWidth: true
              theme: root.theme
              tone: docker.notice ? docker.notice.tone : "done"
              text: root.noticeText(docker.notice)
            }

            // Docker can't be reached: say why and how to fix it.
            Rectangle {
              Layout.fillWidth: true
              visible: docker.daemonState === "down" || docker.daemonState === "permission" || docker.daemonState === "missing"
              implicitHeight: problem.implicitHeight + Style.space(28)
              radius: Style.cornerRadius
              color: Util.alpha(root.theme.urgent, 0.08)
              border.width: 1
              border.color: Util.alpha(root.theme.urgent, 0.4)

              ColumnLayout {
                id: problem
                anchors.fill: parent
                anchors.margins: Style.space(14)
                spacing: Style.space(10)
                readonly property string state: docker.daemonState
                PlainText { theme: root.theme; Layout.fillWidth: true; text: "\uf071  " + translations.t("problem." + problem.state + ".title"); wrapMode: Text.WordWrap; elide: Text.ElideNone }
                PlainText { theme: root.theme; isDim: true; Layout.fillWidth: true; text: translations.t("problem." + problem.state + ".body"); font.pixelSize: Style.font.bodySmall; wrapMode: Text.WordWrap; elide: Text.ElideNone }
                PlainText { theme: root.theme; Layout.fillWidth: true; text: translations.t("problem." + problem.state + ".command"); font.pixelSize: Style.font.bodySmall }
              }
            }

            Loader {
              id: viewLoader
              Layout.fillWidth: true
              sourceComponent: root.detailId !== "" ? detailComponent
                : root.currentTab === "images" ? imagesComponent
                : root.currentTab === "volumes" ? volumesComponent
                : containersComponent
            }
          }
        }

        // Pinned to the panel's bottom edge, outside the scroll.
        KeyHints {
          id: keyHints
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.leftMargin: -panel.padding
          anchors.rightMargin: -panel.padding
          anchors.bottomMargin: -panel.padding
          bleed: panel.padding
          theme: root.theme
          hints: root.currentKeyHints()
        }

        ConfirmDialog {
          id: confirmDialog
          anchors.fill: parent
          z: 10
          opened: root.isConfirmOpen
          message: root.confirmMessage
          confirmText: root.confirmText
          cancelText: translations.t("common.cancel")
          foreground: root.theme.foreground
          selectedText: root.theme.urgent
          fontFamily: root.theme.fontFamily
          onCanceled: root.closeConfirm(false)
          onConfirmed: root.closeConfirm(true)
        }
      }

      // Leaving a text field hands the keys back to the panel.
      Connections {
        target: contentRoot.view
        ignoreUnknownSignals: true
        function onIsEditingChanged() { if (!contentRoot.view.isEditing) root.focusKeys() }
      }
    }
  }

  // Views -------------------------------------------------------------------------

  Component {
    id: containersComponent
    ContainersView {
      theme: root.theme
      strings: translations
      service: docker
      now: root.now
      onDetailRequested: function(id) { root.openDetail(id) }
      onStopAllRequested: root.confirmStopAll()
    }
  }

  Component {
    id: imagesComponent
    ImagesView {
      theme: root.theme
      strings: translations
      service: docker
      onConfirmRequested: function(message, confirmLabel, action) { root.confirm(message, confirmLabel, action) }
    }
  }

  Component {
    id: volumesComponent
    VolumesView {
      theme: root.theme
      strings: translations
      service: docker
      onConfirmRequested: function(message, confirmLabel, action) { root.confirm(message, confirmLabel, action) }
    }
  }

  Component {
    id: detailComponent
    DetailView {
      theme: root.theme
      strings: translations
      service: docker
      containerId: root.detailId
      now: root.now
      onBackRequested: root.detailId = ""
    }
  }
}
