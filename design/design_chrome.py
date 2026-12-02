"""Shared chrome for the Docker design boards, so every board uses the same tokens."""

FONT_BLOB = "/_blob/e1b3f58900c7d7bea90354dacca55478"

PAGE_FONT = "'JetBrains Mono', 'JBM Nerd', ui-monospace, monospace"

PANEL_STYLE = (
    "width: 440px; box-sizing: border-box; padding: 20px; background: #0f131a; "
    "border: 1px solid #1c222c; border-radius: 14px; display: flex; flex-direction: column; gap: 16px"
)

ROW_STYLE = (
    "box-sizing: border-box; width: 100%; padding: 12px 12px 12px 14px; border-radius: 11px; "
    "background: {background}; border: 1px solid {border}; display: flex; align-items: center; gap: 10px"
)

ICON_BUTTON_STYLE = (
    "flex: none; width: 28px; height: 28px; border-radius: 8px; border: 1px solid #252b36; "
    "background: #0b0e14; color: {color}; font-family: 'JBM Nerd'; font-size: 11px; "
    "display: flex; align-items: center; justify-content: center; cursor: pointer; opacity: {opacity}"
)

SOFT_DANGER_BUTTON_STYLE = (
    "flex: none; height: 32px; padding: 0 12px; border-radius: 9px; border: 1px solid #5a2f35; "
    "background: #1a1216; color: #f07178; font-family: inherit; font-size: 12px; font-weight: 700; "
    "display: flex; align-items: center; gap: 7px; cursor: pointer"
)

SEPARATOR = '<div style="height: 1px; background: #1c222c"></div>'


def head(title):
    return f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;500;700&amp;display=swap">
<style>
@font-face{{font-family:'JBM Nerd';src:url({FONT_BLOB}) format('truetype');font-display:block}}
body{{margin:0}}
a{{color:#59c2ff}}a:hover{{color:#7cc9ff}}
.kbd{{padding:1px 5px;border-radius:4px;border:1px solid #2c3442;color:#bfbdb6}}
</style>
</helmet>
"""


def bar_strip(count):
    return f"""  <div style="height: 34px; padding: 0 16px; background: #0b0e14; border-bottom: 1px solid #1c222c; display: flex; align-items: center; justify-content: flex-end; gap: 16px; font-size: 13px">
    <span style="position: relative; display: flex; align-items: center; height: 34px"><span style="font-family: 'JBM Nerd'; font-size: 15px; color: #59c2ff">&#xf308;</span><span style="position: absolute; top: 4px; left: 10px; min-width: 13px; height: 13px; padding: 0 3px; box-sizing: border-box; border-radius: 7px; border: 1.5px solid #0b0e14; background: #59c2ff; color: #0b0e14; font-size: 8px; font-weight: 700; display: flex; align-items: center; justify-content: center">{count}</span><span style="position: absolute; left: 0; right: 0; bottom: 0; height: 2px; background: #59c2ff"></span></span>
    <span style="font-family: 'JBM Nerd'; font-size: 14px">&#xf1eb;</span>
    <span style="font-family: 'JBM Nerd'; font-size: 14px">&#xf028;</span>
  </div>
"""


def panel_board_open(width, height):
    return f"""<div style="width: {width}px; height: {height}px; box-sizing: border-box; background: #05070a; color: #bfbdb6; font-family: {PAGE_FONT}; display: flex; flex-direction: column">
"""


def panel_open():
    return f'  <div style="margin: 10px 16px 0 auto; {PANEL_STYLE}">\n'


def key_hints(pairs):
    items = "\n".join(f'      <span><span class="kbd">{key}</span> {action}</span>' for key, action in pairs)
    return f"""    <div style="display: flex; flex-wrap: wrap; gap: 12px; font-size: 11px; color: #8b9099">
{items}
    </div>
"""


def tail(script_body, width, height):
    return f"""</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{width},"height":{height}}}}}'>
class Component extends DCLogic {{
  renderVals() {{
{script_body}
  }}
}}
</script>
</body>
</html>
"""


def board_open(width, height, title, subtitle):
    return f"""<div style="width: {width}px; height: {height}px; box-sizing: border-box; padding: 48px 56px; background: #05070a; color: #bfbdb6; font-family: {PAGE_FONT}; display: flex; flex-direction: column; gap: 30px">
  <div style="display: flex; flex-direction: column; gap: 8px">
    <h1 style="margin: 0; font-size: 28px; font-weight: 700; color: #d9d7cf">{title}</h1>
    <p style="margin: 0; font-size: 14px; line-height: 1.5; color: #8b9099">{subtitle}</p>
  </div>
"""


def frame(step, inner, caption="", step_color="#59c2ff", panel_extra=""):
    caption_html = f'\n      <span style="width: 440px; font-size: 12px; line-height: 1.5; color: #8b9099">{caption}</span>' if caption else ""
    return f"""    <div style="flex: none; display: flex; flex-direction: column; gap: 10px">
      <span style="font-size: 12px; font-weight: 700; color: {step_color}">{step}</span>
      <div style="position: relative; overflow: hidden; {PANEL_STYLE}{panel_extra}">
{inner}
      </div>{caption_html}
    </div>
"""


def arrow(color="#3a4250", glyph="→"):
    return f'    <div aria-hidden="true" style="flex: none; width: 56px; align-self: center; display: flex; justify-content: center; color: {color}; font-size: 24px">{glyph}</div>\n'


def lane(title, frames_html):
    title_html = f'    <span style="font-size: 15px; font-weight: 700; color: #d9d7cf">{title}</span>\n' if title else ""
    return f"""  <div style="display: flex; flex-direction: column; gap: 14px">
{title_html}    <div style="display: flex; align-items: flex-start">
{frames_html}    </div>
  </div>
"""


def row(name, image, uptime="Up 2 h", state="default", ephemeral="false", cpu="0.4%", cpu_width="6%", mem="12 MiB", mem_width="4%"):
    return (f'        <dc-import name="ContainerRow" container-name="{name}" image="{image}" uptime="{uptime}" '
            f'cpu="{cpu}" cpu-width="{cpu_width}" mem="{mem}" mem-width="{mem_width}" state="{state}" '
            f'ephemeral="{ephemeral}" hint-size="100%,96px"></dc-import>')


def header(meta, tone="normal", show_stop_all="true", stop_all_focus="false"):
    return (f'        <dc-import name="PanelHeader" meta="{meta}" tone="{tone}" show-stop-all="{show_stop_all}" '
            f'stop-all-focus="{stop_all_focus}" hint-size="100%,46px"></dc-import>')


def tabs(containers="4", disabled="false"):
    return (f'        <dc-import name="TabBar" active="containers" containers-count="{containers}" '
            f'disabled="{disabled}" hint-size="100%,40px"></dc-import>')


def quick_run(state, field_id, value="", message="", suggestions="", progress="60%"):
    return (f'        <dc-import name="QuickRun" state="{state}" field-id="{field_id}" value="{value}" '
            f'message="{message}" suggestions="{suggestions}" progress="{progress}" hint-size="100%,140px"></dc-import>')


def status(tone, text):
    return f'        <dc-import name="StatusLine" tone="{tone}" text="{text}" hint-size="100%,18px"></dc-import>'


def list_header(meta="updated 2 s ago", filter_state="closed", filter_value=""):
    return (f'        <dc-import name="ListHeader" label="Running" meta="{meta}" filter="{filter_state}" '
            f'filter-value="{filter_value}" hint-size="100%,28px"></dc-import>')


def board_close():
    return "</div>\n"


def marketing_open(width, height):
    return f"""<div style="position: relative; overflow: hidden; width: {width}px; height: {height}px; box-sizing: border-box; padding: 72px 80px; background: #0b0e14; color: #bfbdb6; font-family: {PAGE_FONT}; display: flex; align-items: center; gap: 64px">
"""


def eyebrow(text):
    return f'<span style="align-self: flex-start; height: 28px; padding: 0 12px; border-radius: 14px; background: #172332; color: #59c2ff; font-size: 13px; font-weight: 700; display: flex; align-items: center; gap: 8px"><span style="font-family: \'JBM Nerd\'; font-size: 13px">&#xf1b2;</span>Berth<span style="color: #8b9099; font-weight: 400">· {text}</span></span>'


def headline(text, size=54):
    return f'<h1 style="margin: 0; font-size: {size}px; line-height: 1.12; font-weight: 700; letter-spacing: -0.01em; color: #d9d7cf">{text}</h1>'


def lede(text):
    return f'<p style="margin: 0; font-size: 19px; line-height: 1.55; color: #8b9099">{text}</p>'


def feature(glyph, title, text):
    return f"""<div style="display: flex; gap: 14px; align-items: flex-start">
          <span style="flex: none; width: 36px; height: 36px; border-radius: 10px; background: #11151c; border: 1px solid #252b36; color: #59c2ff; font-family: 'JBM Nerd'; font-size: 15px; display: flex; align-items: center; justify-content: center">{glyph}</span>
          <div style="display: flex; flex-direction: column; gap: 4px"><span style="font-size: 16px; font-weight: 700; color: #d9d7cf">{title}</span><span style="font-size: 14px; line-height: 1.5; color: #8b9099">{text}</span></div>
        </div>"""


def screen_bar(count):
    return f"""<div style="height: 34px; padding: 0 16px; background: #0b0e14; border-bottom: 1px solid #1c222c; display: flex; align-items: center; gap: 16px; font-size: 13px; color: #bfbdb6">
            <span style="font-family: 'JBM Nerd'; font-size: 15px; color: #59c2ff">&#xf303;</span>
            <span style="color: #d9d7cf">1</span><span style="color: #8b9099">2</span><span style="color: #8b9099">3</span>
            <span style="flex: 1 1 auto; text-align: center; color: #d9d7cf">Dec 02 12:40PM</span>
            <span style="position: relative; display: flex; align-items: center; height: 34px"><span style="font-family: 'JBM Nerd'; font-size: 15px; color: #59c2ff">&#xf308;</span><span style="position: absolute; top: 4px; left: 10px; min-width: 13px; height: 13px; padding: 0 3px; box-sizing: border-box; border-radius: 7px; border: 1.5px solid #0b0e14; background: #59c2ff; color: #0b0e14; font-size: 8px; font-weight: 700; display: flex; align-items: center; justify-content: center">{count}</span><span style="position: absolute; left: 0; right: 0; bottom: 0; height: 2px; background: #59c2ff"></span></span>
            <span style="font-family: 'JBM Nerd'; font-size: 14px">&#xf1eb;</span>
            <span style="font-family: 'JBM Nerd'; font-size: 14px">&#xf028;</span>
          </div>"""


SCREEN_STYLE = "flex: none; position: relative; overflow: hidden; border-radius: 16px; border: 1px solid #252b36; background: #05070a; display: flex; flex-direction: column"


def board_crop(board, board_width, board_height, crop_height):
    """Show the 440 px panel of a full panel board (bar strip + panel), cropped to crop_height."""
    return f"""<div style="flex: none; position: relative; overflow: hidden; width: 440px; height: {crop_height}px; border-radius: 14px">
      <div style="position: absolute; left: -64px; top: -44px; width: {board_width}px; height: {board_height}px">
        <dc-import name="{board}" hint-size="{board_width}px,{board_height}px"></dc-import>
      </div>
    </div>"""
