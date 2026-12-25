# Changelog

Versions follow `MAJOR.MINOR.PATCH`; a `vX.Y.Z` tag starts a release. The section for the tagged version goes into the GitHub Release and the Sparkle update window, so list items are written on a single line.

## 1.1.16 - 2026-12-26

### Changed
- Night mode: the second hand now takes the chosen glow colour at reduced brightness instead of a faint grey, so it is easy to find on the black dial without competing with the hour and minute hands.
- Settings: the wallpaper button is now called "Use wallpaper" and is no longer cut off.

### Fixed
- The uninstall dialogs are in English, like the rest of the app.

### Website
- Live demo: the switch between day and night is animated.
- Landing page: the 16 themes are shown as a palette with a screen preview, and new sections show the clock over your own wallpaper and the weather in the corner of the screen.

## 1.1.15 - 2026-12-25

### Changed
- Hour marks: the marks at 12, 3, 6 and 9 keep their length while the other eight are shorter, and the minute ticks are finer, so the quarters are easier to find at a glance.
- White theme: the hands and hour marks are now steel grey with a light strip instead of near-white, so they no longer fade into the white dial.

### Website
- Live demo: a Download for Mac button, and page buttons that take their colour from the dial so they stay visible on light themes.
- Live demo: the Day and Night tabs in the settings panel switch the clock to that mode and turn Auto off, as in the app.

## 1.1.14 - 2026-12-07

### Fixed
- The app icon has the standard macOS shape with transparent corners: no more white corners around it in the Dock and Finder on macOS Ventura, Sonoma and Sequoia.

### Website
- Live demo: search for any city or press My Location to get its weather and automatic day and night mode, just like in the app.
- Live demo uses far less CPU: the dial is drawn once and only the hands move, at the pace of the chosen movement.
- Landing page: the Mechanical and Digital movement previews now move the same way as in the screen saver.

## 1.1.13 - 2026-11-25

### Added
- Star on GitHub link in the settings window: if you enjoy the screen saver, a star helps other people find it.

### Fixed
- Temperatures just below zero are shown as 0° instead of -0°.

## 1.1.12 - 2026-09-12

### Added
- Weather for any city: search for your city in settings instead of picking from a fixed list, or press My Location to use where your Mac is.

### Changed
- Automatic day and night mode follows sunrise and sunset for the place you choose.
- The installer no longer asks for Rosetta on Apple Silicon Macs.
