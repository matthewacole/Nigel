#!/usr/bin/env swift
import AppKit

// ============================================================
// Nigel App Icon Generator
// Creates a 1024x1024 ICNS icon with purple "N" tile design
// ============================================================

print("Generating Nigel app icon...")

let outputDir = "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac/ScrabbleMac/Resources"
try? FileManager.default.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

// Create iconset directory
let iconsetDir = "\(outputDir)/AppIcon.iconset"
try? FileManager.default.removeItem(atPath: iconsetDir)
try? FileManager.default.createDirectory(atPath: iconsetDir, withIntermediateDirectories: true)

// Icon sizes to generate
let iconSizes: [(size: Int, name: String)] = [
    (16, "icon_16x16.png"),
    (32, "icon_32x32.png"),
    (64, "icon_64x64.png"),
    (128, "icon_128x128.png"),
    (256, "icon_256x256.png"),
    (512, "icon_512x512.png"),
    (1024, "icon_1024x1024.png")
]

func createIcon(size: Int) -> NSImage {
    let rect = NSRect(x: 0, y: 0, width: size, height: size)
    let image = NSImage(size: rect.size)
    
    image.lockFocus()
    
    // Tile dimensions (with padding)
    let padding = CGFloat(size) * 0.04
    let tileRect = NSInsetRect(rect, padding, padding)
    let cornerRadius = CGFloat(size) * 0.12
    
    // Draw tile background (cream color)
    let tilePath = NSBezierPath(roundedRect: tileRect, xRadius: cornerRadius, yRadius: cornerRadius)
    NSColor(red: 1.0, green: 1.0, blue: 0.97, alpha: 1.0).setFill()
    tilePath.fill()
    
    // Draw subtle inner shadow
    let innerPath = NSBezierPath(roundedRect: NSInsetRect(tileRect, 2, 2), xRadius: cornerRadius - 2, yRadius: cornerRadius - 2)
    let gradient = NSGradient(starting: NSColor(white: 0.0, alpha: 0.0), ending: NSColor(white: 0.0, alpha: 0.08))
    gradient?.draw(in: innerPath, angle: 90)
    
    // Draw "N" letter
    let fontSize = CGFloat(size) * 0.52
    let font = NSFont.boldSystemFont(ofSize: fontSize)
    let letter = "N" as NSString
    let letterAttrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: NSColor(red: 0.15, green: 0.15, blue: 0.17, alpha: 1.0)
    ]
    let letterSize = letter.size(withAttributes: letterAttrs)
    let letterPoint = NSPoint(
        x: (rect.width - letterSize.width) / 2,
        y: (rect.height - letterSize.height) / 2 + fontSize * 0.1
    )
    letter.draw(at: letterPoint, withAttributes: letterAttrs)
    
    // Draw score "1" in bottom-right corner
    let scoreFontSize = CGFloat(size) * 0.14
    let scoreFont = NSFont.boldSystemFont(ofSize: scoreFontSize)
    let score = "1" as NSString
    let scoreAttrs: [NSAttributedString.Key: Any] = [
        .font: scoreFont,
        .foregroundColor: NSColor(red: 0.15, green: 0.15, blue: 0.17, alpha: 0.7)
    ]
    let scoreSize = score.size(withAttributes: scoreAttrs)
    let scorePoint = NSPoint(
        x: rect.width - scoreSize.width - padding * 1.5,
        y: padding * 1.5 + scoreFontSize * 0.2
    )
    score.draw(at: scorePoint, withAttributes: scoreAttrs)
    
    // Draw subtle purple glow/border
    let borderPath = NSBezierPath(roundedRect: tileRect, xRadius: cornerRadius, yRadius: cornerRadius)
    borderPath.lineWidth = CGFloat(size) * 0.008
    NSColor(red: 0.53, green: 0.37, blue: 0.97, alpha: 0.3).setStroke()
    borderPath.stroke()
    
    image.unlockFocus()
    
    return image
}

// Generate all icon sizes
for iconSpec in iconSizes {
    let icon = createIcon(size: iconSpec.size)
    
    // Convert to PNG
    if let tiffData = icon.tiffRepresentation,
       let bitmap = NSBitmapImageRep(data: tiffData),
       let pngData = bitmap.representation(using: .png, properties: [:]) {
        
        let filePath = "\(iconsetDir)/\(iconSpec.name)"
        try? pngData.write(to: URL(fileURLWithPath: filePath))
        print("  ✓ Created \(iconSpec.name)")
    }
}

// Create ICNS from iconset using iconutil
let iconutilProcess = Process()
iconutilProcess.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutilProcess.arguments = ["-c", "icns", iconsetDir, "-o", "\(outputDir)/AppIcon.icns"]

do {
    try iconutilProcess.run()
    iconutilProcess.waitUntilExit()
    print("  ✓ Created AppIcon.icns")
    print("\n✅ Icon generation complete!")
    print("   ICNS: \(outputDir)/AppIcon.icns")
    print("   Iconset: \(iconsetDir)/")
} catch {
    print("❌ Failed to create ICNS: \(error)")
}
