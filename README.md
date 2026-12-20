<p align="center">
  <img src="docs/banner.png" alt="SeventySeven Engine" width="100%">
</p>

<p align="center">
  <b>The Wine engine behind SeventySeven tunnels</b><br>
  Built from CodeWeavers' CrossOver 26.3.0 sources · x86_64 under Rosetta 2 · Vulkan → Metal
</p>

---

## What it is

SeventySeven sells **tunnels**: Windows games tuned one by one to run like native on Apple Silicon Macs.
This repository is the free, open part — the engine every tunnel runs on — published under the LGPL
together with every change we make to Wine.

The games and the tunnels themselves are **not** here. Every tunnel needs your own copy of the game.

| | |
|---|---|
| **Base** | CrossOver 26.3.0 (Wine 11.0 + CodeWeavers patches), LGPL-2.1 |
| **Mode** | wow64 — 32 and 64-bit games in one prefix |
| **Graphics** | Vulkan → Metal (MoltenVK) · D3D11 → Metal (DXMT) |
| **Macs** | M1 to M4 |

## Our patches

| Patch | What it fixes |
|---|---|
| [`0001`](patches/0001-win32u-vulkan-wow64-host-memory-no-exec.patch) — Vulkan host memory without exec | 32-bit games without DEP (e.g. FINAL FANTASY VIII 2013): Wine maps all their memory as executable, and macOS raises `EXC_GUARD` every time the GPU touches imported Vulkan memory → drops to 1–2 FPS. The exec bit is removed from that memory only. `WINE_VK_KEEP_EXEC=1` turns it off. |
| [`0002`](patches/0002-mac-dock-name-per-app.patch) — app names | `S77_APP_NAMES="FF8_EN=Final Fantasy VIII;steam=Steam"` gives each program a real name in the menu bar instead of the `.exe` name. |
| [`0003`](patches/0003-mac-dock-link-friendly-name.patch) — Dock names | Applies the same names to CrossOver's per-app loader link (Hack 22144, enabled by `WINEDLLPATH`), which is what the Dock shows. Without it every game is called "wine". |

Not a patch, but required: `CX_REPORT_REAL_USERNAME=1` — CrossOver always reports the user "crossover"; with it, Steam recognises a saved sign-in.

<p align="center">
  <img src="docs/lamia3.jpg" alt="" height="220">
</p>

## Downloads

The SeventySeven app downloads these automatically. They are listed in
[Releases → runtimes](../../releases/tag/runtimes) with SHA-256 checksums.

| File | What it is | Source |
|---|---|---|
| `seventyseven-cx26.3.0.tar.xz` | The SeventySeven Engine (this repo's build, debug info stripped) | `crossover-sources-26.3.0.tar.gz` (same release) + [`patches/`](patches) |
| `wine-sikarugir-10.0_6.tar.xz` | Wine 10.0 by the Sikarugir project, used only for the one-time Steam sign-in window | [Sikarugir-App/wine](https://github.com/Sikarugir-App/wine) · [Sikarugir-App/Engines](https://github.com/Sikarugir-App/Engines) |

## Build it yourself

```bash
./build.sh all                              # patch + configure + build + install → dist/
./tools/package-runtime.sh seventyseven-cx26.3.0   # → dist/packages/*.tar.xz + .sha256
```

Needs Xcode and, from Homebrew: `mingw-w64 bison pkgconf gettext gnutls vulkan-headers molten-vk`.
Put the CrossOver sources tarball in `downloads/` — CodeWeavers publishes it at
[codeweavers.com/crossover/source](https://www.codeweavers.com/crossover/source).

## License

Wine and CrossOver's Wine are **LGPL-2.1-or-later**. Our patches and scripts are under the same license.
Bundled third-party libraries keep their own licenses (MoltenVK: Apache-2.0, DXMT: LGPL-2.1, FreeType: FTL or GPL-2.0, GnuTLS: LGPL-2.1).
CrossOver is a trademark of CodeWeavers; this project is not affiliated with or endorsed by CodeWeavers.

<p align="center">
  <sub>Art: original pieces owned by SeventySeven · All game trademarks belong to their owners.</sub>
</p>
