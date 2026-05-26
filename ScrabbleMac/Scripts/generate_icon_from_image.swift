#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

// ============================================================
// Nigel Icon Generator - Single Image Source
// Generates iconset from single PNG image
// ============================================================

print("🎨 Generating Nigel icon from source image...")

let sourceImagePath = "/Volumes/SKEPTA/Swift UI Scrabble Game/Assets/Icon/Nigel Icon - Layers/Nigel Icon PSD.png"
let outputDir = "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac/ScrabbleMac/Resources"
let iconsetDir = "\(outputDir)/AppIcon.iconset"

// Verify source image exists
guard FileManager.default.fileExists(atPath: sourceImagePath) else {
    print("❌ Source image not found at: \(sourceImagePath)")
    exit(1)
}

// Load source image
guard let sourceImage = NSImage(contentsOfFile: sourceImagePath) else {
    print("❌ Failed to load source image")
    exit(1)
}

print("✅ Loaded source image: \(sourceImage.size)")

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

func scaleImage(_ image: NSImage, to size: NSSize) -> NSImage {
    let newImage = NSImage(size: size)
    newImage.lockFocus()
    
    // High-quality scaling
    image.draw(
        in: NSRect(origin: .zero, size: size),
        from: NSRect(origin: .zero, size: image.size),
        operation: .sourceOver,
        fraction: 1.0,
        respectFlipped: false,
        hints: [
            .interpolation: NSImageInterpolation.high.rawValue
        ]
    )
    
    newImage.unlockFocus()
    return newImage
}

// Generate all icon sizes
print("\n📐 Generating icon sizes...")
for iconSpec in iconSizes {
    let targetSize = NSSize(width: iconSpec.size, height: iconSpec.size)
    let scaledImage = scaleImage(sourceImage, to: targetSize)
    
    // Convert to PNG
    if let tiffData = scaledImage.tiffRepresentation,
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
        print("\n✅ Icon generation complete!")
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
