// Quick run: pick an image (see ImagePicker) and start a throwaway
// `docker run -d --rm` container.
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
  readonly property alias field: picker.field

  property bool isInvalid: false

  readonly property string query: picker.query
  readonly property bool needsDownload: Model.isValidImage(picker.chosenRef) && !picker.isChosenLocal
  readonly property bool isPulling: service ? service.runState === "pulling" : false
  readonly property bool isStarting: service ? service.runState === "starting" : false
  readonly property bool isBusy: isPulling || isStarting
  readonly property bool isDisabled: service ? service.daemonState !== "ok" : true
  // The Images tab's downloads share the service's pull; their errors show there.
  readonly property string runError: service && !service.isDownloadOnly ? service.runError : ""
  readonly property string error: isInvalid ? strings.t("quickRun.invalid") : runError

  function focusField() {
    picker.focusField()
  }

  function submit() {
    picker.choose()
    var chosen = picker.query
    if (!Model.isValidImage(chosen)) {
      isInvalid = true
      return
    }
    service.run(chosen)
  }

  // A started container clears the field for the next one.
  Connections {
    target: root.service
    function onRunStateChanged() {
      var isStarted = root.service.runState === "idle" && root.service.runError === "" && !root.service.isDownloadOnly
      if (isStarted) picker.clear()
    }
  }

  spacing: Style.space(10)
  opacity: isDisabled ? 0.45 : 1

  SectionLabel {
    theme: root.theme
    text: root.strings.t("quickRun.label")
  }

  ImagePicker {
    id: picker
    Layout.fillWidth: true
    enabled: !root.isBusy && !root.isDisabled
    theme: root.theme
    strings: root.strings
    service: root.service
    placeholder: root.strings.t("quickRun.placeholder")
    hasError: root.error !== ""
    onEdited: {
      root.isInvalid = false
      if (root.service) root.service.runError = ""
    }
    onSubmitted: root.submit()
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
