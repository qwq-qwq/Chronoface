#!/usr/bin/env swift
import AppKit
import ImageIO
import UniformTypeIdentifiers

// Regenerates the Chronoface.app icon set from app-icon-artwork.png.
//
// The artwork is a full-bleed 1024x1024 picture (its corners may be anything:
// the original one has opaque white corners). It is clipped to the macOS icon
// shape from Apple's template: an 824x824 continuous-corner rounded rect
// (radius 185.4) centred on a 1024x1024 canvas, with transparent margins and a
// soft drop shadow. Then every size listed in the asset catalog is written,
// plus the web copies: web/html/app-icon.png (128 px, web demo buttons),
// web/html/apple-touch-icon.png (180 px, opaque and full-bleed) and
// web/html/favicon.ico (16, 32 and 48 px, drawn from web/html/favicon.svg).
//
// Run from the repository root:  swift generate_icon.swift

let artworkPath = "app-icon-artwork.png"
let iconSetPath = "Chronoface/ChronofaceApp/Assets.xcassets/AppIcon.appiconset"

let canvasSize: CGFloat = 1024
let bodySize: CGFloat = 824
let cornerRadius: CGFloat = 185.4
// The artwork is drawn slightly larger than the body, so its own antialiased
// outer edge never shows inside the mask.
let overscan: CGFloat = 6

// Continuous ("squircle") rounded rect: the curvature eases into the straight
// edges instead of starting abruptly as with a circular arc. Bezier
// approximation of the iOS/macOS continuous corner; the curve starts
// 1.52866 * radius away from each corner.
func continuousRoundedRect(_ rect: CGRect, radius r: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let x = rect.minX, y = rect.minY, w = rect.width, h = rect.height
    func p(_ px: CGFloat, _ py: CGFloat) -> CGPoint { CGPoint(x: x + px, y: y + py) }

    path.move(to: p(1.52866483 * r, 0))
    // bottom edge, bottom-right corner
    path.addLine(to: p(w - 1.52866483 * r, 0))
    path.addCurve(to: p(w - 0.66993427 * r, 0.06549600 * r),
                  control1: p(w - 1.08849323 * r, 0), control2: p(w - 0.86840689 * r, 0))
    path.addLine(to: p(w - 0.63149399 * r, 0.07491100 * r))
    path.addCurve(to: p(w - 0.07491100 * r, 0.63149399 * r),
                  control1: p(w - 0.37282392 * r, 0.16905899 * r), control2: p(w - 0.16906001 * r, 0.37282401 * r))
    path.addLine(to: p(w - 0.06549600 * r, 0.66993427 * r))
    path.addCurve(to: p(w, 1.52866483 * r),
                  control1: p(w, 0.86840689 * r), control2: p(w, 1.08849323 * r))
    // right edge, top-right corner
    path.addLine(to: p(w, h - 1.52866483 * r))
    path.addCurve(to: p(w - 0.06549600 * r, h - 0.66993427 * r),
                  control1: p(w, h - 1.08849323 * r), control2: p(w, h - 0.86840689 * r))
    path.addLine(to: p(w - 0.07491100 * r, h - 0.63149399 * r))
    path.addCurve(to: p(w - 0.63149399 * r, h - 0.07491100 * r),
                  control1: p(w - 0.16906001 * r, h - 0.37282401 * r), control2: p(w - 0.37282392 * r, h - 0.16905899 * r))
    path.addLine(to: p(w - 0.66993427 * r, h - 0.06549600 * r))
    path.addCurve(to: p(w - 1.52866483 * r, h),
                  control1: p(w - 0.86840689 * r, h), control2: p(w - 1.08849323 * r, h))
    // top edge, top-left corner
    path.addLine(to: p(1.52866483 * r, h))
    path.addCurve(to: p(0.66993427 * r, h - 0.06549600 * r),
                  control1: p(1.08849323 * r, h), control2: p(0.86840689 * r, h))
    path.addLine(to: p(0.63149399 * r, h - 0.07491100 * r))
    path.addCurve(to: p(0.07491100 * r, h - 0.63149399 * r),
                  control1: p(0.37282392 * r, h - 0.16905899 * r), control2: p(0.16906001 * r, h - 0.37282401 * r))
    path.addLine(to: p(0.06549600 * r, h - 0.66993427 * r))
    path.addCurve(to: p(0, h - 1.52866483 * r),
                  control1: p(0, h - 0.86840689 * r), control2: p(0, h - 1.08849323 * r))
    // left edge, bottom-left corner
    path.addLine(to: p(0, 1.52866483 * r))
    path.addCurve(to: p(0.06549600 * r, 0.66993427 * r),
                  control1: p(0, 1.08849323 * r), control2: p(0, 0.86840689 * r))
    path.addLine(to: p(0.07491100 * r, 0.63149399 * r))
    path.addCurve(to: p(0.63149399 * r, 0.07491100 * r),
                  control1: p(0.16906001 * r, 0.37282401 * r), control2: p(0.37282392 * r, 0.16905899 * r))
    path.addLine(to: p(0.66993427 * r, 0.06549600 * r))
    path.addCurve(to: p(1.52866483 * r, 0),
                  control1: p(0.86840689 * r, 0), control2: p(1.08849323 * r, 0))
    path.closeSubpath()
    return path
}

func makeContext(size: Int, colorSpace: CGColorSpace) -> CGContext {
    guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                              bytesPerRow: 0, space: colorSpace,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
        fatalError("Cannot create a \(size)x\(size) bitmap context")
    }
    ctx.interpolationQuality = .high
    return ctx
}

func writePNG(_ image: CGImage, to path: String) {
    let url = URL(fileURLWithPath: path) as CFURL
    guard let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil) else {
        fatalError("Cannot write \(path)")
    }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("Cannot write \(path)") }
}

// MARK: - Master 1024x1024

guard let artwork = NSImage(contentsOfFile: artworkPath)?
        .cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    fatalError("Cannot read \(artworkPath): run from the repository root")
}
let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!

let master: CGImage = {
    let ctx = makeContext(size: Int(canvasSize), colorSpace: colorSpace)
    let inset = (canvasSize - bodySize) / 2
    let body = CGRect(x: inset, y: inset, width: bodySize, height: bodySize)
    let shape = continuousRoundedRect(body, radius: cornerRadius)

    // The shadow is cast by the whole clipped layer, so it follows the icon shape.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 20,
                  color: CGColor(gray: 0, alpha: 0.3))
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    ctx.addPath(shape)
    ctx.clip()
    ctx.draw(artwork, in: body.insetBy(dx: -overscan, dy: -overscan))
    ctx.endTransparencyLayer()
    ctx.restoreGState()

    guard let image = ctx.makeImage() else { fatalError("Cannot render the master icon") }
    return image
}()

// MARK: - Icon set

struct IconEntry: Decodable {
    let size: String
    let scale: String
    let filename: String?
}
struct IconContents: Decodable {
    let images: [IconEntry]
}

let contentsURL = URL(fileURLWithPath: iconSetPath + "/Contents.json")
guard let contentsData = try? Data(contentsOf: contentsURL),
      let contents = try? JSONDecoder().decode(IconContents.self, from: contentsData) else {
    fatalError("Cannot read \(contentsURL.path)")
}

for entry in contents.images {
    guard let filename = entry.filename,
          let points = Double(entry.size.split(separator: "x").first ?? ""),
          let scale = Double(entry.scale.replacingOccurrences(of: "x", with: "")) else { continue }
    let pixels = Int(points * scale)
    let ctx = makeContext(size: pixels, colorSpace: colorSpace)
    ctx.draw(master, in: CGRect(x: 0, y: 0, width: pixels, height: pixels))
    guard let image = ctx.makeImage() else { fatalError("Cannot render \(filename)") }
    writePNG(image, to: iconSetPath + "/" + filename)
    print("\(filename): \(pixels)x\(pixels)")
}

// MARK: - Web copy

// The web demo shows the same icon next to its download buttons (at most 48 pt, so 128 px is enough).
let webIconPath = "web/html/app-icon.png"
let webPixels = 128
let webContext = makeContext(size: webPixels, colorSpace: colorSpace)
webContext.draw(master, in: CGRect(x: 0, y: 0, width: webPixels, height: webPixels))
guard let webIcon = webContext.makeImage() else { fatalError("Cannot render \(webIconPath)") }
writePNG(webIcon, to: webIconPath)
print("\(webIconPath): \(webPixels)x\(webPixels)")

// apple-touch-icon.png: iOS rounds the corners itself and paints transparency black,
// so this one is opaque, has no margins or shadow, and the artwork's white corners
// are covered with its own background colour.
let touchIconPath = "web/html/apple-touch-icon.png"
let touchPixels = 180
let touchContext = makeContext(size: touchPixels, colorSpace: colorSpace)
let touchRect = CGRect(x: 0, y: 0, width: touchPixels, height: touchPixels)
touchContext.setFillColor(CGColor(srgbRed: 16 / 255, green: 16 / 255, blue: 18 / 255, alpha: 1))
touchContext.fill(touchRect)
touchContext.addPath(continuousRoundedRect(touchRect, radius: CGFloat(touchPixels) * 0.24))
touchContext.clip()
touchContext.draw(artwork, in: touchRect.insetBy(dx: -1, dy: -1))
guard let touchIcon = touchContext.makeImage() else { fatalError("Cannot render \(touchIconPath)") }
writePNG(touchIcon, to: touchIconPath)
print("\(touchIconPath): \(touchPixels)x\(touchPixels)")

// favicon.ico: the same mark as favicon.svg for clients that only ask for /favicon.ico.
// An ICO file is a 6-byte header, a 16-byte entry per size, then the PNG images.
let faviconPath = "web/html/favicon.ico"
guard let faviconSVG = NSImage(contentsOfFile: "web/html/favicon.svg") else {
    fatalError("Cannot read web/html/favicon.svg")
}

func pngData(_ image: CGImage) -> Data {
    let data = NSMutableData()
    guard let dest = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else {
        fatalError("Cannot encode a PNG")
    }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("Cannot encode a PNG") }
    return data as Data
}

func littleEndian<T: FixedWidthInteger>(_ value: T) -> Data {
    withUnsafeBytes(of: value.littleEndian) { Data($0) }
}

let faviconSizes = [16, 32, 48]
let faviconImages: [Data] = faviconSizes.map { size in
    let ctx = makeContext(size: size, colorSpace: colorSpace)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
    faviconSVG.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
    NSGraphicsContext.restoreGraphicsState()
    guard let image = ctx.makeImage() else { fatalError("Cannot render \(faviconPath)") }
    return pngData(image)
}

var ico = littleEndian(UInt16(0)) + littleEndian(UInt16(1)) + littleEndian(UInt16(faviconSizes.count))
var imageOffset = 6 + 16 * faviconSizes.count
for (size, data) in zip(faviconSizes, faviconImages) {
    ico += Data([UInt8(size), UInt8(size), 0, 0])           // width, height, palette, reserved
    ico += littleEndian(UInt16(1)) + littleEndian(UInt16(32)) // colour planes, bits per pixel
    ico += littleEndian(UInt32(data.count)) + littleEndian(UInt32(imageOffset))
    imageOffset += data.count
}
faviconImages.forEach { ico += $0 }
do { try ico.write(to: URL(fileURLWithPath: faviconPath)) } catch { fatalError("Cannot write \(faviconPath): \(error)") }
print("\(faviconPath): \(faviconSizes.map(String.init).joined(separator: ", ")) px")
