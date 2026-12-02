// Quick run: type an image, pick a local match or a Docker Hub result, and
// start a throwaway `docker run -d --rm` container.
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

  readonly property int localSuggestionLimit: 4
  readonly property int suggestionLimit: 8
  readonly property int searchDelayMs: 350

  readonly property string query: imageField.text.trim()
  readonly property var localImages: service ? service.images : []
  readonly property var hubResults: service && service.searchedTerm === query ? service.searchResults : []
  readonly property var suggestions: Model.mergeSuggestions(
    Model.matchLocalImages(query, localImages, localSuggestionLimit),
    hubResults,
    suggestionLimit
  )
  readonly property bool isSearchable: Model.isSearchableQuery(query)
  readonly property bool isSearchPending: isSearchable && service !== null && service.searchedTerm !== query
  readonly property bool isSearchFailed: service !== null && service.searchedTerm === query && service.isSearchFailed
  readonly property string chosenRef: suggestionIndex >= 0 && suggestionIndex < suggestions.length ? suggestions[suggestionIndex].ref : query
  readonly property bool needsDownload: Model.isValidImage(chosenRef) && !Model.isLocalImage(chosenRef, localImages)
  readonly property bool isPulling: service ? service.runState === "pulling" : false
  readonly property bool isStarting: service ? service.runState === "starting" : false
  readonly property bool isBusy: isPulling || isStarting
  readonly property bool isDisabled: service ? service.daemonState !== "ok" : true
  readonly property string error: isInvalid ? strings.t("quickRun.invalid") : (service ? service.runError : "")

  function focusField() {
    imageField.forceActiveFocus()
  }

  function submit() {
    var chosen = chosenRef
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

  // Docker Hub is searched once typing pauses.
  Timer {
    id: searchTimer
    interval: root.searchDelayMs
    onTriggered: if (root.isSearchable && root.service) root.service.searchHub(root.query)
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
      searchTimer.restart()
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

  // Local images that match what was typed, then Docker Hub results.
  Rectangle {
    Layout.fillWidth: true
    visible: imageField.activeFocus && (root.suggestions.length > 0 || root.isSearchPending || root.isSearchFailed)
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
            PlainText {
              theme: root.theme
              isDim: !modelData.isRemote
              text: modelData.isRemote ? "\uf019" : "\uf1b2"
              color: modelData.isRemote ? root.theme.accent : root.theme.dim
              font.pixelSize: Style.font.caption
            }
            PlainText { theme: root.theme; Layout.fillWidth: true; text: modelData.ref; font.pixelSize: Style.font.bodySmall }
            PlainText {
              theme: root.theme
              visible: modelData.isRemote === true && modelData.isOfficial === true
              text: root.strings.t("quickRun.official")
              color: root.theme.success
              font.pixelSize: Style.font.caption
            }
            PlainText {
              theme: root.theme
              isDim: true
              text: modelData.isRemote && !modelData.isTag ? "\uf005 " + Model.formatCount(modelData.stars) : Model.formatBytes(modelData.sizeBytes)
              font.pixelSize: Style.font.caption
            }
          }
        }
      }

      PlainText {
        Layout.fillWidth: true
        Layout.leftMargin: Style.space(8)
        Layout.topMargin: Style.space(4)
        Layout.bottomMargin: Style.space(4)
        visible: root.isSearchPending || root.isSearchFailed
        theme: root.theme
        isDim: true
        text: root.isSearchFailed ? root.strings.t("quickRun.searchFailed") : root.strings.t("quickRun.searching")
        font.pixelSize: Style.font.caption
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
