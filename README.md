# Chronoface

A minimalist **analog clock / watch face screensaver for macOS**: 16 dial themes, luminescent night mode, live weather, and a matching web demo. Free and open source: an analog alternative to Fliqlo and Padbury Clock, and a no-cost one to paid clock screensavers like Bauhaus Clock.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-black?logo=apple)
![Swift 5](https://img.shields.io/badge/Swift-5-orange?logo=swift)
![License: MIT](https://img.shields.io/badge/License-MIT-green)

<p align="center">
  <img src="web/html/themes-grid.jpg" alt="All 16 Chronoface dial themes" width="900">
</p>

## Links

- [Landing page](https://chronoface.perek.rest)
- [Live demo](https://chronoface.perek.rest/chronoface.html) - the entire screen saver running in a browser tab.

## Features

- **16 dial themes**: from classic white and noir to pastel pistachio, lavender, salmon and ocean.
- **3 movement styles**: `Quartz` ticks once a second, `Mechanical` takes eight small steps a second, `Digital` sweeps smoothly.
- **Night mode with lume**: 14 glow colors (amber, green, ice cyan, …) for the hands, hour marks and numerals when it gets dark.
- **Day / Night / Auto**: auto mode computes local sunrise and sunset for your city (NOAA solar equations, no network calls).
- **Live weather for any city**: search by name or use My Location; the temperature sits in the corner of the screen. Optional.
- **Optional date complication**: a tiny date window that matches the theme.
- **Adjustable glow intensity** in the settings.
- **Custom background**: bring your own wallpaper. Pick any image, or pull your current desktop background, with an adjustable dim that keeps the dial in focus.
- **Native and universal**: runs on Apple Silicon and Intel, macOS 13 Ventura and later. The installer is signed and notarized, and the app updates itself.
- **Works offline**: only the optional weather and the update check use the network. No analytics, no accounts.
- **Web version** with the same dial geometry: try it in the [live demo](https://chronoface.perek.rest/chronoface.html) before installing.

## Installation (screen saver)

### From a release build (recommended)

1. Download the latest `Chronoface.pkg` from [Releases](../../releases) and run it.
2. On **macOS 14 Sonoma and later** the installer puts **Chronoface.app** in
   `/Applications` (with the screen saver extension) and opens it automatically so
   you can set theme, movement, night mode and city right away.
3. Enable it in **System Settings → Screen Saver → Chronoface**.
4. To change settings later, open **Chronoface.app** again (there is no
   "Options…" button in System Settings: the modern screen saver extension format
   has no API for one, so configuration lives in the app, the same approach
   Aerial 4 uses).

On **macOS 13 Ventura** the same installer drops a legacy `Chronoface.saver` into
`/Library/Screen Savers/` instead, and there you do get a **Screen Saver Options…**
button in System Settings.

### Legacy `.saver` only

Prefer no app? Download `Chronoface.saver.zip` from Releases, unzip and
double-click `Chronoface.saver`. This installs only the legacy bundle (best on
macOS 13; on Sonoma the app + extension build behaves better).

### Build from source

Requires Xcode 15+ on macOS 13+.

```sh
open Chronoface/Chronoface.xcodeproj
```

Build the `ChronofaceApp` scheme for the app with the screen saver extension
(macOS 14+), or the `Chronoface` scheme for the legacy bundle: Xcode drops
`Chronoface.saver` into the build directory, double-click it to install.

## Web version

The clock is reimplemented in vanilla JS/Canvas, so the landing page and the
live demo draw the same dial as the native screen saver. Source lives in
`web/html/`:

- `index.html`: the landing page.
- `chronoface.html`: the live demo, the whole clock with its settings panel.
- `chronoface.js`: rendering logic of the demo, mirroring the Swift renderer.
- `style.css`: styles of the demo.

Any visual change to the screen saver should be mirrored in `chronoface.js`
and in the previews of `index.html`, and vice versa.

## Repository layout

```
Chronoface/
  Chronoface/ChronofaceView.swift        # legacy .saver for macOS 13 (rendering, settings sheet)
  Chronoface/thumbnail.png               # preview shown in System Settings
  ChronofaceApp/                         # Chronoface.app: settings window, fullscreen preview, updates
  ChronofaceExtension/                   # screen saver extension for macOS 14+
  Chronoface.xcodeproj/                  # Xcode project (schemes Chronoface, ChronofaceApp, ChronofaceExtension)
web/html/                                # landing page and live demo (mirror the Swift rendering)
installer/build-pkg.sh                   # builds the universal .pkg installer
CHANGELOG.md                             # release notes: the section of a version goes into its release
generate_thumbnail.swift                 # regenerates thumbnail.png from the native drawing code
generate_icon.swift                      # regenerates the Chronoface.app icon set from app-icon-artwork.png
generate_marketing_assets.swift          # regenerates og-image.jpg, og-square.jpg and themes-grid.jpg
generate_landing_shots.sh                # regenerates the theme and wallpaper pictures of the landing page
app-icon-artwork.png                     # full-bleed 1024x1024 source artwork for the app icon
.github/workflows/release.yml            # release build, signing and notarization on a v* tag
Jenkinsfile                              # deploy of the web version (chronoface.perek.rest)
```

## Updating the preview thumbnail

```sh
swift generate_thumbnail.swift
```

This re-renders `Chronoface/Chronoface/thumbnail.png` from the same drawing
primitives the screen saver uses, so the System Settings preview always
matches the current default theme.

## Updating the app icon

```sh
swift generate_icon.swift
```

Clips `app-icon-artwork.png` to the macOS icon shape (an 824x824
continuous-corner rounded rect on a 1024x1024 canvas, transparent margins,
soft drop shadow) and writes every size of
`Chronoface/ChronofaceApp/Assets.xcassets/AppIcon.appiconset`, plus the
128 px `web/html/app-icon.png` used by the web demo's download buttons.
Edit the artwork, not the generated PNGs.

## Regenerating marketing assets

```sh
swift generate_marketing_assets.swift
```

Produces three files from the same drawing code as the screen saver:

- `web/html/og-image.jpg` - 1200x630 social card: the Ocean dial alone in the middle, no text (search engines crop the preview to a square and advise against text in it). Referenced by `og:image` / `twitter:card` on the landing page.
- `web/html/og-square.jpg` - the same dial as a square, named as `primaryImageOfPage` in the landing page's structured data: the thumbnail next to the search result.
- `web/html/themes-grid.jpg` - 8x2 strip of all 16 dial themes. Used as the README hero above and as the screenshot in the landing page's structured data.

```sh
bash generate_landing_shots.sh
```

Renders the screen pictures of the landing page with the real screen saver
renderer (`ChronofaceExtension/ChronofaceCore.swift`):

- `web/html/theme-<name>.jpg` - one 16:10 screen per dial theme, shown by the palette of the "Colour Palette" section.
- `web/html/wallpaper-<name>.jpg` - the dial in wallpaper mode over `web/html/wallpaper-<name>.svg` (sample wallpapers), for the "Your Wallpaper" section.

Re-run the script after any change to the dial geometry or to the themes.

## License

[MIT](LICENSE) © Serhii Perekrestov