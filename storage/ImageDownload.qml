// The Images tab's download field: search Docker Hub (see ImagePicker) and
// pull an image without running it.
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

  readonly property bool isBusy: service ? service.isRunning : false
  readonly property bool isPulling: isBusy && service.isDownloadOnly
  readonly property bool isDisabled: service ? service.daemonState !== "ok" : true
  // Quick run shares the service's pull; its errors show there.
  readonly property string pullError: service && service.isDownloadOnly ? service.runError : ""
  readonly property string error: isInvalid ? strings.t("quickRun.invalid") : pullError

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
    service.download(chosen)
  }

  // A finished download clears the field for the next one.
  Connections {
    target: root.service
    function onRunStateChanged() {
      var isDownloaded = root.service.runState === "idle" && root.service.runError === "" && root.service.isDownloadOnly
      if (isDownloaded) picker.clear()
    }
  }

  spacing: Style.space(10)
  opacity: isDisabled ? 0.45 : 1

  SectionLabel {
    theme: root.theme
    text: root.strings.t("download.label")
  }

  ImagePicker {
    id: picker
    Layout.fillWidth: true
    enabled: !root.isBusy && !root.isDisabled
    theme: root.theme
    strings: root.strings
    service: root.service
    placeholder: root.strings.t("download.placeholder")
    localLimit: 0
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
    enabled: !root.isBusy && !root.isDisabled && picker.query !== ""
    fill: root.isPulling ? root.theme.accentSoft : root.theme.accent
    borderColor: fill
    iconText: root.isPulling ? "" : ""
    iconSpinning: root.isPulling
    text: root.isPulling ? root.strings.t("quickRun.downloading") : root.strings.t("download.download")
    foreground: root.isPulling ? root.theme.accent : root.theme.onAccent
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
}
