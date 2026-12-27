#!/bin/bash
# Renders the screen pictures of the landing page and of the README with the real screen saver
# renderer (ChronofaceExtension/ChronofaceCore.swift), compiled here with a scratch settings
# folder and a fixed time:
#   web/html/theme-<name>.jpg      (1472x920)   one per dial theme, for the "Colour Palette" section
#   web/html/wallpaper-<name>.jpg  (1600x1000)  the Noir dial over web/html/wallpaper-<name>.svg
#                                               with the app's own dim, for "Your Wallpaper"
#   docs/readme-hero.png           (1800x724)   the picture at the top of the README: the Ocean
#                                               dial large, night mode and wallpaper mode small
#
# Re-run after any change to the dial geometry or to the themes.
#
# Usage: bash generate_landing_shots.sh [all|landing|readme]
#   all (default) writes everything, landing only the web/html pictures, readme only the README one.
set -euo pipefail

ONLY="${1:-all}"
case "$ONLY" in all|landing|readme) ;; *) echo "usage: bash generate_landing_shots.sh [all|landing|readme]" >&2; exit 1 ;; esac

ROOT="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/settings"

# The renderer reads its settings and the cached background from sharedDir and the time from Date().
sed -e "s|static let sharedDir = \"/Users/Shared/Chronoface\"|static let sharedDir = \"$WORK/settings\"|" \
    -e 's/Date()/ShotClock.now/g' \
    "$ROOT/Chronoface/ChronofaceExtension/ChronofaceCore.swift" > "$WORK/Core.swift"
grep -q "static let sharedDir = \"$WORK/settings\"" "$WORK/Core.swift" || { echo "sharedDir line not found in ChronofaceCore.swift" >&2; exit 1; }

cat > "$WORK/main.swift" <<'EOF'
import AppKit

// usage: shots theme <ThemeRaw> <out.jpg>
//        shots wallpaper <wallpaper.svg> <out.jpg>
//        shots screen <ThemeRaw> <Day|Night> <width> <height> <out.png> [wallpaper.svg]
//        shots hero <large.png> <top.png> <bottom.png> <out.png>
enum ShotClock {
    // 10:09:36 today: the classic watch-advert pose, with today's date in the date window.
    static let now: Date = {
        var c = Calendar.current.dateComponents([.year, .month, .day], from: Date(timeIntervalSinceNow: 0))
        c.hour = 10; c.minute = 9; c.second = 36
        return Calendar.current.date(from: c)!
    }()
}

func fail(_ message: String) -> Never {
    FileHandle.standardError.write((message + "\n").data(using: .utf8)!)
    exit(1)
}

func bitmap(_ w: Int, _ h: Int) -> NSBitmapImageRep {
    NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8,
                     samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                     colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
}

let args = CommandLine.arguments

// README picture: one large screen on the left and two small ones on the right, with rounded
// corners on a transparent canvas so it sits on GitHub's light and dark pages alike.
if args.count == 6, args[1] == "hero" {
    let canvas = bitmap(1800, 724)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: canvas)
    let tiles: [(String, NSRect, CGFloat)] = [
        (args[2], NSRect(x: 0, y: 0, width: 1160, height: 724), 24),
        (args[3], NSRect(x: 1184, y: 374, width: 616, height: 350), 14),
        (args[4], NSRect(x: 1184, y: 0, width: 616, height: 350), 14)
    ]
    for (path, rect, radius) in tiles {
        guard let data = FileManager.default.contents(atPath: path), let screen = NSBitmapImageRep(data: data) else { fail("cannot read \(path)") }
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).addClip()
        screen.draw(in: rect)
        NSGraphicsContext.restoreGraphicsState()
        // A hairline, or a black screen melts into a dark page and a white one into a light page.
        let edge = NSBezierPath(roundedRect: rect.insetBy(dx: 1, dy: 1), xRadius: radius - 1, yRadius: radius - 1)
        edge.lineWidth = 2
        NSColor(white: 0.5, alpha: 0.35).setStroke()
        edge.stroke()
    }
    NSGraphicsContext.restoreGraphicsState()
    guard let png = canvas.representation(using: .png, properties: [:]) else { fail("cannot encode \(args[5])") }
    try! png.write(to: URL(fileURLWithPath: args[5]))
    print("Wrote \(args[5])")
    exit(0)
}

let isScreen = (args.count == 7 || args.count == 8) && args[1] == "screen"
guard isScreen || (args.count == 4 && ["theme", "wallpaper"].contains(args[1])) else {
    fail("usage: shots theme <ThemeRaw> <out.jpg> | shots wallpaper <wallpaper.svg> <out.jpg> | shots screen <ThemeRaw> <Day|Night> <width> <height> <out.png> [wallpaper.svg] | shots hero <large.png> <top.png> <bottom.png> <out.png>")
}
let wallpaperPath: String? = isScreen ? (args.count == 8 ? args[7] : nil) : (args[1] == "wallpaper" ? args[2] : nil)
let themeRaw = isScreen ? args[2] : (args[1] == "theme" ? args[2] : "Noir")
let outPath = isScreen ? args[6] : args[3]
let isWallpaper = wallpaperPath != nil

var settings: [String: Any] = [
    "ChronofaceNightModeOption": isScreen ? args[3] : "Day",
    "ChronofaceShowDate": true,
    "ChronofaceShowTemp": false,
    "ChronofaceMovement": "Quartz"
]
if isWallpaper {
    // Rasterize the wallpaper to the file the renderer loads as its custom background.
    guard let wallpaper = NSImage(contentsOfFile: wallpaperPath!) else { fail("cannot read \(wallpaperPath!)") }
    let bg = bitmap(2560, 1600)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bg)
    wallpaper.draw(in: NSRect(x: 0, y: 0, width: 2560, height: 1600))
    NSGraphicsContext.restoreGraphicsState()
    guard let bgURL = BackgroundStore.backgroundFileURL(),
          let bgData = bg.representation(using: .jpeg, properties: [.compressionFactor: 0.95]) else { fail("no background path") }
    try! bgData.write(to: bgURL)
    // Noir in day mode (the wallpaper replaces the dial background only by day), dim 20%.
    settings["ChronofaceTheme"] = themeRaw
    settings["ChronofaceUseCustomBackground"] = true
    settings["ChronofaceBackgroundDim"] = 0.2
} else {
    guard ThemeName(rawValue: themeRaw) != nil else { fail("unknown theme \(themeRaw)") }
    settings["ChronofaceTheme"] = themeRaw
    settings["ChronofaceUseCustomBackground"] = false
}
(settings as NSDictionary).write(toFile: SettingsStore.settingsFilePath, atomically: true)
SettingsStore.reloadFromDisk()

// Draw the real renderer off-screen. The view is laid out at 2560x1600 points: below 70% of the
// screen width the renderer takes itself for the System Settings preview and adds the
// "Open Chronoface app for Options" hint.
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
// A `screen` shot keeps the 2560-point width and takes its height from the requested proportions.
guard !isScreen || (Int(args[4]) != nil && Int(args[5]) != nil) else { fail("width and height must be numbers") }
let pixels: (w: Int, h: Int) = isScreen ? (Int(args[4])!, Int(args[5])!) : (isWallpaper ? (1600, 1000) : (1472, 920))
let frame = NSRect(x: 0, y: 0, width: 2560, height: (2560.0 * Double(pixels.h) / Double(pixels.w)).rounded())
let view = ChronofaceRendererView(frame: frame, isPreview: false)
let shot = bitmap(pixels.w, pixels.h)
shot.size = frame.size
view.cacheDisplay(in: frame, to: shot)
let encoded = isScreen ? shot.representation(using: .png, properties: [:])
                       : shot.representation(using: .jpeg, properties: [.compressionFactor: 0.82])
guard let fileData = encoded else { fail("cannot encode \(outPath)") }
try! fileData.write(to: URL(fileURLWithPath: outPath))
print("Wrote \(outPath)")
EOF

swiftc -O -suppress-warnings -o "$WORK/shots" "$WORK/Core.swift" "$WORK/main.swift"

if [ "$ONLY" != "readme" ]; then
    for theme in White Turquoise Glacier Ocean Tennis "Signal Blue" Salmon Yellow Beige Pistachio Lavender Rose "Sky Blue" Cream Slate Noir; do
        slug="$(echo "$theme" | tr 'A-Z ' 'a-z-')"
        "$WORK/shots" theme "$theme" "$ROOT/web/html/theme-$slug.jpg"
    done

    for name in dusk silk orbit; do
        "$WORK/shots" wallpaper "$ROOT/web/html/wallpaper-$name.svg" "$ROOT/web/html/wallpaper-$name.jpg"
    done
fi

if [ "$ONLY" != "landing" ]; then
    # README picture: the Ocean dial large, night mode and wallpaper mode small. One run, so the
    # three screens show the same time and date.
    mkdir -p "$ROOT/docs"
    "$WORK/shots" screen Ocean Day 1160 724 "$WORK/hero-large.png"
    "$WORK/shots" screen Noir Night 616 350 "$WORK/hero-night.png"
    "$WORK/shots" screen Noir Day 616 350 "$WORK/hero-wallpaper.png" "$ROOT/web/html/wallpaper-dusk.svg"
    "$WORK/shots" hero "$WORK/hero-large.png" "$WORK/hero-night.png" "$WORK/hero-wallpaper.png" "$ROOT/docs/readme-hero.png"
fi
