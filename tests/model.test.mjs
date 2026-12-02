// Run: node --test tests/
import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import vm from "node:vm"

// Model.js is a QML JavaScript library: drop its pragma and load it into a context.
const source = readFileSync(new URL("../docker/Model.js", import.meta.url), "utf8").replace(".pragma library", "")
const Model = vm.createContext({})
vm.runInContext(source, Model)

// Values built inside the vm context belong to another realm; copy them out to compare.
const plain = (value) => JSON.parse(JSON.stringify(value))

const FULL_ID = "c5a0088b24c84d606d54bdf3ccbb3f934083b66edec64cc6a20f1baa063e338d"

test("isValidImage accepts real references", () => {
  for (const ref of ["ubuntu", "ubuntu:24.04", "redis:7-alpine", "axllent/mailpit:latest", "ghcr.io/acme/reporter:dev", "localhost:5000/team/app:1.2", `alpine@sha256:${"a".repeat(64)}`]) {
    assert.equal(Model.isValidImage(ref), true, ref)
  }
})

test("isValidImage rejects anything that could act as an option or carry shell text", () => {
  for (const ref of ["", "-v", "--privileged", "Ubuntu 24", "ubuntu;rm -rf /", "ubuntu$(id)", "a".repeat(256), "UPPER"]) {
    assert.equal(Model.isValidImage(ref), false, ref)
  }
})

test("ids and volume names are validated before reaching argv", () => {
  assert.equal(Model.isValidContainerId(FULL_ID), true)
  assert.equal(Model.isValidContainerId("--force"), false)
  assert.equal(Model.isValidImageId("sha256:" + "b".repeat(64)), true)
  assert.equal(Model.isValidVolumeName("pgdata"), true)
  assert.equal(Model.isValidVolumeName("-f"), false)
})

test("cleanText strips control characters and bounds length", () => {
  assert.equal(Model.cleanText("a\u0000b\nc"), "a b c")
  assert.equal(Model.cleanText("x".repeat(300)).length, 256)
})

test("markup-shaped names pass through as plain text, untouched", () => {
  const html = '<img src="https://example.invalid/tracker">'
  const rows = Model.parseContainers(JSON.stringify([{ Id: FULL_ID, Name: "/" + html, Config: { Image: html } }]))
  assert.equal(rows[0].name, html)
  assert.equal(rows[0].image, html)
})

test("parseContainers reads inspect output", () => {
  const inspect = [{
    Id: FULL_ID,
    Name: "/postgres",
    Image: "sha256:" + "d".repeat(64),
    Path: "docker-entrypoint.sh",
    Args: ["postgres"],
    RestartCount: 2,
    Config: { Image: "postgres:16-alpine", Labels: { "com.docker.compose.project": "billing", "com.docker.compose.service": "db" } },
    State: { StartedAt: "2026-12-02T10:31:00Z", Health: { Status: "healthy" } },
    HostConfig: { RestartPolicy: { Name: "unless-stopped" }, AutoRemove: false, Memory: 1073741824 },
    NetworkSettings: {
      Networks: { billing_default: { IPAddress: "172.18.0.3" } },
      Ports: { "5432/tcp": [{ HostIp: "0.0.0.0", HostPort: "5432" }, { HostIp: "::", HostPort: "5432" }], "9000/tcp": null }
    },
    Mounts: [{ Type: "volume", Name: "pgdata", Destination: "/var/lib/postgresql/data", RW: true }, { Type: "bind", Source: "/home/u/init.sql", Destination: "/docker-entrypoint-initdb.d", RW: false }]
  }, { Id: "not-an-id" }]
  const [row, ...rest] = Model.parseContainers(JSON.stringify(inspect))
  assert.equal(rest.length, 0)
  assert.equal(row.name, "postgres")
  assert.equal(row.health, "healthy")
  assert.equal(row.command, "docker-entrypoint.sh postgres")
  assert.equal(row.composeProject, "billing")
  assert.deepEqual(plain(row.ports), [{ host: "localhost", hostPort: "5432", containerPort: "5432/tcp" }])
  assert.equal(row.mounts[0].type, "volume")
  assert.equal(row.mounts[1].readOnly, true)
  assert.equal(Model.parseContainers("not json").length, 0)
})

test("parseStats reads docker stats lines", () => {
  const line = JSON.stringify({ ID: FULL_ID, CPUPerc: "1.80%", MemUsage: "214MiB / 1GiB", MemPerc: "20.9%", NetIO: "52kB / 126B", BlockIO: "52MB / 3MB", PIDs: "7" })
  const stats = Model.parseStats(line + "\n{partial")
  assert.equal(stats[FULL_ID].cpu, 1.8)
  assert.equal(stats[FULL_ID].memBytes, 214 * 1048576)
  assert.equal(stats[FULL_ID].memLimitBytes, 1073741824)
  assert.equal(stats[FULL_ID].netIn, 52000)
  assert.equal(stats[FULL_ID].pids, 7)
})

test("appendHistory keeps a bounded window per container", () => {
  let history = {}
  for (let i = 0; i < 50; i++) history = Model.appendHistory(history, { [FULL_ID]: { cpu: i } })
  assert.equal(history[FULL_ID].length, 40)
  assert.equal(history[FULL_ID][39], 49)
})

test("parseImages builds references and flags dangling images", () => {
  const lines = [
    { ID: "6ba19c50b567", Repository: "redis", Tag: "7-alpine", Size: "58.9MB", CreatedSince: "5 weeks ago", CreatedAt: "2026-10-26", Containers: "1" },
    { ID: "aaaaaaaaaaaa", Repository: "<none>", Tag: "<none>", Size: "190MB", CreatedSince: "3 months ago", CreatedAt: "2026-09-01", Containers: "N/A" }
  ].map((item) => JSON.stringify(item)).join("\n")
  const images = Model.parseImages(lines)
  assert.equal(images[0].ref, "redis:7-alpine")
  assert.equal(images[0].containerCount, 1)
  assert.equal(images[1].isDangling, true)
  assert.equal(images[1].containerCount, 0)
})

test("parseVolumes sorts by size and shortens anonymous names", () => {
  const report = { Volumes: [
    { Name: "small", Size: "1MB", Links: "0", Labels: "" },
    { Name: "e".repeat(64), Size: "60MB", Links: "1", Labels: "com.docker.volume.anonymous=" }
  ] }
  const volumes = Model.parseVolumes(JSON.stringify(report))
  assert.equal(volumes[0].label, "e".repeat(12))
  assert.equal(volumes[0].isAnonymous, true)
  assert.equal(volumes[1].name, "small")
})

test("matchLocalImages puts prefix matches first", () => {
  const images = [{ ref: "ghcr.io/acme/reporter:dev" }, { ref: "redis:7" }, { ref: "" }]
  assert.deepEqual(plain(Model.matchLocalImages("re", images).map((i) => i.ref)), ["redis:7", "ghcr.io/acme/reporter:dev"])
  assert.equal(Model.matchLocalImages("", images).length, 0)
})

test("isValidSearchTerm refuses options and shell text", () => {
  for (const term of ["redis", "bitnami/redis", "my-app.v2"]) assert.equal(Model.isValidSearchTerm(term), true, term)
  for (const term of ["", "r", "-h", "--limit", "redis db", "redis;id", "Redis"]) assert.equal(Model.isValidSearchTerm(term), false, term)
})

test("parseSearchResults keeps valid names, most stars first", () => {
  const text = [
    '{"Name":"redislabs/redis","StarCount":"47","IsOfficial":"false"}',
    '{"Name":"redis","StarCount":"13637","IsOfficial":"true"}',
    '{"Name":"--privileged","StarCount":"9","IsOfficial":"false"}',
  ].join("\n")
  assert.deepEqual(plain(Model.parseSearchResults(text)), [
    { ref: "redis", stars: 13637, isOfficial: true, isRemote: true },
    { ref: "redislabs/redis", stars: 47, isOfficial: false, isRemote: true },
  ])
})

test("withoutLocal drops Docker Hub rows already on this machine", () => {
  const images = [{ ref: "redis:latest" }, { ref: "redis:7-alpine" }]
  const remote = [{ ref: "redis" }, { ref: "redis:7-alpine" }, { ref: "redis/redis-stack" }]
  assert.deepEqual(plain(Model.withoutLocal(remote, images)).map((row) => row.ref), ["redis/redis-stack"])
})

test("mergeSuggestions lists local images first, up to the limit", () => {
  const local = [{ ref: "redis:latest" }, { ref: "redis:7-alpine" }]
  const remote = [{ ref: "redis/redis-stack" }, { ref: "bitnami/redis" }]
  assert.deepEqual(plain(Model.mergeSuggestions(local, remote, 3)).map((row) => row.ref), ["redis:latest", "redis:7-alpine", "redis/redis-stack"])
})

test("formatCount shortens thousands", () => {
  assert.equal(Model.formatCount(47), "47")
  assert.equal(Model.formatCount(1640), "1.6k")
  assert.equal(Model.formatCount(13637), "14k")
})

test("splitTagQuery only accepts a Docker Hub repository and a tag prefix", () => {
  assert.deepEqual(plain(Model.splitTagQuery("redis:7")), { repository: "redis", tagPrefix: "7" })
  assert.deepEqual(plain(Model.splitTagQuery("bitnami/redis:")), { repository: "bitnami/redis", tagPrefix: "" })
  for (const query of ["redis", "ghcr.io/acme/app:1", "localhost:5000/app", "redis:7:1", "-x:1", "redis:7 alpine"]) {
    assert.equal(Model.splitTagQuery(query), null, query)
  }
  assert.equal(Model.isSearchableQuery("redis:7"), true)
  assert.equal(Model.isSearchableQuery("ghcr.io/acme/app:1"), false)
})

test("hubTagsUrl puts official images under library/ and encodes the prefix", () => {
  assert.equal(Model.hubTagsUrl("redis", "7", 8), "https://hub.docker.com/v2/repositories/library/redis/tags?page_size=8&ordering=last_updated&name=7")
  assert.equal(Model.hubTagsUrl("bitnami/redis", "", 8), "https://hub.docker.com/v2/repositories/bitnami/redis/tags?page_size=8&ordering=last_updated&name=")
})

test("parseHubTags builds references and drops invalid tags", () => {
  const text = JSON.stringify({ results: [{ name: "7.4", full_size: 43607457 }, { name: "-bad tag", full_size: 1 }] })
  assert.deepEqual(plain(Model.parseHubTags(text, "redis")), [{ ref: "redis:7.4", sizeBytes: 43607457, isRemote: true, isTag: true }])
  assert.deepEqual(plain(Model.parseHubTags("not json", "redis")), [])
})

test("isLocalImage applies the implicit latest tag", () => {
  const images = [{ ref: "ubuntu:latest" }, { ref: "redis:7" }]
  assert.equal(Model.isLocalImage("ubuntu", images), true)
  assert.equal(Model.isLocalImage("redis:7", images), true)
  assert.equal(Model.isLocalImage("redis:8", images), false)
})

test("foldPullLine counts layers", () => {
  let progress = { layers: {}, total: 0, done: 0 }
  for (const line of ["24.04: Pulling from library/ubuntu", "de44b265507a: Pulling fs layer", "aa11bb22cc33: Already exists", "de44b265507a: Pull complete", "Digest: sha256:x"]) {
    progress = Model.foldPullLine(progress, line)
  }
  assert.equal(progress.total, 2)
  assert.equal(progress.done, 2)
})

test("classifyError and errorLine explain docker failures", () => {
  assert.equal(Model.classifyError("Cannot connect to the Docker daemon at unix:///var/run/docker.sock. Is the docker daemon running?"), "down")
  assert.equal(Model.classifyError("permission denied while trying to connect to the Docker daemon socket at unix:///var/run/docker.sock"), "permission")
  assert.equal(Model.errorLine("Unable to find image\ndocker: Error response from daemon: pull access denied for ubunto"), "pull access denied for ubunto")
})

test("filters match name or image", () => {
  const rows = [{ name: "cache", image: "redis:7" }, { name: "db", image: "postgres:16" }]
  assert.deepEqual(plain(Model.filterContainers("redis", rows).map((r) => r.name)), ["cache"])
  assert.equal(Model.filterContainers("", rows).length, 2)
})

test("formatting helpers", () => {
  assert.equal(Model.formatBytes(214 * 1048576), "214 MiB")
  assert.equal(Model.formatBytes(512), "512 B")
  assert.equal(Model.formatPercent(1.84), "1.8%")
  assert.equal(Model.formatPercent(143.2), "143%")
  assert.deepEqual(plain(Model.uptimeParts(7300)), { unit: "hours", count: 2 })
})
