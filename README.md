# Visual Pinball for Steam Frame

This is my fork of [vpinball/vpinball](https://github.com/vpinball/vpinball), the official Visual Pinball
repo. On the Steam Frame it's a native Linux ARM64 build using BGFX/Vulkan and OpenXR, launched as a
normal Steam library entry. No streaming PC, x86 translation or Lepton. It adds the packaging, the Frame's
controller bindings and a helper that makes a Steam entry for each table.

You need your own tables and ROMs. The only table in the package is upstream's example table.

## Install

Download the install ZIP from the [releases page](https://github.com/astromaddie/vpx-vr/releases).
Unzip it and run this on the Frame, in a terminal or over SSH:

```sh
./install-vpx.sh
```

From a computer that can SSH to the Frame, use `./install-vpx.sh --frame steamos@frame.local` instead.
It adds Visual Pinball X to your library at 72 Hz and 2160x2160 per eye, and opens the example table.
Steam restarts once while it does that. For your own tables, run
`~/Games/VPX/install-vpx.sh --add-table "/path/to/table.vpx" "Table Name"`. Each gets its own library entry.

[docs/SteamFrame.md](docs/SteamFrame.md) has the table helper and the display settings. If you'd
rather build it yourself, the manual
[Steam Frame ARM64 workflow](https://github.com/astromaddie/vpx-vr/actions/workflows/frame-arm64.yml)
on GitHub makes the archive. The [VR architecture](docs/VR_ARCHITECTURE.md) covers the renderer.

It's a development build. Controller input, comfort and compatibility still need checking table by table,
and the guide says which checks to run. It's a personal project, so I'm not promising support or releases.

Visual Pinball is under upstream's license, GPLv3+ for most files. See [LICENSE](LICENSE).
The rest of this page is the upstream README.

---

*An open source pinball table editor and simulator.*

This project was started by Randy Davis, open sourced in 2010 and continued by the Visual Pinball development team. The [official upstream repository](https://github.com/vpinball/vpinball) maintains Visual Pinball.

## Features

- Simulates pinball table physics and renders the table with DirectX, OpenGL or [bgfx](https://bkaradzic.github.io/bgfx/overview.html)
- Simple editor to (re-)create any kind of pinball table
- Live editing of most content within the rendered viewport
- Table logic (and game rules) can be controlled via Visual Basic Script
- Over 1050 real/unique pinball machines from ~100 manufacturers, plus over 550 original creations were rebuilt/designed using the Visual Pinball X editor (over 3000 if one counts all released tables, incl. MODs and different variants), and even more when including its predecessor versions (Visual Pinball 9.X)
- Emulation of real pinball machines via [PinMAME](https://github.com/vpinball/pinmame) is possible via Visual Basic Script (Visual PinMAME), or via the libPinMAME-API/plugin
- Supports configurable camera views (e.g. to allow for correct display in virtual pinball cabinets)
- Support for Tablet/Touch input, Joypads, or specialized pinball controllers
- Support for Stereo3D output
- Support for Head tracking via BAM
- Support for VR/XR HMD rendering (including [PUP](https://www.nailbuster.com/wikipinup), [B2S](https://github.com/vpinball/b2s-backglass) backglass and DMD output support)
- Support for WCG/HDR rendering (for now only via the BGFX (D3D11/12) build)
- Support for Windows (x86), Linux (x86/Arm, incl. RaspberryPi and RK3588), macOS, iOS/iPadOS, Android and Meta Quest (the iOS and Android builds are also available via the respective app stores for free)
- Plugin system to drive/fuel all kinds of displays (DMD, backglass, etc), add custom/dynamically-changed content (PUP, Serum, etc), direct output framework (DOF), sensors, and much more (WIP)

## Download

Upstream's releases are on the [vpinball releases page](https://github.com/vpinball/vpinball/releases). They're the desktop builds. The Steam Frame build is on [this fork's releases page](https://github.com/astromaddie/vpx-vr/releases).

## Documentation

Documentation is currently sparse. Check the [docs](docs) directory for various guides and references.

An [unofficial wiki](https://github.com/dekay/vpinball-wiki) is currently being developed. Community contributions, suggestions, and help are welcome to improve the resource for all users.

## How to build

Build instructions are available in the [make directory README](make/README.md).

## Participate

Read through our [contribution](CONTRIBUTING.md) rules carefully before opening PRs, please.
