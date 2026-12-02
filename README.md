# Berth

Docker containers, images and volumes in your [Omarchy](https://omarchy.org) bar.

> **Status: in development.** This version only places Berth's icon in the bar.
> The panel described below is designed but not built yet.

## Features

- **Running containers:** name, image, uptime, CPU and memory for each, with a
  count badge on the bar icon.
- **Container detail:** click a row for a live CPU graph, memory against its
  limit, network and disk I/O, ports, mounts, and its logs.
- **Stop one or stop all:** one click per container; stopping everything asks
  first.
- **Quick run:** type an image to start a throwaway `docker run -d --rm`
  container. Local images autocomplete, and anything else is pulled from Docker
  Hub. The container is destroyed once it stops.
- **Images and volumes:** sizes, which containers use them, and clean-up of
  what nothing uses.
- **Filter:** narrow the container list by name or image.
- **Follows your theme:** every colour comes from the active Omarchy theme.

## Requirements

- Omarchy with the Omarchy shell (plugins and bar widgets).
- Docker installed, with the daemon running (`sudo systemctl enable --now docker`).
- Your user in the `docker` group, so Berth can use the Docker socket without
  `sudo` (`sudo usermod -aG docker $USER`, then log out and back in).
- A Nerd Font for the icons. Omarchy's default, JetBrainsMono Nerd Font, works.

## Install

```bash
omarchy plugin add https://github.com/MrRoiz/berth --enable
```

Berth lands in the right section of the bar. To place it elsewhere:

```bash
omarchy bar move roiz.berth --section right
```

## Usage

Click the icon to open the panel; right-click refreshes it. In the panel:

| Key | Action |
|---|---|
| `↑` `↓` | Select a container |
| `Enter` | Open its details |
| `s` / `S` | Stop the selected container / stop all |
| `/` | Quick run an image |
| `f` | Filter |
| `1` `2` `3` | Containers, Images, Volumes |
| `r` | Refresh |
| `Esc` | Back, or close the panel |

You can toggle the panel from a keybinding with
`omarchy-shell roiz.berth toggle`.

## Remove

```bash
omarchy plugin remove roiz.berth
```

## Design

The panel design lives in [`design/`](design/). See its README to regenerate
it.

## License

[MIT](LICENSE).

Docker is a trademark of Docker, Inc. Berth is an independent project and is
not affiliated with or endorsed by Docker, Inc.
