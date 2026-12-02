"""Static markup for the shared Docker panel pieces.

Each function is the single source of one component's look; every board is built
from these, so the design stays uniform without runtime imports.
"""
from html import escape

ACCENT = "#59c2ff"
ACCENT_SOFT = "#172332"
DANGER = "#f07178"
DANGER_SOFT = "#1a1216"
DANGER_BORDER = "#5a2f35"
SUCCESS = "#aad94c"
WARN = "#ffb454"
TEXT = "#d9d7cf"
BODY = "#bfbdb6"
DIM = "#8b9099"
ICON_DIM = "#7b7a75"
ROW = "#11151c"
ROW_CURSOR = "#141a23"
LINE = "#1c222c"
CONTROL_BORDER = "#252b36"
FIELD_BORDER = "#2c3442"
FIELD = "#0b0e14"
MEM = "#95e6cb"

NERD = "font-family: 'JBM Nerd'; line-height: 1"
LABEL = f"font-size: 11px; font-weight: 700; letter-spacing: 0.1em; text-transform: uppercase; color: {DIM}"


def glyph(code, size, color="currentColor", extra=""):
    return f'<span aria-hidden="true" style="{NERD}; font-size: {size}px; color: {color}{extra}">&#x{code};</span>'


def container_row(name, image, uptime="Up 2 h", state="default", ephemeral=False,
                  cpu="0.4%", cpu_width="6%", mem="12 MiB", mem_width="4%", show_usage=True):
    has_cursor = state == "cursor"
    is_stopping = state == "stopping"
    background = ROW_CURSOR if has_cursor else ROW
    border = ACCENT if has_cursor else LINE
    opacity = "0.6" if is_stopping else "1"
    dot = WARN if is_stopping else SUCCESS
    uptime_text = "Stopping…" if is_stopping else uptime
    stop_background = DANGER_SOFT if has_cursor else FIELD
    stop_border = DANGER_BORDER if has_cursor else CONTROL_BORDER
    stop_color = DANGER if has_cursor else (DIM if is_stopping else BODY)
    stop_glyph = glyph("f110", 12) if is_stopping else glyph("f04d", 10)
    stop_label = f"Stopping {name}" if is_stopping else f"Stop {name}"
    disabled = " disabled" if is_stopping else ""

    tag = ""
    if ephemeral:
        tag = f'<span style="flex: none; height: 18px; padding: 0 6px; border-radius: 5px; background: {ACCENT_SOFT}; color: {ACCENT}; font-size: 10px; font-weight: 700; display: flex; align-items: center">--rm</span>'

    usage = ""
    if show_usage:
        usage = f"""
  <div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px">
    {meter("CPU", cpu, cpu_width, ACCENT)}
    {meter("MEM", mem, mem_width, MEM)}
  </div>"""

    return f"""<div style="box-sizing: border-box; width: 100%; padding: 12px 12px 12px 14px; border-radius: 11px; background: {background}; border: 1px solid {border}; opacity: {opacity}; display: flex; flex-direction: column; gap: 9px">
  <div style="display: flex; align-items: center; gap: 9px; min-width: 0">
    <span style="flex: none; width: 8px; height: 8px; border-radius: 4px; background: {dot}"></span>
    <div style="flex: 1 1 auto; min-width: 0; display: flex; flex-direction: column; gap: 3px">
      <div style="display: flex; align-items: center; gap: 8px; min-width: 0"><span style="font-size: 14px; font-weight: 700; color: {TEXT}; overflow: hidden; text-overflow: ellipsis; white-space: nowrap">{escape(name)}</span>{tag}</div>
      <span style="display: flex; align-items: center; gap: 6px; font-size: 12px; color: {DIM}; min-width: 0">{glyph("f1b2", 11)}<span style="overflow: hidden; text-overflow: ellipsis; white-space: nowrap">{escape(image)}</span></span>
    </div>
    <span style="flex: none; font-size: 11px; color: {DIM}">{uptime_text}</span>
    <span aria-hidden="true" style="flex: none; font-size: 15px; color: {DIM}">›</span>
    <button type="button" aria-label="{escape(stop_label)}"{disabled} style="flex: none; width: 28px; height: 28px; border-radius: 8px; border: 1px solid {stop_border}; background: {stop_background}; color: {stop_color}; display: flex; align-items: center; justify-content: center; cursor: pointer">{stop_glyph}</button>
  </div>{usage}
</div>"""


def meter(label, value, width, color, value_color=TEXT):
    return f'<div style="display: flex; flex-direction: column; gap: 5px"><div style="display: flex; justify-content: space-between; font-size: 11px"><span style="color: {DIM}">{label}</span><span style="color: {value_color}">{value}</span></div><div style="height: 4px; border-radius: 2px; background: {LINE}"><div style="width: {width}; height: 4px; border-radius: 2px; background: {color}"></div></div></div>'


def panel_header(meta, tone="normal", show_stop_all=True, stop_all_focus=False, title="Docker"):
    meta_color = {"normal": DIM, "idle": DIM, "busy": WARN, "error": DANGER}[tone]
    icon_color = ACCENT if tone in ("normal", "busy") else ICON_DIM
    stop_all = ""
    if show_stop_all:
        border = DANGER if stop_all_focus else DANGER_BORDER
        stop_all = f'<button type="button" style="flex: none; height: 32px; padding: 0 12px; border-radius: 9px; border: 1px solid {border}; background: {DANGER_SOFT}; color: {DANGER}; font-family: inherit; font-size: 12px; font-weight: 700; display: flex; align-items: center; gap: 7px; cursor: pointer">{glyph("f04d", 10)}Stop all</button>'
    return f"""<div style="display: flex; align-items: center; gap: 14px">
  <span style="flex: none; width: 46px; height: 46px; border-radius: 12px; background: {ROW}; border: 1px solid {CONTROL_BORDER}; display: flex; align-items: center; justify-content: center">{glyph("f308", 26, icon_color)}</span>
  <div style="flex: 1 1 auto; min-width: 0; display: flex; flex-direction: column; gap: 3px">
    <span style="font-size: 19px; font-weight: 700; color: {TEXT}">{escape(title)}</span>
    <span style="font-size: 12px; color: {meta_color}; overflow: hidden; text-overflow: ellipsis; white-space: nowrap">{meta}</span>
  </div>
  {stop_all}
</div>"""


def tab_bar(active="containers", containers="4", images="12", volumes="7", disabled=False):
    entries = [("containers", "Containers", containers), ("images", "Images", images), ("volumes", "Volumes", volumes)]
    buttons = []
    for tab_id, label, count in entries:
        is_selected = tab_id == active
        background = ACCENT_SOFT if is_selected else "transparent"
        color = ACCENT if is_selected else BODY
        weight = "700" if is_selected else "400"
        selected = "true" if is_selected else "false"
        buttons.append(f'<button type="button" role="tab" aria-selected="{selected}" style="height: 32px; border-radius: 7px; border: none; background: {background}; color: {color}; font-family: inherit; font-size: 12px; font-weight: {weight}; cursor: pointer">{label} {count}</button>')
    opacity = "0.45" if disabled else "1"
    return f"""<div role="tablist" aria-label="Docker views" style="padding: 3px; border-radius: 10px; background: {FIELD}; border: 1px solid {LINE}; opacity: {opacity}; display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 3px">
  {"".join(buttons)}
</div>"""


def quick_run(state, field_id, value="", suggestions=(), message="", progress="60%"):
    is_focused = state in ("focused", "suggest", "download")
    is_pulling = state == "pulling"
    is_error = state == "error"
    is_disabled = state == "disabled"
    needs_download = state in ("download", "error", "pulling")
    locked = " disabled" if (is_pulling or is_disabled) else ""

    border = FIELD_BORDER
    if is_focused:
        border = ACCENT
    if is_error:
        border = DANGER

    parts = [
        f'<label for="{field_id}" style="{LABEL}">Quick run</label>',
        f'<input id="{field_id}" type="text" value="{escape(value)}" placeholder="Image — type to search local images"{locked} style="height: 38px; width: 100%; box-sizing: border-box; padding: 0 12px; border-radius: 9px; border: 1px solid {border}; background: {FIELD}; color: {TEXT}; font-family: inherit; font-size: 13px; outline: none">',
    ]

    if state == "suggest" and suggestions:
        items = []
        for index, (ref, size) in enumerate(suggestions):
            is_first = index == 0
            background = ACCENT_SOFT if is_first else "transparent"
            selected = "true" if is_first else "false"
            items.append(f'<li role="option" aria-selected="{selected}" style="height: 30px; padding: 0 8px; border-radius: 6px; background: {background}; display: flex; align-items: center; gap: 8px; font-size: 12px; color: {TEXT}">{glyph("f1b2", 11, DIM)}<span>{escape(ref)}</span><span style="margin-left: auto; font-size: 11px; color: {DIM}">{size}</span></li>')
        parts.append(f'<ul role="listbox" aria-label="Local images" style="margin: -4px 0 0; padding: 4px; list-style: none; border-radius: 9px; background: {FIELD}; border: 1px solid {FIELD_BORDER}; display: flex; flex-direction: column; gap: 2px">{"".join(items)}</ul>')

    if state == "download":
        parts.append(f'<div style="padding: 10px 12px; border-radius: 9px; background: {ROW}; border: 1px solid {FIELD_BORDER}; display: flex; align-items: flex-start; gap: 9px; font-size: 12px; line-height: 1.5; color: {TEXT}">{glyph("f019", 12, ACCENT, "; margin-top: 3px")}<span>{escape(value)} isn’t on this machine. Run will download it from Docker Hub first.</span></div>')

    if is_error:
        parts.append(status_line("error", message))

    if is_pulling:
        button_text, button_glyph = "Downloading…", glyph("f110", 12)
        button_style = f"background: {ACCENT_SOFT}; border-color: {ACCENT}; color: {ACCENT}"
    elif is_disabled:
        button_text, button_glyph = "Run in background", glyph("f04b", 11)
        button_style = f"background: {ROW}; border-color: {FIELD_BORDER}; color: {DIM}"
    elif needs_download:
        button_text, button_glyph = "Download and run", glyph("f019", 12)
        button_style = f"background: {ACCENT}; border-color: {ACCENT}; color: {FIELD}"
    else:
        button_text, button_glyph = "Run in background", glyph("f04b", 11)
        button_style = f"background: {ACCENT}; border-color: {ACCENT}; color: {FIELD}"
    parts.append(f'<button type="button"{locked} style="width: 100%; height: 38px; box-sizing: border-box; border-radius: 9px; border: 1px solid; {button_style}; font-family: inherit; font-size: 13px; font-weight: 700; display: flex; align-items: center; justify-content: center; gap: 8px; cursor: pointer">{button_glyph}{button_text}</button>')

    if is_pulling:
        parts.append(f'<div style="display: flex; flex-direction: column; gap: 6px"><div style="height: 4px; border-radius: 2px; background: {LINE}"><div style="width: {progress}; height: 4px; border-radius: 2px; background: {ACCENT}"></div></div><span style="font-size: 11px; color: {DIM}">{message}</span></div>')

    if state in ("empty", "focused", "suggest", "download"):
        parts.append(f'<span style="font-size: 11px; line-height: 1.5; color: {DIM}">Runs detached with --rm: the container is destroyed once it stops.</span>')

    opacity = "0.45" if is_disabled else "1"
    inner = "\n  ".join(parts)
    return f"""<div style="display: flex; flex-direction: column; gap: 10px; opacity: {opacity}">
  {inner}
</div>"""


def list_header(label="Running", meta="updated 2 s ago", filter_state="closed", filter_value="", subject="running containers"):
    is_open = filter_state == "open"
    border = ACCENT if is_open else CONTROL_BORDER
    background = ACCENT_SOFT if is_open else FIELD
    color = ACCENT if is_open else BODY
    expanded = "true" if is_open else "false"
    field = ""
    if is_open:
        field = f"""
  <div style="position: relative">
    {glyph("f0b0", 12, DIM, "; position: absolute; left: 12px; top: 13px")}
    <input type="text" aria-label="Filter {subject}" value="{escape(filter_value)}" placeholder="Filter by name or image" style="height: 38px; width: 100%; box-sizing: border-box; padding: 0 12px 0 32px; border-radius: 9px; border: 1px solid {ACCENT}; background: {FIELD}; color: {TEXT}; font-family: inherit; font-size: 13px; outline: none">
  </div>"""
    return f"""<div style="display: flex; flex-direction: column; gap: 10px">
  <div style="display: flex; align-items: center; gap: 10px">
    <span style="{LABEL}">{label}</span>
    <span style="flex: 1 1 auto; font-size: 11px; color: {DIM}">{meta}</span>
    <button type="button" aria-label="Filter {subject}" aria-expanded="{expanded}" style="flex: none; width: 28px; height: 28px; border-radius: 8px; border: 1px solid {border}; background: {background}; color: {color}; display: flex; align-items: center; justify-content: center; cursor: pointer">{glyph("f0b0", 11)}</button>
  </div>{field}
</div>"""


def status_line(tone, text):
    tones = {
        "success": ("f00c", SUCCESS, SUCCESS),
        "done": ("f00c", BODY, DIM),
        "busy": ("f110", WARN, WARN),
        "error": ("f071", DANGER, DANGER),
    }
    code, text_color, glyph_color = tones[tone]
    return f'<div role="status" style="display: flex; align-items: flex-start; gap: 8px; font-size: 12px; line-height: 1.5; color: {text_color}">{glyph(code, 12, glyph_color, "; flex: none; margin-top: 3px")}<span>{escape(text)}</span></div>'


def icon_button(code, label, color=BODY, opacity="1", border=CONTROL_BORDER, background=FIELD, disabled=False, size=11):
    disabled_attr = " disabled" if disabled else ""
    return f'<button type="button" aria-label="{escape(label)}"{disabled_attr} style="flex: none; width: 28px; height: 28px; border-radius: 8px; border: 1px solid {border}; background: {background}; color: {color}; opacity: {opacity}; display: flex; align-items: center; justify-content: center; cursor: pointer">{glyph(code, size)}</button>'


def action_button(text, code=None, height=38, border=FIELD_BORDER, background=ROW, color=TEXT, font_size=13, opacity="1", disabled=False, full_width=False):
    glyph_html = glyph(code, 11) if code else ""
    disabled_attr = " disabled" if disabled else ""
    width = "width: 100%; " if full_width else ""
    return f'<button type="button"{disabled_attr} style="{width}height: {height}px; box-sizing: border-box; padding: 0 14px; border-radius: 9px; border: 1px solid {border}; background: {background}; color: {color}; opacity: {opacity}; font-family: inherit; font-size: {font_size}px; font-weight: 700; display: inline-flex; align-items: center; justify-content: center; gap: 8px; cursor: pointer">{glyph_html}{text}</button>'


SEPARATOR = f'<div style="height: 1px; background: {LINE}"></div>'


def stack(*items, gap=8):
    return f'<div style="display: flex; flex-direction: column; gap: {gap}px">' + "\n".join(items) + "</div>"


def empty_list():
    return f'<div style="padding: 24px 0; display: flex; flex-direction: column; align-items: center; gap: 8px; text-align: center"><span style="font-size: 14px; color: {TEXT}">No running containers</span><span style="font-size: 12px; color: {DIM}">Start one above, or with docker compose up.</span></div>'
