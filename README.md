# OmaCabin

**Your Docker containers, right in your [Omarchy](https://omarchy.org) bar.**

OmaCabin puts a small whale next to your clock. It lights up in your theme's
accent colour while anything runs. Click it to see what Docker is running, what
each container costs, and what's taking up your disk. You can also start a
throwaway container or stop everything, all without opening a terminal.

![OmaCabin: the Docker panel open from the Omarchy bar](preview.png)

```bash
omarchy plugin add https://github.com/MrRoiz/omacabin --enable
```

> **Status: early development.** Expect rough edges, and please report them.

## Every container, one click deep

Each running container shows its name, image, uptime, and a live CPU and memory
bar. Click a row for the full picture: a CPU graph, memory against its limit,
network and disk I/O, ports, mounts, and a button that opens its logs.

- **Stop one, or stop them all.** Stopping everything asks first.
- **Filter as you type**, by name or image.
- **Keyboard first.** Every action has a key, listed along the bottom of the
  panel.

![The container list and a container's detail view](media/containers.png)

## Throwaway containers, two keys away

Press `/` and start typing. Your local images come first, followed by Docker Hub
results with their star counts. Type a colon (`redis:`) to list the image's
tags. Anything not on your machine is pulled first, with progress shown. The
container runs with `--rm`, so it's gone the moment it stops.

![Quick run: local images, Docker Hub results and the running container](media/quick-run.png)

## Know what's eating your disk

The Images and Volumes tabs list everything on your machine, with sizes and the
containers that use each item. Run any image in one click. Clean up dangling
images or unused volumes in one go: OmaCabin asks first, removes only the
volumes it listed, and never anything a container still uses.

![The Images and Volumes tabs](media/images-and-volumes.png)

## Looks like your desktop

Every colour comes from your active Omarchy theme, and corners follow your
Hyprland rounding. The bar icon uses your accent colour while containers run,
the bar's own colour when nothing does, and turns red when Docker can't be
reached. The images above use the Ayu Dark theme.

## Requirements

- Omarchy with the Omarchy shell (plugins and bar widgets).
- Docker installed, with the daemon running (`sudo systemctl enable --now docker`).
- Your user in the `docker` group, so OmaCabin can use the Docker socket without
  `sudo` (`sudo usermod -aG docker $USER`, then log out and back in).
- A Nerd Font for the icons. Omarchy's default, JetBrainsMono Nerd Font, works.
- `curl`, to list an image's tags from Docker Hub (Omarchy includes it).

## Install

```bash
omarchy plugin add https://github.com/MrRoiz/omacabin --enable
```

OmaCabin lands in the right section of the bar. To place it elsewhere:

```bash
omarchy bar move roiz.omacabin --section right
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
| `/` | Quick run an image (Containers), download an image (Images) |
| `f` | Filter |
| `o` / `c` | In details: open logs / copy the container ID |
| `r` | Refresh |
| `Esc` | Back, or close the panel |

To open the panel from a keybinding, bind it to
`omarchy-shell roiz.omacabin toggle`.

## Settings

`refreshIntervalSec` (default 10) sets how often the bar icon polls Docker.
`statsIntervalSec` (default 3) sets how often usage refreshes while the panel
is open; stats are not sampled while it is closed.

## Remove

```bash
omarchy plugin remove roiz.omacabin
```

## Development

Run the model tests with `node --test tests/`.

## License

[MIT](LICENSE).

Docker is a trademark of Docker, Inc. OmaCabin is an independent project and is
not affiliated with or endorsed by Docker, Inc.
