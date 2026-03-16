#!/bin/bash
set -e

cd "$(dirname "$0")"

echo "Building Hive..."
swift build -c debug

APP_DIR="$HOME/Applications/Hive.app"
CONTENTS="$APP_DIR/Contents"
MACOS="$CONTENTS/MacOS"
RESOURCES="$CONTENTS/Resources"

rm -rf "$APP_DIR"
mkdir -p "$MACOS" "$RESOURCES"

cp .build/arm64-apple-macosx/debug/Hive "$MACOS/Hive"
cp Sources/Resources/Info.plist "$CONTENTS/Info.plist"

# Generate .icns from the app's own icon generator
# We'll create a small Swift script to do this
cat > /tmp/hive_icon_gen.swift << 'ICONEOF'
import AppKit

let size: CGFloat = 512
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()
guard let context = NSGraphicsContext.current?.cgContext else { exit(1) }

let inset: CGFloat = size * 0.08
let iconSize = size - inset * 2
let iconRect = CGRect(x: inset, y: inset, width: iconSize, height: iconSize)
let cornerRadius: CGFloat = iconSize * 0.22
let bgPath = CGPath(roundedRect: iconRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

context.saveGState()
context.addPath(bgPath)
context.clip()
let bgColors = [
    CGColor(red: 0.13, green: 0.13, blue: 0.15, alpha: 1.0),
    CGColor(red: 0.07, green: 0.07, blue: 0.09, alpha: 1.0),
]
let bgGradient = CGGradient(
    colorsSpace: CGColorSpaceCreateDeviceRGB(),
    colors: bgColors as CFArray,
    locations: [0.0, 1.0]
)!
context.drawLinearGradient(
    bgGradient,
    start: CGPoint(x: size / 2, y: iconRect.maxY),
    end: CGPoint(x: size / 2, y: iconRect.minY),
    options: []
)

func hexPath(center: CGPoint, radius: CGFloat) -> CGPath {
    let path = CGMutablePath()
    for i in 0..<6 {
        let angle = CGFloat(Double.pi / 3.0 * Double(i)) - CGFloat(Double.pi / 6.0)
        let point = CGPoint(
            x: center.x + radius * cos(angle),
            y: center.y + radius * sin(angle)
        )
        if i == 0 { path.move(to: point) }
        else { path.addLine(to: point) }
    }
    path.closeSubpath()
    return path
}

let center = CGPoint(x: size / 2, y: size / 2)
let cellRadius: CGFloat = iconSize * 0.16
let cellSpacing = cellRadius * 2 + cellRadius * 0.08
let rowHeight = cellSpacing * sin(.pi / 3)

let cells: [CGPoint] = [
    CGPoint(x: center.x, y: center.y + rowHeight * 0.36),
    CGPoint(x: center.x - cellSpacing * 0.5, y: center.y - rowHeight * 0.36),
    CGPoint(x: center.x + cellSpacing * 0.5, y: center.y - rowHeight * 0.36),
]

let amberTop = CGColor(red: 1.0, green: 0.82, blue: 0.3, alpha: 1.0)
let amberBot = CGColor(red: 0.92, green: 0.52, blue: 0.08, alpha: 1.0)

for cell in cells {
    let hex = hexPath(center: cell, radius: cellRadius)
    context.saveGState()
    context.addPath(hex)
    context.clip()
    let cellGradient = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: [amberTop, amberBot] as CFArray,
        locations: [0.0, 1.0]
    )!
    context.drawLinearGradient(
        cellGradient,
        start: CGPoint(x: cell.x, y: cell.y + cellRadius),
        end: CGPoint(x: cell.x, y: cell.y - cellRadius),
        options: []
    )
    context.restoreGState()
}
context.restoreGState()
image.unlockFocus()

// Save as PNG
guard let tiff = image.tiffRepresentation,
      let bitmap = NSBitmapImageRep(data: tiff),
      let png = bitmap.representation(using: .png, properties: [:]) else { exit(1) }

let iconsetDir = "/tmp/HiveIcon.iconset"
try? FileManager.default.removeItem(atPath: iconsetDir)
try! FileManager.default.createDirectory(atPath: iconsetDir, withIntermediateDirectories: true)

// Generate all sizes
for (name, sz) in [
    ("icon_16x16", 16), ("icon_16x16@2x", 32),
    ("icon_32x32", 32), ("icon_32x32@2x", 64),
    ("icon_128x128", 128), ("icon_128x128@2x", 256),
    ("icon_256x256", 256), ("icon_256x256@2x", 512),
    ("icon_512x512", 512), ("icon_512x512@2x", 1024),
] as [(String, Int)] {
    let resized = NSImage(size: NSSize(width: sz, height: sz))
    resized.lockFocus()
    image.draw(in: NSRect(x: 0, y: 0, width: sz, height: sz))
    resized.unlockFocus()
    guard let t = resized.tiffRepresentation,
          let b = NSBitmapImageRep(data: t),
          let p = b.representation(using: .png, properties: [:]) else { continue }
    try! p.write(to: URL(fileURLWithPath: "\(iconsetDir)/\(name).png"))
}

print("Iconset created at \(iconsetDir)")
ICONEOF

swift /tmp/hive_icon_gen.swift
iconutil -c icns /tmp/HiveIcon.iconset -o "$RESOURCES/AppIcon.icns"

echo "Hive.app created at $APP_DIR"
echo "Run with: open $APP_DIR"
