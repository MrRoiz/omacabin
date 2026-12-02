# Cabin

Docker containers, images and volumes in your [Omarchy](https://omarchy.org) bar.

![Cabin: the Docker panel open from the Omarchy bar](preview.png)

> **Status: in development.** Not yet tested on a live Omarchy shell.

## Features

- **Running containers:** name, image, uptime, CPU and memory for each. The
  bar icon takes your theme's accent colour while anything runs, and turns red
  when Docker can't be reached.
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

![The container list and a container's detail view](media/containers.png)

![Quick run: local images autocomplete, others download first](media/quick-run.png)

![The Images and Volumes tabs](media/images-and-volumes.png)

The images are design mock-ups in the Ayu Dark palette; Cabin takes its colours
from your theme.

## Requirements

- Omarchy with the Omarchy shell (plugins and bar widgets).
- Docker installed, with the daemon running (`sudo systemctl enable --now docker`).
- Your user in the `docker` group, so Cabin can use the Docker socket without
  `sudo` (`sudo usermod -aG docker $USER`, then log out and back in).
- A Nerd Font for the icons. Omarchy's default, JetBrainsMono Nerd Font, works.

## Install

```bash
omarchy plugin add https://github.com/MrRoiz/cabin --enable
```

Cabin lands in the right section of the bar. To place it elsewhere:

```bash
omarchy bar move roiz.cabin --section right
```

## Usage

Click the icon to open the panel; right-click refreshes it. In the panel:

| Key | Action |
|---|---|
| `↑` `↓` | Select a row |
| `←` `→`, `1` `2` `3` | Switch between Containers, Images and Volumes |
| `Enter` | Open a container's details, or run the selected image |
| `s` / `S` | Stop the selected container / stop all |
| `d` | Remove the selected image or volume |
| `/` | Quick run an image |
| `f` | Filter |
| `o` / `c` | In details: open logs / copy the container ID |
| `r` | Refresh |
| `Esc` | Back, or close the panel |

You can toggle the panel from a keybinding with
`omarchy-shell roiz.cabin toggle`.

## Remove

```bash
omarchy plugin remove roiz.cabin
```

## Settings

`refreshIntervalSec` (default 10) sets how often the bar icon polls Docker.
`statsIntervalSec` (default 3) sets how often usage refreshes while the panel
is open; stats are not sampled while it is closed.

## Development

Run the model tests with `node --test tests/`.

## License

[MIT](LICENSE).

Docker is a trademark of Docker, Inc. Cabin is an independent project and is
not affiliated with or endorsed by Docker, Inc.
