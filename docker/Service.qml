// Pattern: Facade — Service is the only place OmaCabin runs the docker CLI. Views
// read its properties and call its methods; every command is an argv list, and
// every id or image passed back to docker is validated in Model.js first.
// Extend: add a Process and a method here, and a parser in Model.js.
import QtQuick
import Quickshell
import Quickshell.Io
import "Model.js" as Model

Item {
  id: root

  property var settings: ({})
  // Set by the panel: stats are only sampled while someone is looking.
  property bool isWatchingUsage: false

  // "unknown" until the first poll, then "ok", "down", "permission" or "missing".
  property string daemonState: "unknown"
  property var containers: []
  property var stats: ({})
  property var history: ({})
  property var images: []
  property var volumes: []
  property bool hasVolumes: false
  property var stoppingIds: ({})

  // Quick run and downloads: "idle", "pulling" or "starting".
  property string runState: "idle"
  // True while pulling for the Images tab's download, which starts nothing.
  property bool isDownloadOnly: false
  property string runImage: ""
  property var pullProgress: ({ layers: {}, total: 0, done: 0 })
  property string runError: ""

  // Docker Hub search for quick run: results belong to searchedTerm.
  property string searchedTerm: ""
  property var searchResults: []
  property bool isSearchFailed: false
  readonly property bool isSearching: searchProcess.running

  // The last outcome, for the panel's status line: { tone, key, args }.
  // Keys are translated by the panel; tone is success, done, busy or error.
  property var notice: null

  readonly property int refreshIntervalSec: intSetting("refreshIntervalSec", 10, 3, 3600)
  readonly property int statsIntervalSec: intSetting("statsIntervalSec", 3, 2, 60)
  readonly property var totals: Model.totals(containers, stats)
  readonly property bool isRunning: runState !== "idle"
  readonly property int searchLimit: 8
  // Docker Hub's tag list is buffered in the shell: curl stops past this size.
  readonly property string hubMaxResponseSize: "1M"

  property string _pendingStartId: ""
  property string _pendingSearchTerm: ""

  function intSetting(name, fallback, min, max) {
    var value = settings ? settings[name] : undefined
    var number = parseInt(String(value === undefined || value === null ? fallback : value), 10)
    if (!isFinite(number)) number = fallback
    return Math.max(min, Math.min(max, number))
  }

  // Polling ---------------------------------------------------------------------

  function refresh() {
    if (!containersProcess.running) containersProcess.running = true
    if (!imagesProcess.running) imagesProcess.running = true
  }

  function refreshVolumes() {
    if (!volumesProcess.running) volumesProcess.running = true
  }

  function sampleStats() {
    if (!statsProcess.running && containers.length > 0) statsProcess.running = true
  }

  function containerById(id) {
    for (var i = 0; i < containers.length; i++) {
      if (containers[i].id === id) return containers[i]
    }
    return null
  }

  function applyContainers(text) {
    containers = Model.parseContainers(text)
    daemonState = "ok"
    announceStartedContainer()
  }

  function applyFailure(exitCode, stderr) {
    // bash reports a missing docker binary as 127.
    if (exitCode === 127) {
      daemonState = "missing"
      return true
    }
    var kind = Model.classifyError(stderr)
    if (kind === "other") return false
    daemonState = kind
    containers = []
    stats = ({})
    return true
  }

  function announceStartedContainer() {
    if (_pendingStartId === "") return
    var started = containerById(_pendingStartId)
    if (!started) return
    _pendingStartId = ""
    setNotice("success", "notice.started", [started.name, started.image])
  }

  // Actions ---------------------------------------------------------------------

  function stop(ids) {
    var valid = ids.filter(Model.isValidContainerId)
    if (valid.length === 0 || stopProcess.running) return
    var next = Object.assign({}, stoppingIds)
    for (var i = 0; i < valid.length; i++) next[valid[i]] = true
    stoppingIds = next
    stopProcess.targets = valid
    stopProcess.command = ["docker", "stop"].concat(valid)
    stopProcess.running = true
    if (valid.length > 1) setNotice("busy", "notice.stoppingMany", [valid.length])
  }

  function stopAll() {
    stop(containers.map(function(row) { return row.id }))
  }

  // Starts a throwaway container: pull first when the image is not local, so
  // the panel can show progress, then `docker run -d --rm`.
  function run(image) {
    var ref = String(image || "").trim()
    if (!Model.isValidImage(ref) || isRunning) return false
    runImage = ref
    runError = ""
    isDownloadOnly = false
    if (Model.isLocalImage(ref, images)) {
      startContainer()
      return true
    }
    startPull(ref)
    return true
  }

  // Downloads an image without running it.
  function download(image) {
    var ref = String(image || "").trim()
    if (!Model.isValidImage(ref) || isRunning) return false
    runImage = ref
    runError = ""
    isDownloadOnly = true
    startPull(ref)
    return true
  }

  function startPull(ref) {
    runState = "pulling"
    pullProgress = ({ layers: {}, total: 0, done: 0 })
    pullProcess.command = ["docker", "pull", ref]
    pullProcess.running = true
  }

  // Searches Docker Hub: images by name, or a repository's tags after a colon
  // ("redis:7"). A term typed while a search runs waits for it to end, so only
  // the latest term is searched next.
  function searchHub(term) {
    var isAlreadySearched = term === searchedTerm && !isSearchFailed
    if (!Model.isSearchableQuery(term) || isAlreadySearched) return
    if (searchProcess.running) {
      _pendingSearchTerm = term
      return
    }
    _pendingSearchTerm = ""
    var tagQuery = Model.splitTagQuery(term)
    searchProcess.term = term
    searchProcess.repository = tagQuery ? tagQuery.repository : ""
    searchProcess.command = tagQuery
      ? ["curl", "--fail", "--silent", "--show-error", "--max-time", "8", "--max-filesize", hubMaxResponseSize, Model.hubTagsUrl(tagQuery.repository, tagQuery.tagPrefix, searchLimit)]
      : ["docker", "search", "--limit", String(searchLimit), "--format", "{{json .}}", term]
    searchProcess.running = true
  }

  function startContainer() {
    runState = "starting"
    runProcess.command = ["docker", "run", "--detach", "--rm", runImage]
    runProcess.running = true
  }

  function removeImage(id) {
    if (!Model.isValidImageId(id)) return
    runAction(["docker", "image", "rm", id], "notice.imageRemoved", [Model.shortId(id)])
  }

  function removeVolume(name) {
    if (!Model.isValidVolumeName(name)) return
    runAction(["docker", "volume", "rm", name], "notice.volumeRemoved", [Model.shortId(name)])
  }

  function pruneDanglingImages() {
    runAction(["docker", "image", "prune", "--force"], "notice.imagesPruned", [])
  }

  // Removes exactly the volumes the user confirmed, not whatever is unused by the
  // time docker runs: without --force, docker refuses any that came into use.
  function removeVolumes(names) {
    var isEveryNameValid = names.length > 0 && names.every(Model.isValidVolumeName)
    if (!isEveryNameValid) return
    runAction(["docker", "volume", "rm"].concat(names), "notice.volumesPruned", [])
  }

  function runAction(command, successKey, args) {
    if (actionProcess.running) return
    actionProcess.successKey = successKey
    actionProcess.successArgs = args
    actionProcess.command = command
    actionProcess.running = true
  }

  function openLogs(id) {
    if (!Model.isValidContainerId(id)) return
    Quickshell.execDetached(["omarchy-launch-floating-terminal-with-presentation", "docker logs --follow --tail 200 " + id])
  }

  function copyText(text) {
    Quickshell.execDetached(["wl-copy", "--", String(text)])
  }

  function setNotice(tone, key, args) {
    notice = { tone: tone, key: key, args: args || [] }
    if (tone === "success" || tone === "done") noticeTimer.restart()
    else noticeTimer.stop()
  }

  function clearNotice() {
    notice = null
  }

  // Timers ----------------------------------------------------------------------

  Timer {
    interval: root.refreshIntervalSec * 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  Timer {
    interval: root.statsIntervalSec * 1000
    running: root.isWatchingUsage && root.daemonState === "ok"
    repeat: true
    triggeredOnStart: true
    onTriggered: root.sampleStats()
  }

  Timer {
    id: noticeTimer
    interval: 6000
    onTriggered: root.clearNotice()
  }

  // Processes -------------------------------------------------------------------

  Process {
    id: containersProcess
    // Only docker's own hex ids reach the second command.
    command: ["bash", "-c", "ids=$(docker ps --quiet --no-trunc) || exit $?; if [ -z \"$ids\" ]; then echo '[]'; else docker inspect $ids; fi"]
    stdout: StdioCollector { id: containersOut; waitForEnd: true }
    stderr: StdioCollector { id: containersErr; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode === 0) root.applyContainers(containersOut.text)
      else if (!root.applyFailure(exitCode, containersErr.text)) root.setNotice("error", "notice.raw", [Model.errorLine(containersErr.text)])
    }
  }

  Process {
    id: statsProcess
    command: ["docker", "stats", "--no-stream", "--no-trunc", "--format", "{{json .}}"]
    stdout: StdioCollector { id: statsOut; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0) return
      var sample = Model.parseStats(statsOut.text)
      root.stats = sample
      root.history = Model.appendHistory(root.history, sample)
    }
  }

  Process {
    id: imagesProcess
    command: ["docker", "images", "--format", "{{json .}}"]
    stdout: StdioCollector { id: imagesOut; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode === 0) root.images = Model.parseImages(imagesOut.text)
    }
  }

  Process {
    id: volumesProcess
    command: ["docker", "system", "df", "--verbose", "--format", "{{json .}}"]
    stdout: StdioCollector { id: volumesOut; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0) return
      root.volumes = Model.parseVolumes(volumesOut.text)
      root.hasVolumes = true
    }
  }

  Process {
    id: stopProcess
    property var targets: []
    stderr: StdioCollector { id: stopErr; waitForEnd: true }
    onExited: function(exitCode) {
      var count = targets.length
      var first = root.containerById(targets[0])
      root.stoppingIds = ({})
      if (exitCode !== 0) root.setNotice("error", "notice.raw", [Model.errorLine(stopErr.text)])
      else if (count === 1) root.setNotice("done", "notice.stopped", [first ? first.name : Model.shortId(targets[0])])
      else root.setNotice("done", "notice.stoppedMany", [count])
      root.refresh()
    }
  }

  Process {
    id: pullProcess
    stdout: SplitParser {
      onRead: function(line) { root.pullProgress = Model.foldPullLine(root.pullProgress, line) }
    }
    stderr: StdioCollector { id: pullErr; waitForEnd: true }
    onExited: function(exitCode) {
      var isDownloaded = exitCode === 0 && root.isDownloadOnly
      if (exitCode === 0 && !root.isDownloadOnly) {
        root.startContainer()
        return
      }
      // Set the error before leaving "pulling": the field keeps its text on failure.
      if (!isDownloaded) root.runError = Model.errorLine(pullErr.text)
      root.runState = "idle"
      if (isDownloaded) {
        root.setNotice("success", "notice.downloaded", [root.runImage])
        root.refresh()
      }
    }
  }

  Process {
    id: searchProcess
    property string term: ""
    // Set when listing tags; empty for a name search.
    property string repository: ""
    stdout: StdioCollector { id: searchOut; waitForEnd: true }
    onExited: function(exitCode) {
      // curl exits 22 on an HTTP error: a repository Docker Hub doesn't have has no tags.
      var isMissingRepository = repository !== "" && exitCode === 22
      root.searchedTerm = term
      root.isSearchFailed = exitCode !== 0 && !isMissingRepository
      if (exitCode !== 0) root.searchResults = []
      else if (repository !== "") root.searchResults = Model.parseHubTags(searchOut.text, repository)
      else root.searchResults = Model.parseSearchResults(searchOut.text)
      if (root._pendingSearchTerm !== "") root.searchHub(root._pendingSearchTerm)
    }
  }

  Process {
    id: runProcess
    stdout: StdioCollector { id: runOut; waitForEnd: true }
    stderr: StdioCollector { id: runErr; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.runError = Model.errorLine(runErr.text)
        root.runState = "idle"
        return
      }
      root.runState = "idle"
      var id = String(runOut.text || "").trim()
      root._pendingStartId = Model.isValidContainerId(id) ? id : ""
      root.refresh()
    }
  }

  Process {
    id: actionProcess
    property string successKey: ""
    property var successArgs: []
    stderr: StdioCollector { id: actionErr; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode === 0) root.setNotice("done", successKey, successArgs)
      else root.setNotice("error", "notice.raw", [Model.errorLine(actionErr.text)])
      root.refresh()
      root.refreshVolumes()
    }
  }
}
