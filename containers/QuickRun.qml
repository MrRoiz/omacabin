// Quick run: type an image, pick a local match or download it, and start a
// throwaway `docker run -d --rm` container.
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
  readonly property alias field: imageField

  property int suggestionIndex: -1
  property bool isInvalid: false

  readonly property string query: imageField.text.trim()
  readonly property var suggestions: Model.matchLocalImages(query, service ? service.images : [], 6)
  readonly property bool isLocal: Model.isLocalImage(query, service ? service.images : [])
  readonly property bool needsDownload: query !== "" && Model.isValidImage(query) && !isLocal
  readonly property bool isPulling: service ? service.runState === "pulling" : false
  readonly property bool isStarting: service ? service.runState === "starting" : false
  readonly property bool isBusy: isPulling || isStarting
  readonly property bool isDisabled: service ? service.daemonState !== "ok" : true
  readonly property string error: isInvalid ? strings.t("quickRun.invalid") : (service ? service.runError : "")

  function focusField() {
    imageField.forceActiveFocus()
  }

  function submit() {
    var chosen = suggestionIndex >= 0 && suggestionIndex < suggestions.length ? suggestions[suggestionIndex].ref : query
    if (!Model.isValidImage(chosen)) {
      isInvalid = true
      return
    }
    imageField.text = chosen
    if (service.run(chosen)) suggestionIndex = -1
  }

  function moveSuggestion(step) {
    if (suggestions.length === 0) return
    suggestionIndex = Math.max(-1, Math.min(suggestions.length - 1, suggestionIndex + step))
  }

  function completeSuggestion() {
    var index = Math.max(0, suggestionIndex)
    if (index < suggestions.length) imageField.text = suggestions[index].ref
    suggestionIndex = -1
  }

  // A started container clears the field for the next one.
  Connections {
    target: root.service
    function onRunStateChanged() {
      if (root.service.runState === "idle" && root.service.runError === "") imageField.text = ""
    }
  }

  spacing: Style.space(10)
  opacity: isDisabled ? 0.45 : 1

  SectionLabel {
    theme: root.theme
    text: root.strings.t("quickRun.label")
  }

  TextField {
    id: imageField
    Layout.fillWidth: true
    enabled: !root.isBusy && !root.isDisabled
    placeholderText: root.strings.t("quickRun.placeholder")
    foreground: root.isInvalid || root.error !== "" ? root.theme.urgent : root.theme.foreground
    accent: root.theme.accent
    font.family: root.theme.fontFamily
    onTextEdited: {
      root.isInvalid = false
      root.suggestionIndex = -1
      if (root.service) root.service.runError = ""
    }
    onAccepted: root.submit()
    Keys.onPressed: function(event) {
      if (event.key === Qt.Key_Down) { root.moveSuggestion(1); event.accepted = true }
      else if (event.key === Qt.Key_Up) { root.moveSuggestion(-1); event.accepted = true }
      else if (event.key === Qt.Key_Tab && root.suggestions.length > 0) { root.completeSuggestion(); event.accepted = true }
      else if (event.key === Qt.Key_Escape) {
        if (imageField.text !== "") imageField.text = ""
        else imageField.focus = false
        event.accepted = true
      }
    }
  }

  // Local images that match what was typed.
  Rectangle {
    Layout.fillWidth: true
    visible: imageField.activeFocus && root.suggestions.length > 0
    implicitHeight: suggestionColumn.implicitHeight + Style.space(8)
    radius: Style.cornerRadius
    color: Util.alpha(root.theme.foreground, 0.04)
    border.width: 1
    border.color: Util.alpha(root.theme.foreground, 0.12)

    ColumnLayout {
      id: suggestionColumn
      anchors.fill: parent
      anchors.margins: Style.space(4)
      spacing: Style.space(2)

      Repeater {
        model: root.suggestions
        CursorSurface {
          required property var modelData
          required property int index
          Layout.fillWidth: true
          implicitHeight: Style.space(30)
          hasCursor: index === root.suggestionIndex
          foreground: root.theme.foreground
          accent: root.theme.accent

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: root.suggestionIndex = index
            onClicked: {
              imageField.text = modelData.ref
              root.submit()
            }
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Style.space(8)
            anchors.rightMargin: Style.space(8)
            spacing: Style.space(8)
            PlainText { theme: root.theme; isDim: true; text: "\uf1b2"; font.pixelSize: Style.font.caption }
            PlainText { theme: root.theme; Layout.fillWidth: true; text: modelData.ref; font.pixelSize: Style.font.bodySmall }
            PlainText { theme: root.theme; isDim: true; text: Model.formatBytes(modelData.sizeBytes); font.pixelSize: Style.font.caption }
          }
        }
      }
    }
  }

  // Not on this machine: say it will be downloaded before anything runs.
  Rectangle {
    Layout.fillWidth: true
    visible: root.needsDownload && !root.isBusy && root.error === ""
    implicitHeight: downloadRow.implicitHeight + Style.space(20)
    radius: Style.cornerRadius
    color: Util.alpha(root.theme.foreground, 0.04)
    border.width: 1
    border.color: Util.alpha(root.theme.foreground, 0.12)

    RowLayout {
      id: downloadRow
      anchors.fill: parent
      anchors.margins: Style.space(10)
      spacing: Style.space(9)
      PlainText { theme: root.theme; Layout.alignment: Qt.AlignTop; text: "\uf019"; color: root.theme.accent; font.pixelSize: Style.font.bodySmall }
      PlainText {
        theme: root.theme
        Layout.fillWidth: true
        text: root.strings.t("quickRun.willDownload").arg(root.query)
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.WordWrap
        elide: Text.ElideNone
      }
    }
  }

  StatusLine {
    Layout.fillWidth: true
    theme: root.theme
    tone: "error"
    text: root.error
  }

  TintedButton {
    Layout.fillWidth: true
    enabled: !root.isBusy && !root.isDisabled && root.query !== ""
    fill: root.isBusy ? root.theme.accentSoft : root.theme.accent
    borderColor: fill
    iconText: root.isBusy ? "\uf110" : (root.needsDownload ? "\uf019" : "\uf04b")
    iconSpinning: root.isBusy
    text: root.isPulling ? root.strings.t("quickRun.downloading")
        : root.isStarting ? root.strings.t("quickRun.starting")
        : root.needsDownload ? root.strings.t("quickRun.downloadAndRun")
        : root.strings.t("quickRun.run")
    foreground: root.isBusy ? root.theme.accent : root.theme.onAccent
    accent: root.theme.accent
    fontFamily: root.theme.fontFamily
    onClicked: root.submit()
  }

  Meter {
    Layout.fillWidth: true
    visible: root.isPulling
    theme: root.theme
    label: root.strings.t("quickRun.pulling").arg(root.service ? root.service.runImage : "")
    value: root.service && root.service.pullProgress.total > 0
      ? root.strings.t("quickRun.layers").arg(root.service.pullProgress.done).arg(root.service.pullProgress.total)
      : ""
    fraction: root.service && root.service.pullProgress.total > 0 ? root.service.pullProgress.done / root.service.pullProgress.total : 0
  }

  PlainText {
    theme: root.theme
    isDim: true
    Layout.fillWidth: true
    visible: !root.isBusy
    text: root.strings.t("quickRun.note")
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
  }
}
