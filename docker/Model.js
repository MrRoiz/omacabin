.pragma library

// Pure helpers for OmaCabin: parse docker CLI JSON, validate what goes back into a
// docker command, and format values for display. No QML, no I/O, so every
// function here is covered by tests/model.test.mjs.

var MAX_ITEMS = 200
var MAX_TEXT = 256
var HISTORY_SAMPLES = 40

var IMAGE_REF = /^(?:[A-Za-z0-9.-]+(?::[0-9]{1,5})?\/)?[a-z0-9]+(?:(?:[._]|__|-+)[a-z0-9]+)*(?:\/[a-z0-9]+(?:(?:[._]|__|-+)[a-z0-9]+)*)*(?::[A-Za-z0-9_][A-Za-z0-9_.-]{0,127})?(?:@sha256:[a-f0-9]{64})?$/
var CONTAINER_ID = /^[a-f0-9]{12,64}$/
var IMAGE_ID = /^(?:sha256:)?[a-f0-9]{12,64}$/
var VOLUME_NAME = /^[A-Za-z0-9][A-Za-z0-9_.-]{0,254}$/
// A Docker Hub search term: never starts with "-", so it can't act as an option.
var SEARCH_TERM = /^[a-z0-9][a-z0-9._\/-]{1,99}$/
// The part typed after "repository:" when listing a Docker Hub repository's tags.
var TAG_PREFIX = /^[A-Za-z0-9_.-]{0,127}$/
var HUB_API = "https://hub.docker.com/v2/repositories/"

var SIZE_UNITS = {
  "B": 1,
  "kB": 1e3, "KB": 1e3, "MB": 1e6, "GB": 1e9, "TB": 1e12,
  "KiB": 1024, "MiB": 1048576, "GiB": 1073741824, "TiB": 1099511627776
}


// Validation ------------------------------------------------------------------

function isValidImage(ref) {
  var value = String(ref || "")
  return value.length > 0 && value.length <= 255 && IMAGE_REF.test(value)
}

function isValidContainerId(id) {
  return CONTAINER_ID.test(String(id || ""))
}

function isValidImageId(id) {
  return IMAGE_ID.test(String(id || ""))
}

function isValidVolumeName(name) {
  return VOLUME_NAME.test(String(name || ""))
}

function isValidSearchTerm(term) {
  return SEARCH_TERM.test(String(term || ""))
}

// "redis:7" -> { repository: "redis", tagPrefix: "7" } for a Docker Hub
// repository; null for anything else (no colon, a registry host, a digest).
function splitTagQuery(query) {
  var parts = String(query || "").split(":")
  if (parts.length !== 2) return null
  var repository = parts[0]
  var isHubRepository = isValidSearchTerm(repository) && repository.split("/").length <= 2 && repository.indexOf(".") === -1
  if (!isHubRepository || !TAG_PREFIX.test(parts[1])) return null
  return { repository: repository, tagPrefix: parts[1] }
}

// A query worth sending to Docker Hub: a name to search or "repository:" to list tags.
function isSearchableQuery(query) {
  return isValidSearchTerm(query) || splitTagQuery(query) !== null
}

// Docker Hub's tag list for a repository, newest first; official images live under library/.
function hubTagsUrl(repository, tagPrefix, limit) {
  var path = repository.indexOf("/") === -1 ? "library/" + repository : repository
  return HUB_API + path + "/tags?page_size=" + limit + "&ordering=last_updated&name=" + encodeURIComponent(tagPrefix)
}

function parseHubTags(text, repository) {
  var results = parseJson(text, {}).results
  var rows = []
  for (var i = 0; Array.isArray(results) && i < results.length && rows.length < MAX_ITEMS; i++) {
    var ref = repository + ":" + String(results[i].name || "")
    if (!isValidImage(ref)) continue
    rows.push({ ref: ref, sizeBytes: Number(results[i].full_size) || 0, isRemote: true, isTag: true })
  }
  return rows
}


// Text ------------------------------------------------------------------------

// Docker output is untrusted: drop control characters and bound the length
// before anything reaches the UI.
function cleanText(value, maxLength) {
  var limit = maxLength || MAX_TEXT
  var text = String(value === undefined || value === null ? "" : value)
  text = text.replace(/[\u0000-\u001f\u007f]+/g, " ").trim()
  if (text.length > limit) text = text.substring(0, limit - 1) + "…"
  return text
}

function shortId(id) {
  return String(id || "").replace(/^sha256:/, "").substring(0, 12)
}


// Sizes and numbers -----------------------------------------------------------

function parseSize(text) {
  var match = String(text || "").trim().match(/^([0-9.]+)\s*([A-Za-z]+)?$/)
  if (!match) return 0
  var unit = match[2] || "B"
  var factor = SIZE_UNITS[unit]
  if (factor === undefined) return 0
  return parseFloat(match[1]) * factor
}

function parsePercent(text) {
  var value = parseFloat(String(text || "").replace("%", ""))
  return isFinite(value) ? value : 0
}

function formatBytes(bytes) {
  var value = Number(bytes) || 0
  var units = ["B", "KiB", "MiB", "GiB", "TiB"]
  var index = 0
  while (value >= 1024 && index < units.length - 1) {
    value /= 1024
    index += 1
  }
  var decimals = value >= 100 || index === 0 ? 0 : 1
  return value.toFixed(decimals) + " " + units[index]
}

function formatPercent(value) {
  var number = Number(value) || 0
  return number.toFixed(number >= 100 ? 0 : 1) + "%"
}


// Time ------------------------------------------------------------------------

function uptimeSeconds(startedAt, nowMs) {
  var started = Date.parse(String(startedAt || ""))
  if (!isFinite(started)) return 0
  return Math.max(0, Math.floor((nowMs - started) / 1000))
}

// Returns { unit, count } so the view can pick a translated, pluralised string.
function uptimeParts(seconds) {
  if (seconds < 60) return { unit: "seconds", count: seconds }
  if (seconds < 3600) return { unit: "minutes", count: Math.floor(seconds / 60) }
  if (seconds < 86400) return { unit: "hours", count: Math.floor(seconds / 3600) }
  return { unit: "days", count: Math.floor(seconds / 86400) }
}


// Docker JSON -----------------------------------------------------------------

function parseJsonLines(text) {
  var items = []
  var lines = String(text || "").split("\n")
  for (var i = 0; i < lines.length && items.length < MAX_ITEMS; i++) {
    var line = lines[i].trim()
    if (line === "") continue
    try {
      items.push(JSON.parse(line))
    } catch (error) {
      // A partial line from an interrupted command; the next poll replaces it.
    }
  }
  return items
}

function parseJson(text, fallback) {
  try {
    return JSON.parse(String(text || ""))
  } catch (error) {
    return fallback
  }
}

// `docker inspect` of running containers -> rows sorted by name.
function parseContainers(text) {
  var raw = parseJson(text, [])
  if (!Array.isArray(raw)) return []
  var rows = []
  for (var i = 0; i < raw.length && rows.length < MAX_ITEMS; i++) {
    var row = containerFromInspect(raw[i])
    if (row) rows.push(row)
  }
  rows.sort(function(a, b) { return a.name.localeCompare(b.name) })
  return rows
}

function containerFromInspect(item) {
  if (!item || !isValidContainerId(item.Id)) return null
  var config = item.Config || {}
  var state = item.State || {}
  var host = item.HostConfig || {}
  var labels = config.Labels || {}
  var health = state.Health ? cleanText(state.Health.Status, 32) : ""

  return {
    id: item.Id,
    shortId: shortId(item.Id),
    name: cleanText(String(item.Name || "").replace(/^\//, ""), 128),
    image: cleanText(config.Image, 255),
    imageId: String(item.Image || ""),
    startedAt: String(state.StartedAt || ""),
    health: health,
    command: cleanText([item.Path].concat(item.Args || []).join(" ")),
    restartPolicy: cleanText((host.RestartPolicy || {}).Name || "no", 32),
    restartCount: Number(item.RestartCount) || 0,
    autoRemove: host.AutoRemove === true,
    memoryLimit: Number(host.Memory) || 0,
    composeProject: cleanText(labels["com.docker.compose.project"], 64),
    composeService: cleanText(labels["com.docker.compose.service"], 64),
    networks: parseNetworks(item.NetworkSettings),
    ports: parsePorts(item.NetworkSettings),
    mounts: parseMounts(item.Mounts)
  }
}

function parseNetworks(settings) {
  var networks = (settings && settings.Networks) || {}
  var rows = []
  for (var name in networks) {
    rows.push({ name: cleanText(name, 64), ip: cleanText(networks[name].IPAddress, 45) })
  }
  return rows.slice(0, 8)
}

function parsePorts(settings) {
  var ports = (settings && settings.Ports) || {}
  var rows = []
  for (var key in ports) {
    var bindings = ports[key]
    if (!bindings) continue
    for (var i = 0; i < bindings.length; i++) {
      var hostIp = String(bindings[i].HostIp || "")
      // Docker lists IPv4 and IPv6 bindings of one port twice; keep one.
      if (hostIp === "::") continue
      rows.push({
        host: hostIp === "" || hostIp === "0.0.0.0" ? "localhost" : cleanText(hostIp, 45),
        hostPort: cleanText(bindings[i].HostPort, 5),
        containerPort: cleanText(key, 16)
      })
    }
  }
  return rows.slice(0, 16)
}

function parseMounts(mounts) {
  var rows = []
  var list = Array.isArray(mounts) ? mounts : []
  for (var i = 0; i < list.length && rows.length < 16; i++) {
    var mount = list[i]
    var type = String(mount.Type || "")
    var source = type === "volume" ? mount.Name : mount.Source
    rows.push({
      type: type === "volume" || type === "bind" || type === "tmpfs" ? type : "other",
      source: cleanText(type === "tmpfs" ? "tmpfs" : source),
      destination: cleanText(mount.Destination),
      readOnly: mount.RW === false
    })
  }
  return rows
}

// `docker stats --no-stream --no-trunc --format '{{json .}}'` -> map by full id.
function parseStats(text) {
  var map = {}
  var items = parseJsonLines(text)
  for (var i = 0; i < items.length; i++) {
    var item = items[i]
    var id = String(item.ID || item.Container || "")
    if (!isValidContainerId(id)) continue
    var memParts = String(item.MemUsage || "").split("/")
    var netParts = String(item.NetIO || "").split("/")
    var blockParts = String(item.BlockIO || "").split("/")
    map[id] = {
      cpu: parsePercent(item.CPUPerc),
      memBytes: parseSize(memParts[0]),
      memLimitBytes: parseSize(memParts[1]),
      memPercent: parsePercent(item.MemPerc),
      netIn: parseSize(netParts[0]),
      netOut: parseSize(netParts[1]),
      blockRead: parseSize(blockParts[0]),
      blockWrite: parseSize(blockParts[1]),
      pids: parseInt(item.PIDs, 10) || 0
    }
  }
  return map
}

// Keep a bounded CPU history per running container.
function appendHistory(history, stats) {
  var next = {}
  for (var id in stats) {
    var samples = (history[id] || []).concat([stats[id].cpu])
    next[id] = samples.slice(-HISTORY_SAMPLES)
  }
  return next
}

// `docker images --format '{{json .}}'` -> newest first.
function parseImages(text) {
  var items = parseJsonLines(text)
  var rows = []
  for (var i = 0; i < items.length; i++) {
    var item = items[i]
    var id = String(item.ID || "")
    if (!isValidImageId(id)) continue
    var repository = cleanText(item.Repository, 200)
    var tag = cleanText(item.Tag, 128)
    var isDangling = repository === "<none>" || repository === ""
    rows.push({
      id: id,
      ref: isDangling ? "" : (tag && tag !== "<none>" ? repository + ":" + tag : repository),
      isDangling: isDangling,
      sizeBytes: parseSize(item.Size),
      created: cleanText(item.CreatedSince, 32),
      createdAt: String(item.CreatedAt || ""),
      containerCount: parseInt(item.Containers, 10) || 0
    })
  }
  rows.sort(function(a, b) { return String(b.createdAt).localeCompare(String(a.createdAt)) })
  return rows
}

// `docker system df -v --format '{{json .}}'` -> volumes, largest first.
function parseVolumes(text) {
  var report = parseJson(text, {})
  var list = Array.isArray(report.Volumes) ? report.Volumes : []
  var rows = []
  for (var i = 0; i < list.length && rows.length < MAX_ITEMS; i++) {
    var item = list[i]
    var name = String(item.Name || "")
    if (!isValidVolumeName(name)) continue
    var isAnonymous = String(item.Labels || "").indexOf("com.docker.volume.anonymous") !== -1
    rows.push({
      name: name,
      label: isAnonymous ? shortId(name) : cleanText(name, 128),
      isAnonymous: isAnonymous,
      sizeBytes: parseSize(item.Size),
      links: parseInt(item.Links, 10) || 0
    })
  }
  rows.sort(function(a, b) { return b.sizeBytes - a.sizeBytes })
  return rows
}


// Joins -----------------------------------------------------------------------

function containerNamesByImage(containers) {
  var map = {}
  for (var i = 0; i < containers.length; i++) {
    var key = shortId(containers[i].imageId)
    map[key] = (map[key] || []).concat([containers[i].name])
  }
  return map
}

function containerNamesByVolume(containers) {
  var map = {}
  for (var i = 0; i < containers.length; i++) {
    var mounts = containers[i].mounts
    for (var j = 0; j < mounts.length; j++) {
      if (mounts[j].type !== "volume") continue
      map[mounts[j].source] = (map[mounts[j].source] || []).concat([containers[i].name])
    }
  }
  return map
}

function totals(containers, stats) {
  var cpu = 0
  var memBytes = 0
  for (var i = 0; i < containers.length; i++) {
    var sample = stats[containers[i].id]
    if (!sample) continue
    cpu += sample.cpu
    memBytes += sample.memBytes
  }
  return { count: containers.length, cpu: cpu, memBytes: memBytes }
}


// Search ----------------------------------------------------------------------

function matchesQuery(query, values) {
  var needle = String(query || "").trim().toLowerCase()
  if (needle === "") return true
  for (var i = 0; i < values.length; i++) {
    if (String(values[i] || "").toLowerCase().indexOf(needle) !== -1) return true
  }
  return false
}

function filterContainers(query, containers) {
  return containers.filter(function(row) { return matchesQuery(query, [row.name, row.image]) })
}

function filterImages(query, images) {
  return images.filter(function(row) { return matchesQuery(query, [row.ref, row.id]) })
}

function filterVolumes(query, volumes) {
  return volumes.filter(function(row) { return matchesQuery(query, [row.name]) })
}

// Local images whose reference contains the query, prefix matches first.
function matchLocalImages(query, images, limit) {
  var needle = String(query || "").trim().toLowerCase()
  if (needle === "") return []
  var prefix = []
  var inside = []
  for (var i = 0; i < images.length; i++) {
    var ref = images[i].ref
    if (!ref) continue
    var position = ref.toLowerCase().indexOf(needle)
    if (position === 0) prefix.push(images[i])
    else if (position > 0) inside.push(images[i])
  }
  return prefix.concat(inside).slice(0, limit || 6)
}

// Docker Hub results from `docker search --format '{{json .}}'`, most stars first.
function parseSearchResults(text) {
  var items = parseJsonLines(text)
  var rows = []
  for (var i = 0; i < items.length; i++) {
    var name = String(items[i].Name || "")
    if (!isValidImage(name)) continue
    rows.push({
      ref: name,
      stars: parseInt(items[i].StarCount, 10) || 0,
      isOfficial: String(items[i].IsOfficial) === "true" || String(items[i].IsOfficial) === "[OK]",
      isRemote: true
    })
  }
  rows.sort(function(a, b) { return b.stars - a.stars })
  return rows
}

// Docker Hub rows for images that aren't already on this machine.
function withoutLocal(remote, images) {
  return remote.filter(function(row) { return !isLocalImage(row.ref, images) })
}

// Local matches first, then Docker Hub results, up to limit rows.
function mergeSuggestions(local, remote, limit) {
  return local.concat(remote).slice(0, limit)
}

// 13637 -> "13.6k", for star counts.
function formatCount(count) {
  if (count < 1000) return String(count)
  var thousands = count / 1000
  return (thousands < 10 ? thousands.toFixed(1) : String(Math.round(thousands))) + "k"
}

// True when the reference (with Docker's implicit :latest) is already local.
function isLocalImage(ref, images) {
  var wanted = String(ref || "")
  if (wanted.indexOf(":") === -1 && wanted.indexOf("@") === -1) wanted += ":latest"
  for (var i = 0; i < images.length; i++) {
    if (images[i].ref === wanted || images[i].ref === ref) return true
  }
  return false
}


// Pull progress and errors ----------------------------------------------------

// Folds one line of `docker pull` output into { layers: {id: done}, total, done }.
function foldPullLine(progress, line) {
  var match = String(line || "").match(/^([a-f0-9]{12}): (.+)$/)
  if (!match) return progress
  var layers = Object.assign({}, progress.layers)
  var status = match[2]
  var isDone = status === "Pull complete" || status === "Already exists"
  layers[match[1]] = layers[match[1]] === true || isDone
  var total = 0
  var done = 0
  for (var id in layers) {
    total += 1
    if (layers[id]) done += 1
  }
  return { layers: layers, total: total, done: done }
}

// Maps docker CLI stderr to a state the view can explain.
function classifyError(stderr) {
  var text = String(stderr || "").toLowerCase()
  if (text.indexOf("permission denied") !== -1 && text.indexOf("docker") !== -1 && text.indexOf("sock") !== -1) return "permission"
  if (text.indexOf("cannot connect to the docker daemon") !== -1 || text.indexOf("is the docker daemon running") !== -1) return "down"
  return "other"
}

// One readable line from a docker error, without its "Error response from daemon:" prefix.
function errorLine(stderr) {
  var lines = String(stderr || "").split("\n").filter(function(line) { return line.trim() !== "" })
  var last = lines.length > 0 ? lines[lines.length - 1] : ""
  return cleanText(last.replace(/^(docker: )?Error response from daemon: /i, ""), 160)
}
