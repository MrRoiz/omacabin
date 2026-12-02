"""Build every board of the Docker design canvas from design_parts, with no runtime imports.

Usage: python3 build_design.py <board-name>...   (no names: build all)
"""
import itertools
import sys
from html import escape
from pathlib import Path

from design_chrome import (
    PANEL_STYLE, SCREEN_STYLE, arrow, bar_strip, board_close, board_open, eyebrow, feature,
    frame, head, headline, key_hints, lane, lede, marketing_open, panel_board_open,
    screen_bar, tail,
)
from design_parts import (
    ACCENT, BODY, DANGER, DANGER_BORDER, DANGER_SOFT, DIM, FIELD, LABEL, LINE, MEM, ROW,
    ROW_CURSOR, SEPARATOR, SUCCESS, TEXT, action_button, container_row, empty_list, glyph,
    icon_button, list_header, meter, panel_header, quick_run, stack, status_line, tab_bar,
)

OUT = Path(__file__).parent / "canvas"

CONTAINERS = {
    "postgres": dict(image="postgres:16-alpine", uptime="Up 2 h", cpu="1.8%", cpu_width="18%", mem="214 MiB", mem_width="22%"),
    "redis": dict(image="redis:7-alpine", uptime="Up 2 h", cpu="0.4%", cpu_width="6%", mem="12 MiB", mem_width="4%"),
    "mailpit": dict(image="axllent/mailpit:latest", uptime="Up 47 min", cpu="0.1%", cpu_width="3%", mem="31 MiB", mem_width="7%"),
    "eager_turing": dict(image="ubuntu:24.04", uptime="Up 3 min", cpu="0.3%", cpu_width="5%", mem="402 MiB", mem_width="38%", ephemeral=True),
    "quirky_hopper": dict(image="redis:7", uptime="Up 1 min", cpu="0.3%", cpu_width="5%", mem="9 MiB", mem_width="3%", ephemeral=True),
    "billing-api": dict(image="ghcr.io/acme/billing:dev", uptime="Up 5 h", cpu="3.2%", cpu_width="32%", mem="188 MiB", mem_width="18%"),
}
LOCAL_SUGGESTIONS = [("redis:7", "117 MB"), ("redis:7-alpine", "41 MB"), ("ghcr.io/acme/reporter:dev", "212 MB")]
EMPTY_SCRIPT = "    return {};"


def row(name, state="default", **overrides):
    spec = dict(CONTAINERS[name], **overrides)
    return container_row(name, state=state, **spec)


def rows(names, states=None):
    states = states or {}
    return stack(*(row(name, states.get(name, "default")) for name in names))


def panel(*parts, extra=""):
    return f'<div style="{PANEL_STYLE}{extra}">\n' + "\n".join(parts) + "\n</div>"


def board(title, width, height, body):
    return head(title) + body + tail(EMPTY_SCRIPT, width, height)


def panel_board(title, width, height, panel_html, badge="4"):
    body = panel_board_open(width, height) + bar_strip(badge) + f'  <div style="margin: 10px 16px 0 auto">\n{panel_html}\n  </div>\n</div>\n'
    return board(title, width, height, body)


# Panels -----------------------------------------------------------------------

def containers_panel(field_id):
    return panel(
        panel_header("4 running · 2.6% CPU · 659 MiB"),
        tab_bar("containers"),
        quick_run("empty", field_id),
        SEPARATOR,
        list_header(),
        rows(["postgres", "redis", "mailpit", "eager_turing"], {"postgres": "cursor"}),
        key_hints([("↑↓", "select"), ("Enter", "details"), ("s", "stop"), ("S", "stop all"), ("/", "quick run"), ("f", "filter"), ("1 2 3", "tabs"), ("r", "refresh"), ("Esc", "close")]),
    )


def detail_panel(extra=""):
    tile = f"box-sizing: border-box; padding: 12px 14px; border-radius: 11px; background: {ROW}; border: 1px solid {LINE}; display: flex; flex-direction: column; gap: 6px; min-width: 0"
    line = f"box-sizing: border-box; padding: 9px 12px; border-radius: 9px; background: {FIELD}; border: 1px solid {LINE}; display: flex; align-items: center; gap: 8px; font-size: 12px; color: {TEXT}; min-width: 0"
    tag = f"flex: none; margin-left: auto; height: 18px; padding: 0 6px; border-radius: 5px; background: {LINE}; color: {DIM}; font-size: 10px; font-weight: 700; display: flex; align-items: center"

    def kv(key, value):
        return f'<dt style="color: {DIM}">{key}</dt><dd style="margin: 0; color: {TEXT}; overflow: hidden; text-overflow: ellipsis; white-space: nowrap">{value}</dd>'

    def small_tile(key, first, second):
        return f'<div style="{tile}"><span style="font-size: 11px; color: {DIM}">{key}</span><span style="font-size: 12px; font-weight: 700; color: {TEXT}">{first}</span><span style="font-size: 12px; font-weight: 700; color: {TEXT}">{second}</span></div>'

    back = f'<button type="button" style="align-self: flex-start; height: 28px; padding: 0 10px 0 8px; border-radius: 8px; border: 1px solid #252b36; background: {FIELD}; color: {BODY}; font-family: inherit; font-size: 12px; display: flex; align-items: center; gap: 6px; cursor: pointer"><span style="font-size: 14px">‹</span>Containers</button>'
    header = f"""<div style="display: flex; align-items: center; gap: 14px">
  <span style="flex: none; width: 46px; height: 46px; border-radius: 12px; background: {ROW}; border: 1px solid #252b36; display: flex; align-items: center; justify-content: center">{glyph("f308", 26, ACCENT)}</span>
  <div style="flex: 1 1 auto; min-width: 0; display: flex; flex-direction: column; gap: 3px">
    <span style="font-size: 19px; font-weight: 700; color: {TEXT}">postgres</span>
    <span style="display: flex; align-items: center; gap: 6px; font-size: 12px; color: {DIM}">{glyph("f1b2", 11)}postgres:16-alpine</span>
  </div>
  <span style="flex: none; height: 24px; padding: 0 9px; border-radius: 12px; background: #1d2614; color: {SUCCESS}; font-size: 11px; font-weight: 700; display: flex; align-items: center; gap: 6px"><span style="width: 8px; height: 8px; border-radius: 4px; background: {SUCCESS}"></span>healthy</span>
</div>"""
    usage = f"""<div style="display: flex; flex-direction: column; gap: 10px">
  <div style="display: flex; align-items: baseline; justify-content: space-between"><span style="{LABEL}">Usage</span><span style="font-size: 11px; color: {DIM}">live · every 2 s</span></div>
  <div style="{tile}">
    <div style="display: flex; align-items: baseline; justify-content: space-between"><span style="font-size: 11px; color: {DIM}">CPU</span><span style="font-size: 14px; font-weight: 700; color: {TEXT}">1.8%</span></div>
    <svg role="img" aria-label="CPU over the last 2 minutes, between 0.4 and 6.1 percent" viewBox="0 0 400 48" preserveAspectRatio="none" style="width: 100%; height: 48px; display: block"><polyline fill="none" stroke="{ACCENT}" stroke-width="1.6" stroke-linejoin="round" points="0,40 20,38 40,41 60,36 80,39 100,30 120,34 140,22 160,12 180,26 200,35 220,38 240,33 260,37 280,40 300,31 320,36 340,39 360,34 380,37 400,38"></polyline><line x1="0" y1="47.5" x2="400" y2="47.5" stroke="{LINE}"></line></svg>
    <div style="display: flex; justify-content: space-between; font-size: 11px; color: {DIM}"><span>2 min ago</span><span>peak 6.1%</span><span>now</span></div>
  </div>
  <div style="{tile}">
    <div style="display: flex; align-items: baseline; justify-content: space-between"><span style="font-size: 11px; color: {DIM}">Memory</span><span style="font-size: 14px; font-weight: 700; color: {TEXT}">214 MiB <span style="font-weight: 400; color: {DIM}">/ 1 GiB limit</span></span></div>
    <div style="height: 4px; border-radius: 2px; background: {LINE}"><div style="width: 21%; height: 4px; border-radius: 2px; background: {MEM}"></div></div>
    <span style="font-size: 11px; color: {DIM}">21% of its limit · 0.9% of the machine’s 23 GiB</span>
  </div>
  <div style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 8px">{small_tile("Network", "↓ 52 kB", "↑ 126 B")}{small_tile("Disk I/O", "read 52 MB", "write 3 MB")}{small_tile("Processes", "7", "PIDs")}</div>
</div>"""
    details = f"""<div style="display: flex; flex-direction: column; gap: 10px">
  <span style="{LABEL}">Details</span>
  <dl style="margin: 0; display: grid; grid-template-columns: 110px minmax(0, 1fr); gap: 8px 12px; align-items: center; font-size: 12px">
    {kv("Status", "Up 2 h · started 10:31")}
    <dt style="color: {DIM}">Container ID</dt><dd style="margin: 0; display: flex; align-items: center; gap: 8px; color: {TEXT}">3f2a9c1b07e4 {icon_button("f0c5", "Copy container ID")}</dd>
    {kv("Command", "docker-entrypoint.sh postgres")}
    {kv("Restart", "unless-stopped · 0 restarts")}
    {kv("Compose", "billing-service / db")}
    {kv("Network", "billing_default · 172.18.0.3")}
  </dl>
</div>"""
    ports = f'<div style="display: flex; flex-direction: column; gap: 8px"><span style="{LABEL}">Ports</span><div style="{line}">{glyph("f1e6", 11, DIM)}<span>localhost:5432 → 5432/tcp</span></div></div>'
    mounts = f"""<div style="display: flex; flex-direction: column; gap: 8px">
  <span style="{LABEL}">Mounts</span>
  <div style="{line}">{glyph("f1c0", 11, DIM)}<span style="overflow: hidden; text-overflow: ellipsis; white-space: nowrap">pgdata → /var/lib/postgresql/data</span><span style="{tag}">rw</span></div>
  <div style="{line}">{glyph("f07b", 11, DIM)}<span style="overflow: hidden; text-overflow: ellipsis; white-space: nowrap">~/code/billing/init.sql → /docker-entrypoint-initdb.d</span><span style="{tag}">ro</span></div>
</div>"""
    actions = f"""<div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 8px">
  {action_button("Logs", "f489", full_width=True)}
  {action_button("Stop", "f04d", border=DANGER_BORDER, background=DANGER_SOFT, color=DANGER, full_width=True)}
</div>
<span style="font-size: 11px; line-height: 1.5; color: {DIM}">Logs opens a floating terminal on docker logs -f for this container.</span>"""
    return panel(back, header, usage, SEPARATOR, details, ports, mounts, SEPARATOR, actions,
                 key_hints([("Esc", "back"), ("l", "logs"), ("s", "stop"), ("c", "copy ID")]), extra=extra)


IMAGES = [
    ("ubuntu:24.04", "78 MB", "2 weeks ago", ["eager_turing"]),
    ("postgres:16-alpine", "276 MB", "3 weeks ago", ["postgres"]),
    ("redis:7-alpine", "41 MB", "1 month ago", ["redis"]),
    ("axllent/mailpit:latest", "33 MB", "1 month ago", ["mailpit"]),
    ("ghcr.io/acme/reporter:dev", "212 MB", "2 months ago", []),
    ("node:22-bookworm", "1.1 GB", "3 months ago", []),
    ("<none>", "190 MB", "3 months ago", []),
]

VOLUMES = [
    ("pgdata", "812 MB", "postgres", False),
    ("node_modules_cache", "388 MB", "", False),
    ("redis-data", "96 MB", "redis", False),
    ("a158bbddd4a1", "64 MB", "", True),
    ("grafana-storage", "41 MB", "", False),
    ("mailpit-data", "12 MB", "mailpit", False),
    ("7f3e09c21b8d", "0 B", "eager_turing", True),
]


def storage_row(code, title, title_color, subtitle_html, buttons, has_cursor, tag=""):
    background = ROW_CURSOR if has_cursor else ROW
    border = ACCENT if has_cursor else LINE
    return f"""<div style="box-sizing: border-box; width: 100%; padding: 12px 12px 12px 14px; border-radius: 11px; background: {background}; border: 1px solid {border}; display: flex; align-items: center; gap: 10px">
  {glyph(code, 13, DIM, "; flex: none")}
  <div style="flex: 1 1 auto; min-width: 0; display: flex; flex-direction: column; gap: 3px">
    <div style="display: flex; align-items: center; gap: 8px; min-width: 0"><span style="font-size: 14px; font-weight: 700; color: {title_color}; overflow: hidden; text-overflow: ellipsis; white-space: nowrap">{escape(title)}</span>{tag}</div>
    <span style="font-size: 12px; color: {DIM}; overflow: hidden; text-overflow: ellipsis; white-space: nowrap">{subtitle_html}</span>
  </div>
  {buttons}
</div>"""


def cleanup_footer(title, note, button_text):
    return f"""<div style="display: flex; align-items: center; gap: 12px">
  <div style="flex: 1 1 auto; display: flex; flex-direction: column; gap: 3px"><span style="font-size: 12px; color: {TEXT}">{title}</span><span style="font-size: 11px; color: {DIM}">{note}</span></div>
  {action_button(button_text, "f1f8", height=32, border=DANGER_BORDER, background=DANGER_SOFT, color=DANGER, font_size=12)}
</div>"""


def images_panel(extra=""):
    items = []
    for index, (ref, size, created, used_by) in enumerate(IMAGES):
        in_use = bool(used_by)
        is_dangling = ref == "<none>"
        usage = "used by " + ", ".join(used_by) if in_use else ("dangling" if is_dangling else "unused")
        usage_color = SUCCESS if in_use else DIM
        remove_label = f"Used by {', '.join(used_by)} — stop it to remove" if in_use else f"Remove {ref}"
        buttons = (icon_button("f04b", f"Run {ref} in background", color=ACCENT)
                   + icon_button("f1f8", remove_label, color=DANGER, opacity="0.35" if in_use else "1", disabled=in_use))
        subtitle = f'{size} · {created} · <span style="color: {usage_color}">{usage}</span>'
        items.append(storage_row("f1b2", ref, DIM if is_dangling else TEXT, subtitle, buttons, index == 0))
    return panel(
        panel_header("12 images · 3.1 GB on disk", show_stop_all=False),
        tab_bar("images"),
        list_header("Local images", "newest first", subject="images"),
        stack(*items),
        SEPARATOR,
        cleanup_footer("2 dangling images · 340 MB", "Untagged layers left by rebuilds.", "Clean up"),
        key_hints([("Enter", "run in background"), ("d", "remove"), ("f", "filter"), ("1 2 3", "tabs"), ("Esc", "close")]),
        extra=extra,
    )


def volumes_panel(extra=""):
    items = []
    for index, (name, size, used_by, anonymous) in enumerate(VOLUMES):
        in_use = bool(used_by)
        usage = f"used by {used_by}" if in_use else "unused"
        usage_color = SUCCESS if in_use else DIM
        remove_label = f"Used by {used_by} — stop it to remove" if in_use else f"Remove {name}"
        buttons = icon_button("f1f8", remove_label, color=DANGER, opacity="0.35" if in_use else "1", disabled=in_use)
        tag = ""
        if anonymous:
            tag = f'<span style="flex: none; height: 18px; padding: 0 6px; border-radius: 5px; background: {LINE}; color: {DIM}; font-size: 10px; font-weight: 700; display: flex; align-items: center">anonymous</span>'
        subtitle = f'{size} · <span style="color: {usage_color}">{usage}</span>'
        items.append(storage_row("f1c0", name, TEXT, subtitle, buttons, index == 0, tag))
    return panel(
        panel_header("7 volumes · 1.8 GB on disk", show_stop_all=False),
        tab_bar("volumes"),
        list_header("Volumes", "largest first", subject="volumes"),
        stack(*items),
        SEPARATOR,
        cleanup_footer("3 unused volumes · 420 MB", "Not attached to any container. Removing deletes their data.", "Remove unused"),
        key_hints([("d", "remove"), ("f", "filter"), ("1 2 3", "tabs"), ("Esc", "close")]),
        extra=extra,
    )


# Boards -----------------------------------------------------------------------

def build_panel():
    return panel_board("Docker panel — containers tab", 520, 1080, containers_panel("panel-quick-run"))


def build_detail():
    return panel_board("Docker panel — container detail", 520, 1360, detail_panel())


def build_images():
    return panel_board("Docker panel — images tab", 520, 1000, images_panel())


def build_volumes():
    return panel_board("Docker panel — volumes tab", 520, 1000, volumes_panel())


def error_box(title, body, command):
    return f"""<div style="padding: 14px; border-radius: 11px; background: {DANGER_SOFT}; border: 1px solid {DANGER_BORDER}; display: flex; flex-direction: column; gap: 10px">
  <span style="display: flex; align-items: center; gap: 8px; font-size: 13px; color: {TEXT}">{glyph("f071", 13, DANGER)}{title}</span>
  <span style="font-size: 12px; line-height: 1.5; color: {DIM}">{body}</span>
  <code style="padding: 8px 10px; border-radius: 8px; background: {FIELD}; color: {TEXT}; font-family: inherit; font-size: 12px">{command}</code>
</div>"""


def build_states():
    width, height = 1520, 820
    spacer = '    <div style="flex: none; width: 40px"></div>\n'
    frames = (
        frame("Nothing running", "\n".join([panel_header("Nothing running", "idle", show_stop_all=False), tab_bar(containers="0"), quick_run("empty", "st-empty"), SEPARATOR, empty_list()]))
        + spacer
        + frame("Daemon unreachable", "\n".join([panel_header("Daemon not reachable", "error", show_stop_all=False), tab_bar(containers="–", disabled=True), error_box("Can’t reach the Docker daemon.", "Start the service in a terminal, then press r to refresh.", "sudo systemctl start docker"), quick_run("disabled", "st-down")]), step_color=DANGER)
        + spacer
        + frame("No permission on the socket", "\n".join([panel_header("Permission denied", "error", show_stop_all=False), tab_bar(containers="–", disabled=True), error_box("Your user can’t use the Docker socket.", "Add yourself to the docker group, then log out and back in.", "sudo usermod -aG docker $USER"), quick_run("disabled", "st-perm")]), step_color=DANGER)
    )
    body = board_open(width, height, "Panel — edge states", "What the panel shows when there is nothing to list or Docker can’t be reached. Tabs and quick run grey out until it can.") + lane("", frames) + board_close()
    return board("Docker panel edge states", width, height, body)


def build_flow_quick_run():
    width, height = 3040, 980
    busy_header = panel_header("3 running · 2.3% CPU · 257 MiB")
    frames = (
        frame("1a · Type — local matches", "\n".join([busy_header, tab_bar(containers="3"), quick_run("suggest", "qr-1a", "re", LOCAL_SUGGESTIONS)]), "↑↓ pick, Tab completes, Enter runs. Suggestions come from docker images.")
        + arrow(glyph="·")
        + frame("1b · Type — not on this machine", "\n".join([busy_header, tab_bar(containers="3"), quick_run("download", "qr-1b", "ubuntu:24.04")]), "No local match: the notice and the button say it will download.")
        + arrow()
        + frame("2 · Downloading", "\n".join([busy_header, tab_bar(containers="3"), quick_run("pulling", "qr-2", "ubuntu:24.04", message="Pulling ubuntu:24.04 from Docker Hub — 3 of 5 layers")]), "Skipped for local images: they start straight away.")
        + arrow()
        + frame("3 · Running, added to the list", "\n".join([panel_header("4 running · 2.6% CPU · 659 MiB"), tab_bar(), status_line("success", "Started quirky_hopper from ubuntu:24.04"), quick_run("empty", "qr-3"), SEPARATOR, list_header(), stack(row("quirky_hopper", "cursor", image="ubuntu:24.04", uptime="Up 1 s", cpu="0.0%", cpu_width="1%"), row("postgres"))]), "The field clears; the new row takes the cursor and carries the --rm tag.")
        + arrow()
        + frame("4 · Stopped, destroyed", "\n".join([busy_header, tab_bar(containers="3"), status_line("done", "Stopped and removed quirky_hopper"), quick_run("empty", "qr-4"), SEPARATOR, list_header(), stack(row("postgres"))]), "Stop, or the main process exiting, deletes it: nothing is left in docker ps -a.")
        + arrow(color=DANGER_BORDER, glyph="↘")
        + frame("Error · image not found", "\n".join([busy_header, tab_bar(containers="3"), quick_run("error", "qr-5", "ubunto:24.04", message="pull access denied for ubunto — repository does not exist")]), "Docker’s own message on one line; the text stays for a fix and retry.", step_color=DANGER)
    )
    body = board_open(width, height, "Flow — quick run a throwaway container", "docker run -d --rm: it runs detached and is destroyed once it stops. The field suggests local images; anything else is downloaded from Docker Hub. The image is checked before anything runs and passed as one argument.") + lane("", frames) + board_close()
    return board("Quick run flow", width, height, body)


def confirm_overlay():
    return f"""<div style="position: absolute; left: 0; right: 0; top: 0; bottom: 0; background: rgba(11, 14, 20, 0.72); display: flex; align-items: center; justify-content: center; padding: 20px">
  <div role="dialog" aria-labelledby="confirm-title" style="width: 100%; box-sizing: border-box; padding: 18px; border-radius: 12px; background: {FIELD}; border: 1px solid #2c3442; display: flex; flex-direction: column; gap: 12px">
    <span id="confirm-title" style="font-size: 15px; font-weight: 700; color: {TEXT}">Stop 3 containers?</span>
    <span style="font-size: 12px; line-height: 1.5; color: {DIM}">postgres, mailpit and quirky_hopper stop. quirky_hopper was started with --rm and is destroyed.</span>
    <div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 8px">
      {action_button("Cancel", full_width=True)}
      {action_button("Stop all", border=DANGER, background=DANGER, color=FIELD, full_width=True)}
    </div>
  </div>
</div>"""


def build_flow_stop():
    width, height = 2040, 2080
    four = ["postgres", "redis", "mailpit", "quirky_hopper"]
    three = ["postgres", "mailpit", "quirky_hopper"]
    field_ids = itertools.count(1)

    def containers(meta, names, states=None, tone="normal", show_stop_all=True, stop_all_focus=False, status=None, count=None, overlay=""):
        parts = [panel_header(meta, tone, show_stop_all, stop_all_focus), tab_bar(containers=count or str(len(names)))]
        if status:
            parts.append(status)
        parts += [quick_run("empty", f"fs-{next(field_ids)}"), SEPARATOR, list_header(), rows(names, states)]
        if overlay:
            parts.append(overlay)
        return "\n".join(parts)

    lane_one = (
        frame("1 · Stop button or s", containers("4 running · 2.6% CPU · 266 MiB", four, {"redis": "cursor"}), "The row under the cursor shows its stop button in red.")
        + arrow()
        + frame("2 · Stopping", containers("4 running · 2.6% CPU · 266 MiB", four, {"redis": "stopping"}), "docker stop gives it 10 s to exit cleanly. Other rows stay usable.")
        + arrow()
        + frame("3 · Gone", containers("3 running · 2.2% CPU · 254 MiB", three, {"mailpit": "cursor"}, status=status_line("done", "Stopped redis")), "The cursor moves to the next row; the bar badge drops to 3.")
    )
    lane_all = (
        frame("1 · Stop all or S", containers("3 running · 2.2% CPU · 254 MiB", three, stop_all_focus=True))
        + arrow()
        + frame("2 · Confirm", containers("3 running · 2.2% CPU · 254 MiB", three, overlay=confirm_overlay()), "←/→ pick, Enter confirms, Esc cancels. Stop all is preselected.")
        + arrow()
        + frame("3 · Stopping all", containers("Stopping 3 containers…", three, {n: "stopping" for n in three}, tone="busy", show_stop_all=False), "One docker stop call with every id, so they stop in parallel.")
        + arrow()
        + frame("4 · Empty", "\n".join([panel_header("Nothing running", "idle", show_stop_all=False), tab_bar(containers="0"), status_line("done", "Stopped 3 containers"), quick_run("empty", "fa-4"), SEPARATOR, empty_list()]), "The bar icon dims and the badge goes away.")
    )
    body = board_open(width, height, "Flow — stop one, stop all", "Stopping one container is a single click. Stopping all asks first. The list and badge update from the poll that runs straight after.") + lane("Stop one", lane_one) + lane("Stop all", lane_all) + board_close()
    return board("Stop and stop all flow", width, height, body)


def build_elements():
    width, height = 1240, 2300
    card_style = f"box-sizing: border-box; padding: 20px; background: #0f131a; border: 1px solid {LINE}; border-radius: 14px; display: flex; flex-direction: column; gap: 14px"

    def card(title, kit, *items):
        return f"""<div style="{card_style}">
  <div style="display: flex; justify-content: space-between; align-items: baseline"><span style="font-size: 15px; font-weight: 700; color: {TEXT}">{title}</span><span style="font-size: 11px; color: {DIM}">{kit}</span></div>
  {"".join(items)}
</div>"""

    def state(label, inner):
        return f'<div style="display: flex; flex-direction: column; gap: 6px"><span style="{LABEL}">{label}</span>{inner}</div>'

    def note(text):
        return f'<span style="font-size: 11px; line-height: 1.5; color: {DIM}">{text}</span>'

    left = [
        card("Panel header", "PanelHero",
             state("Running", panel_header("4 running · 2.6% CPU · 659 MiB")),
             state("Nothing running", panel_header("Nothing running", "idle", show_stop_all=False)),
             state("Busy", panel_header("Stopping 3 containers…", "busy", show_stop_all=False)),
             state("Error", panel_header("Daemon not reachable", "error", show_stop_all=False))),
        card("Tabs", "segmented control",
             state("Containers", tab_bar("containers")),
             state("Images", tab_bar("images")),
             state("Volumes", tab_bar("volumes")),
             state("Disabled — daemon down", tab_bar(containers="–", disabled=True))),
        card("Quick run", "TextField + list",
             state("Empty", quick_run("empty", "el-qr-empty")),
             state("Local matches", quick_run("suggest", "el-qr-suggest", "post", [("postgres:16-alpine", "276 MB"), ("postgres:15", "412 MB")])),
             state("Not local — will download", quick_run("download", "el-qr-download", "ubuntu:24.04")),
             state("Downloading", quick_run("pulling", "el-qr-pulling", "redis:7", message="Pulling redis:7 from Docker Hub — 3 of 5 layers")),
             state("Error", quick_run("error", "el-qr-error", "ubunto:24.04", message="pull access denied for ubunto — repository does not exist")),
             state("Disabled", quick_run("disabled", "el-qr-disabled"))),
    ]
    right = [
        card("Container row", "CursorSurface",
             state("Default", row("redis")),
             state("Keyboard cursor", row("postgres", "cursor")),
             state("Stopping", row("mailpit", "stopping")),
             state("Ephemeral · long name", container_row("billing-service-integration-localstack-1", "localstack/localstack:3", uptime="Up 3 min", ephemeral=True, cpu="143%", cpu_width="100%", mem="1.4 GiB", mem_width="61%")),
             note("Name, image and usage only. Ports and mounts live in the detail view; › opens it. CPU is a share of one core, so it can pass 100%.")),
        card("List header and filter", "PanelActionButton + TextField",
             state("Filter closed", list_header()),
             state("Filtering", list_header(meta="2 of 4", filter_state="open", filter_value="redis") + stack(row("redis"), container_row("cache", "redis:7-alpine", uptime="Up 5 h"))),
             state("No match", list_header(meta="0 of 4", filter_state="open", filter_value="kafka") + f'<span style="padding: 12px 0; text-align: center; font-size: 12px; color: {DIM}">No running container matches “kafka”.</span>'),
             note("Matches name or image. Esc clears, then closes it. Stop all still stops everything.")),
        card("Status line", "under the header",
             status_line("success", "Started quirky_hopper from ubuntu:24.04"),
             status_line("done", "Stopped redis"),
             status_line("busy", "Stopping 3 containers…"),
             status_line("error", "pull access denied for ubunto — repository does not exist")),
        card("Buttons", "Button · PanelActionButton",
             '<div style="display: flex; flex-wrap: wrap; gap: 10px; align-items: center">'
             + action_button("Run in background", "f04b", border=ACCENT, background=ACCENT, color=FIELD)
             + action_button("Logs", "f489")
             + action_button("Stop", "f04d", border=DANGER_BORDER, background=DANGER_SOFT, color=DANGER)
             + action_button("Stop all", border=DANGER, background=DANGER, color=FIELD)
             + action_button("Cancel")
             + action_button("Stop all", "f04d", height=32, border=DANGER_BORDER, background=DANGER_SOFT, color=DANGER, font_size=12)
             + action_button("Disabled", opacity="0.45", disabled=True)
             + "</div>",
             '<div style="display: flex; flex-wrap: wrap; gap: 10px; align-items: center">'
             + icon_button("f04d", "Stop")
             + icon_button("f04d", "Stop, focused", color=DANGER, border=DANGER_BORDER, background=DANGER_SOFT)
             + icon_button("f04b", "Run", color=ACCENT)
             + icon_button("f1f8", "Remove", color=DANGER)
             + icon_button("f1f8", "Remove, in use", color=DANGER, opacity="0.35")
             + icon_button("f0b0", "Filter")
             + icon_button("f0c5", "Copy")
             + icon_button("f110", "Busy", color=DIM, size=12)
             + "</div>",
             note("38 px actions · 32 px header actions · 28 px icon buttons. Radius 9 for buttons and fields, 11 for rows, 14 for panels.")),
        card("Usage meters", "from docker stats",
             '<div style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 14px">'
             + meter("CPU", "1.8%", "18%", ACCENT) + meter("CPU", "64%", "64%", ACCENT) + meter("CPU", "143%", "100%", "#ff8f40", "#ff8f40")
             + meter("MEM", "214 MiB", "22%", MEM) + meter("MEM", "1.4 GiB", "61%", MEM) + meter("MEM", "—", "0%", MEM)
             + "</div>",
             note("Past one core the CPU bar caps and turns orange. Memory is the share of the container’s limit. “—” until the first sample.")),
        card("Key hints", "PanelKeyCatcher",
             key_hints([("↑↓", "select"), ("Enter", "details / run"), ("s", "stop"), ("S", "stop all"), ("/", "quick run"), ("f", "filter"), ("d", "remove"), ("1 2 3", "tabs"), ("r", "refresh"), ("Tab", "next panel"), ("Esc", "back / close")])),
    ]
    column = '<div style="display: flex; flex-direction: column; gap: 28px">{}</div>'
    body = (board_open(width, height, "Panel elements", "Every piece of the plugin, in each state. All boards are built from these same pieces, so they stay identical. Each names the Omarchy shell part it maps to.")
            + '  <div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 28px; align-items: start">'
            + column.format("".join(left)) + column.format("".join(right))
            + "</div>\n" + board_close())
    return board("Docker panel elements", width, height, body)


# Marketing --------------------------------------------------------------------

MARKETING_W, MARKETING_H = 1600, 900
CROP = "; height: 756px; overflow: hidden; flex: none"


def marketing(title, text_column, visuals):
    body = marketing_open(MARKETING_W, MARKETING_H) + f"""  <div style="flex: 1 1 auto; min-width: 0; display: flex; flex-direction: column; gap: 24px">
{text_column}
  </div>
{visuals}
""" + board_close()
    return board(title, MARKETING_W, MARKETING_H, body)


def features(*items):
    return '<div style="display: flex; flex-direction: column; gap: 18px; margin-top: 6px">' + "".join(items) + "</div>"


def build_marketing_preview():
    terminal = f"""<div aria-hidden="true" style="position: absolute; left: 20px; top: 54px; width: 300px; height: 470px; box-sizing: border-box; border-radius: 12px; border: 1px solid {LINE}; background: {FIELD}; padding: 14px 16px; font-size: 11px; line-height: 1.75; color: {DIM}; white-space: pre; overflow: hidden; opacity: 0.8">$ docker compose up -d
<span style="color: {SUCCESS}">✔</span> Container postgres  Started
<span style="color: {SUCCESS}">✔</span> Container redis     Started
<span style="color: {SUCCESS}">✔</span> Container mailpit   Started
$ <span style="display: inline-block; width: 7px; height: 13px; vertical-align: -2px; background: {BODY}"></span></div>"""
    open_panel = panel(
        panel_header("4 running · 2.6% CPU · 659 MiB"),
        tab_bar(),
        quick_run("suggest", "hero-quick-run", "re", LOCAL_SUGGESTIONS[:2]),
        SEPARATOR,
        list_header(),
        rows(["postgres", "redis"], {"postgres": "cursor"}),
        extra="; position: absolute; right: 16px; top: 44px",
    )
    text = "\n".join([
        eyebrow("an Omarchy plugin for Docker"),
        headline("Your containers, right in your bar."),
        lede("Berth shows what Docker is running and what it costs, starts throwaway containers, and stops them again — without leaving your desktop."),
        features(
            feature("&#xf2db;", "Live usage per container", "CPU and memory at a glance; click a row for graphs, ports and mounts."),
            feature("&#xf04b;", "Quick run with --rm", "Autocompletes your local images, downloads the rest from Docker Hub."),
            feature("&#xf1c0;", "Images and volumes", "See what’s taking up disk and what’s still in use."),
        ),
        f'<code style="align-self: flex-start; margin-top: 8px; padding: 10px 14px; border-radius: 9px; background: {ROW}; border: 1px solid #252b36; color: {TEXT}; font-family: inherit; font-size: 13px"><span style="color: {DIM}">$</span> omarchy plugin add [REPO URL]</code>',
    ])
    visuals = f'<div style="{SCREEN_STYLE}; width: 780px; height: 756px">{screen_bar(4)}{terminal}{open_panel}</div>'
    return marketing("Berth — preview", text, visuals)


def build_marketing_containers():
    list_panel = panel(
        panel_header("4 running · 2.6% CPU · 659 MiB"),
        tab_bar(),
        list_header(),
        rows(["postgres", "redis", "mailpit", "eager_turing", "billing-api"], {"postgres": "cursor"}),
        extra=CROP,
    )
    text = "\n".join([
        eyebrow("Containers"),
        headline("Every container, one click deep.", 46),
        lede("Name, image, CPU and memory for everything running. Click a row for live graphs, ports, mounts and logs."),
        features(
            feature("&#xf04d;", "Stop one, or stop all", "One click per container; stopping everything asks first."),
            feature("&#xf0b0;", "Filter as you type", "Narrow the list by name or image."),
        ),
    ])
    return marketing("Berth — containers", text, list_panel + detail_panel(extra=CROP))


def build_marketing_quick_run():
    step = f"font-size: 13px; font-weight: 700; color: {ACCENT}"

    def labelled(label, html):
        return f'<div style="display: flex; flex-direction: column; gap: 10px"><span style="{step}">{label}</span>{html}</div>'

    suggest = panel(panel_header("3 running · 2.3% CPU · 257 MiB"), quick_run("suggest", "mk-qr-suggest", "re", LOCAL_SUGGESTIONS))
    download = panel(quick_run("download", "mk-qr-download", "ubuntu:24.04"))
    result = panel(
        panel_header("4 running · 2.6% CPU · 659 MiB"),
        tab_bar(),
        status_line("success", "Started quirky_hopper from ubuntu:24.04"),
        list_header(),
        stack(row("quirky_hopper", "cursor", image="ubuntu:24.04", uptime="Up 1 s", cpu="0.0%", cpu_width="1%"), row("postgres"), row("redis")),
    )
    text = "\n".join([
        eyebrow("Quick run"),
        headline("Throwaway containers, two keys away.", 46),
        lede("Press / and type an image. Local images autocomplete; anything else is pulled from Docker Hub. It runs with --rm, so it’s gone the moment it stops."),
    ])
    visuals = (f'<div style="flex: none; width: 440px; display: flex; flex-direction: column; gap: 24px">{labelled("Type — local images suggest themselves", suggest)}{labelled("Not local? It says it will download", download)}</div>'
               + f'<div style="flex: none; width: 440px">{labelled("Running, tagged --rm", result)}</div>')
    return marketing("Berth — quick run", text, visuals)


def build_marketing_storage():
    text = "\n".join([
        eyebrow("Images and volumes"),
        headline("Know what’s eating your disk.", 46),
        lede("Every local image and volume with its size and the containers that use it. Run an image in one click; clear out what nothing uses."),
        features(
            feature("&#xf1b2;", "Images", "Size, age and which containers use each one."),
            feature("&#xf1c0;", "Volumes", "Largest first; in-use volumes can’t be removed by accident."),
        ),
    ])
    return marketing("Berth — images and volumes", text, images_panel(extra=CROP) + volumes_panel(extra=CROP))


BUILDERS = {
    "Panel": build_panel,
    "Detail": build_detail,
    "Images": build_images,
    "Volumes": build_volumes,
    "States": build_states,
    "FlowQuickRun": build_flow_quick_run,
    "FlowStop": build_flow_stop,
    "Elements": build_elements,
    "MarketingPreview": build_marketing_preview,
    "MarketingContainers": build_marketing_containers,
    "MarketingQuickRun": build_marketing_quick_run,
    "MarketingStorage": build_marketing_storage,
}

if __name__ == "__main__":
    names = sys.argv[1:] or list(BUILDERS)
    for name in names:
        html = BUILDERS[name]()
        assert "dc-import" not in html, name
        (OUT / f"{name}.dc.html").write_text(html)
        print(f"wrote {name}.dc.html")
