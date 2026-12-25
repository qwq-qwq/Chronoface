#!/bin/bash
# Renders the pictures of the "Your wallpaper" section of the landing page:
#   web/html/wallpaper-<name>.svg  ->  web/html/wallpaper-<name>.jpg  (1600x1000)
#
# The dial is drawn by the real screen saver renderer (ChronofaceExtension/ChronofaceCore.swift),
# compiled here with a scratch settings folder and a fixed time, over the sample wallpaper with
# the app's own dim. Re-run after any change to the dial geometry or to the Noir theme.
#
# Usage: bash generate_wallpaper_shots.sh
set -euo pipefail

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

// usage: shots <wallpaper.svg> <out.jpg>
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
guard args.count == 3 else { fail("usage: shots <wallpaper.svg> <out.jpg>") }

// 1. Rasterize the wallpaper to the file the renderer loads as its custom background.
guard let wallpaper = NSImage(contentsOfFile: args[1]) else { fail("cannot read \(args[1])") }
let bg = bitmap(2560, 1600)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bg)
wallpaper.draw(in: NSRect(x: 0, y: 0, width: 2560, height: 1600))
NSGraphicsContext.restoreGraphicsState()
guard let bgURL = BackgroundStore.backgroundFileURL(),
      let bgData = bg.representation(using: .jpeg, properties: [.compressionFactor: 0.95]) else { fail("no background path") }
try! bgData.write(to: bgURL)

// 2. Settings: Noir in day mode (the wallpaper replaces the dial background only by day), dim 20%.
let settings: [String: Any] = [
    "ChronofaceTheme": "Noir",
    "ChronofaceNightModeOption": "Day",
    "ChronofaceShowDate": true,
    "ChronofaceShowTemp": false,
    "ChronofaceMovement": "Quartz",
    "ChronofaceUseCustomBackground": true,
    "ChronofaceBackgroundDim": 0.2
]
(settings as NSDictionary).write(toFile: SettingsStore.settingsFilePath, atomically: true)
SettingsStore.reloadFromDisk()

// 3. Draw the real renderer off-screen into a 1600x1000 bitmap. The view is laid out at 2560x1600
//    points: below 70% of the screen width the renderer takes itself for the System Settings
//    preview and adds the "Open Chronoface app for Options" hint.
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let frame = NSRect(x: 0, y: 0, width: 2560, height: 1600)
let view = ChronofaceRendererView(frame: frame, isPreview: false)
let shot = bitmap(1600, 1000)
shot.size = frame.size
view.cacheDisplay(in: frame, to: shot)
guard let jpeg = shot.representation(using: .jpeg, properties: [.compressionFactor: 0.82]) else { fail("cannot encode \(args[2])") }
try! jpeg.write(to: URL(fileURLWithPath: args[2]))
print("Wrote \(args[2])")
EOF

swiftc -O -suppress-warnings -o "$WORK/shots" "$WORK/Core.swift" "$WORK/main.swift"

for name in dusk silk orbit; do
    "$WORK/shots" "$ROOT/web/html/wallpaper-$name.svg" "$ROOT/web/html/wallpaper-$name.jpg"
done
