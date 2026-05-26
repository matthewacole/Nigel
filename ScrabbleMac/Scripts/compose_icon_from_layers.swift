#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

// ============================================================
// Nigel Icon Composer - Layer Composition Script
// Composes icon from Apple Icon Composer .icon package
// ============================================================

print("🎨 Composing Nigel icon from layers...")

let iconPackagePath = "/Users/matthewcole/Documents/Nigel_Icon.icon"
let outputDir = "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac/ScrabbleMac/Resources"
let iconsetDir = "\(outputDir)/AppIcon.iconset"

// Create output directories
try? FileManager.default.removeItem(atPath: outputDir)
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

// Load layer images from .icon package
let assetsPath = "\(iconPackagePath)/Assets"
guard let nLetterImage = NSImage(contentsOfFile: "\(assetsPath)/1_N.png"),
      let scoreImage = NSImage(contentsOfFile: "\(assetsPath)/2_1.png"),
      let textureImage = NSImage(contentsOfFile: "\(assetsPath)/Image.png") else {
    print("❌ Failed to load layer images from \(assetsPath)")
    exit(1)
}

print("✅ Loaded layer images:")
print("   1_N.png: \(nLetterImage.size)")
print("   2_1.png: \(scoreImage.size)")
print("   Image.png: \(textureImage.size)")

// Display P3 colors from icon.json (extended-srgb converted)
let gradientPink = NSColor(displayP3Red: 0.796, green: 0.188, blue: 0.878, alpha: 1.0)
let gradientBlue = NSColor(displayP3Red: 0.0, green: 0.533, blue: 1.0, alpha: 1.0)

// Use light mode glass effect by default (simpler, no app context needed)
let glassOpacity: CGFloat = 0.15

print("✅ Glass opacity: \(glassOpacity)")

func createComposedIcon(size: Int) -> NSImage {
    let rect = NSRect(x: 0, y: 0, width: size, height: size)
    let image = NSImage(size: rect.size)
    
    image.lockFocus()
    
    // Base canvas (transparent)
    let basePath = NSBezierPath(rect: rect)
    basePath.addClip()
    
    // Scale factor for this icon size (base layer is 1024×1024)
    let baseScale = CGFloat(size) / 1024.0
    
    // Layer 1: N Letter (1_N.png) at center, scale 2.0×
    let nScale = 2.0 * baseScale
    let nSize = NSSize(
        width: nLetterImage.size.width * nScale,
        height: nLetterImage.size.height * nScale
    )
    let nPoint = NSPoint(
        x: (rect.width - nSize.width) / 2,
        y: (rect.height - nSize.height) / 2
    )
    nLetterImage.draw(in: NSRect(origin: nPoint, size: nSize), from: .zero, operation: .sourceOver, fraction: 1.0)
    
    // Layer 2: Score "1" (2_1.png) at offset, scale 2.0×
    let scoreScale = 2.0 * baseScale
    let scoreSize = NSSize(
        width: scoreImage.size.width * scoreScale,
        height: scoreImage.size.height * scoreScale
    )
    let scoreOffset = NSPoint(x: 214.5 * baseScale, y: 220.5 * baseScale)
    let scorePoint = NSPoint(
        x: (rect.width - scoreSize.width) / 2 + scoreOffset.x,
        y: (rect.height - scoreSize.height) / 2 + scoreOffset.y
    )
    
    scoreImage.draw(in: NSRect(origin: scorePoint, size: scoreSize), from: .zero, operation: .sourceOver, fraction: 1.0)
    
    // Glass overlay
    let glassPath = NSBezierPath(rect: NSRect(origin: scorePoint, size: scoreSize))
    let glassGradient = NSGradient(starting: NSColor(white: 1.0, alpha: glassOpacity * 0.5), ending: NSColor(white: 1.0, alpha: glassOpacity * 0.2))
    glassGradient?.draw(in: glassPath, angle: 135)
    
    // Layer 3: Linear Gradient Overlay (pink → blue, top-to-bottom)
    let gradientStart = NSPoint(x: rect.width * 0.5, y: rect.height)
    let gradientEnd = NSPoint(x: rect.width * 0.5, y: rect.height * 0.3)
    let gradient = NSGradient(starting: gradientPink, ending: gradientBlue)
    gradient?.draw(from: gradientStart, to: gradientEnd, options: [])
    
    // Layer 4: Texture Overlay (Image.png) at scale 1.8×, opacity 0.1, blend mode screen
    let textureScale = 1.8 * baseScale
    let textureSize = NSSize(
        width: textureImage.size.width * textureScale,
        height: textureImage.size.height * textureScale
    )
    let texturePoint = NSPoint(
        x: (rect.width - textureSize.width) / 2,
        y: (rect.height - textureSize.height) / 2
    )
    
    NSGraphicsContext.current?.compositingOperation = .screen
    textureImage.draw(in: NSRect(origin: texturePoint, size: textureSize), from: .zero, operation: .sourceOver, fraction: 0.1)
    NSGraphicsContext.current?.compositingOperation = .sourceOver
    
    // Layer 5: Specular Highlight (subtle white glow at top)
    let specularRect = NSRect(
        x: rect.width * 0.1,
        y: rect.height * 0.6,
        width: rect.width * 0.8,
        height: rect.height * 0.3
    )
    let specularGradient = NSGradient(starting: NSColor(white: 1.0, alpha: 0.15), ending: NSColor(white: 1.0, alpha: 0.0))
    let specularPath = NSBezierPath(ovalIn: specularRect)
    specularGradient?.draw(in: specularPath, angle: 90)
    
    image.unlockFocus()
    
    return image
}

// Generate all icon sizes
print("\n📐 Generating icon sizes...")
for iconSpec in iconSizes {
    let icon = createComposedIcon(size: iconSpec.size)
    
    if let tiffData = icon.tiffRepresentation,
       let bitmap = NSBitmapImageRep(data: tiffData),
       let pngData = bitmap.representation(using: .png, properties: [.compressionFactor: 0.9]) {
        
        let filePath = "\(iconsetDir)/\(iconSpec.name)"
        try? pngData.write(to: URL(fileURLWithPath: filePath))
        print("   ✓ \(iconSpec.name)")
    } else {
        print("   ❌ Failed to create \(iconSpec.name)")
    }
}

// Create ICNS from iconset using iconutil
print("\n🔧 Creating ICNS file...")
let iconutilProcess = Process()
iconutilProcess.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutilProcess.arguments = ["-c", "icns", iconsetDir, "-o", "\(outputDir)/AppIcon.icns"]

do {
    try iconutilProcess.run()
    iconutilProcess.waitUntilExit()
    
    if iconutilProcess.terminationStatus == 0 {
        print("   ✓ AppIcon.icns created successfully")
        print("\n✅ Icon composition complete!")
        print("   ICNS: \(outputDir)/AppIcon.icns")
        print("   Iconset: \(iconsetDir)/")
    } else {
        print("   ❌ iconutil failed with code \(iconutilProcess.terminationStatus)")
        exit(1)
    }
} catch {
    print("   ❌ Failed to create ICNS: \(error)")
    exit(1)
}
