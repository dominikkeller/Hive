import SwiftUI
import AppKit
import Carbon

@main
struct HiveApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
        .windowStyle(.automatic)
        .defaultSize(width: 1100, height: 700)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        NSApp.applicationIconImage = AppIcon.generate()
        HiveNotifications.requestPermission()
        registerGlobalHotkey()
    }

    private func registerGlobalHotkey() {
        // Cmd+Shift+H to bring Hive to front
        var hotKeyRef: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: OSType(0x48495645), id: 1) // "HIVE"

        // kVK_ANSI_H = 0x04, cmdKey + shiftKey
        RegisterEventHotKey(
            UInt32(kVK_ANSI_H),
            UInt32(cmdKey | shiftKey),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ -> OSStatus in
            DispatchQueue.main.async {
                NSApp.activate(ignoringOtherApps: true)
                NSApp.windows.first?.makeKeyAndOrderFront(nil)
            }
            return noErr
        }, 1, &eventType, nil, nil)
    }
}

enum AppIcon {
    static func generate() -> NSImage {
        let size: CGFloat = 512
        let image = NSImage(size: NSSize(width: size, height: size))
        image.lockFocus()

        guard let context = NSGraphicsContext.current?.cgContext else {
            image.unlockFocus()
            return image
        }

        // macOS icon inset (~18% padding so it matches other dock icons)
        let inset: CGFloat = size * 0.08
        let iconSize = size - inset * 2
        let iconRect = CGRect(x: inset, y: inset, width: iconSize, height: iconSize)
        let cornerRadius: CGFloat = iconSize * 0.22
        let bgPath = CGPath(roundedRect: iconRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

        // Dark background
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

        // 3-cell honeycomb row, tightly packed
        let center = CGPoint(x: size / 2, y: size / 2)
        let cellRadius: CGFloat = iconSize * 0.16
        let cellSpacing = cellRadius * 2 + cellRadius * 0.08
        let rowHeight = cellSpacing * sin(.pi / 3)

        // Top cell, bottom-left, bottom-right — tight triangle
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
        return image
    }

    static func hexPath(center: CGPoint, radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        for i in 0..<6 {
            let angle = CGFloat(Double.pi / 3.0 * Double(i)) - CGFloat(Double.pi / 6.0)
            let point = CGPoint(
                x: center.x + radius * cos(angle),
                y: center.y + radius * sin(angle)
            )
            if i == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }
}
