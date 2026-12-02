# Berth design

The panel design and the marketplace images, as boards of a Claude design
canvas.

- `canvas/` holds the canvas: `canvas.json` (layout and pages) and one
  `.dc.html` file per board. `Main.dc.html` (the bar widget) is written by hand.
  The others are generated.
- `build_design.py` writes the generated boards. Each shared piece (container
  row, panel header, tabs, quick-run field, list header, status line) is one
  function in `design_parts.py`, so every board stays identical.
- `design_chrome.py` holds the page chrome: board frames, the bar strip, key
  hints and the marketing layout.

Rebuild every board, or only some:

```bash
python3 build_design.py
python3 build_design.py Panel MarketingPreview
```

The boards load JetBrainsMono Nerd Font from an asset stored with the canvas
(the `/_blob/…` URL in `design_chrome.py`), so they render only inside that
canvas.
