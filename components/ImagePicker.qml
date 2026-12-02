// An image field with suggestions: local images that match, then Docker Hub
// results, or a repository's tags after a colon ("redis:7"). Hub results
// already on this machine are left out. Used by quick run and by the Images
// tab's download field.
import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui
import "../docker/Model.js" as Model

ColumnLayout {
  id: root

  property QtObject theme: null
  property var strings: null
  property var service: null
  property string placeholder: ""
  // How many local matches lead the list; 0 lists Docker Hub only.
  property int localLimit: 4
  property bool hasError: false

  readonly property alias field: imageField
  readonly property string query: imageField.text.trim()
  readonly property string chosenRef: suggestionIndex >= 0 && suggestionIndex < suggestions.length ? suggestions[suggestionIndex].ref : query
  readonly property bool isChosenLocal: Model.isLocalImage(chosenRef, localImages)

  signal submitted()
  // Typing changed the query; consumers clear their own errors.
  signal edited()

  property int suggestionIndex: -1

  readonly property int suggestionLimit: 8
  readonly property int searchDelayMs: 350

  readonly property var localImages: service ? service.images : []
  readonly property var hubResults: service && service.searchedTerm === query ? Model.withoutLocal(service.searchResults, localImages) : []
  readonly property var localMatches: localLimit > 0 ? Model.matchLocalImages(query, localImages, localLimit) : []
  readonly property var suggestions: Model.mergeSuggestions(
    localMatches,
    hubResults,
    suggestionLimit
  )
  readonly property bool isSearchable: Model.isSearchableQuery(query)
  readonly property bool isSearchPending: isSearchable && service !== null && service.searchedTerm !== query
  readonly property bool isSearchFailed: service !== null && service.searchedTerm === query && service.isSearchFailed

  function focusField() {
    imageField.forceActiveFocus()
  }

  function clear() {
    imageField.text = ""
    suggestionIndex = -1
  }

  // Puts the chosen suggestion in the field, so the consumer reads one value.
  function choose() {
    imageField.text = chosenRef
    suggestionIndex = -1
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

  spacing: Style.space(10)

  TextField {
    id: imageField
    Layout.fillWidth: true
    placeholderText: root.placeholder
    foreground: root.hasError ? root.theme.urgent : root.theme.foreground
    accent: root.theme.accent
    font.family: root.theme.fontFamily
    onTextEdited: {
      root.suggestionIndex = -1
      root.edited()
      searchTimer.restart()
    }
    onAccepted: root.submitted()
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
            onClicked: root.submitted()
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Style.space(8)
            anchors.rightMargin: Style.space(8)
            spacing: Style.space(8)
            PlainText {
              theme: root.theme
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
}
