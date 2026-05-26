#!/usr/bin/env swift
import AppKit
import CoreGraphics
import CoreImage
import UniformTypeIdentifiers

// MARK: - Gradient Color Definitions

let aiBlue = CGColor(red: 0.2, green: 0.5, blue: 1.0, alpha: 1.0)
let aiPurple = CGColor(red: 0.6, green: 0.2, blue: 0.9, alpha: 1.0)
let aiPink = CGColor(red: 1.0, green: 0.2, blue: 0.6, alpha: 1.0)

// MARK: - Export Functions

func createStaticGradient(size: CGFloat) -> CGImage {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let context = CGContext(
        data: nil,
        width: Int(size),
        height: Int(size),
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    
    let center = CGPoint(x: size/2, y: size/2)
    let radius = size/2
    
    // Draw multiple offset gradients for smooth color distribution
    for i in 0..<30 {
        let angle = (Double(i) / 30.0) * .pi * 2.0
        let offset = CGPoint(
            x: center.x + cos(angle) * 30,
            y: center.y + sin(angle) * 30
        )
        
        let colors = [aiBlue, aiPurple, aiPink, aiBlue]
        let locations: [CGFloat] = [0.0, 0.33, 0.67, 1.0]
        
        guard let gradient = CGGradient(colorsSpace: colorSpace, colors: colors as CFArray, locations: locations) else {
            continue
        }
        
        context.drawRadialGradient(
            gradient,
            startCenter: offset,
            startRadius: 0,
            endCenter: offset,
            endRadius: radius,
            options: []
        )
    }
    
    guard let image = context.makeImage() else {
        fatalError("Failed to create image")
    }
    
    // Apply Gaussian blur using Core Image
    let ciImage = CIImage(cgImage: image)
    let filter = CIFilter(name: "CIGaussianBlur")!
    filter.setValue(ciImage, forKey: kCIInputImageKey)
    filter.setValue(10, forKey: kCIInputRadiusKey)
    
    let ciContext = CIContext(options: nil)
    guard let output = filter.outputImage,
          let result = ciContext.createCGImage(output, from: output.extent) else {
        return image
    }
    
    return result
}

func createRotatingGradient(size: CGFloat) -> CGImage {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let context = CGContext(
        data: nil,
        width: Int(size),
        height: Int(size),
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    
    let center = CGPoint(x: size/2, y: size/2)
    let radius = size/2
    let pi = Double.pi
    
    // Create motion blur by drawing multiple rotated gradients with decreasing opacity
    for i in 0..<20 {
        let rotation = (Double(i) / 20.0) * pi * 2.0
        let opacity = 0.3 - (Double(i) * 0.012)
        
        context.saveGState()
        context.setAlpha(CGFloat(opacity))
        context.translateBy(x: center.x, y: center.y)
        context.rotate(by: CGFloat(rotation))
        context.translateBy(x: -center.x, y: -center.y)
        
        // Draw angular gradient using wedges
        for j in 0..<12 {
            let wedgeAngle = (Double(j) / 12.0) * pi * 2.0
            let wedgeSize = pi / 6.0
            
            let path = CGMutablePath()
            path.move(to: center)
            path.addArc(center: center, radius: radius, startAngle: CGFloat(wedgeAngle), endAngle: CGFloat(wedgeAngle + wedgeSize), clockwise: false)
            path.closeSubpath()
            
            context.addPath(path)
            context.clip()
            
            let color: CGColor
            switch j % 4 {
            case 0: color = aiBlue
            case 1: color = aiPurple
            case 2: color = aiPink
            default: color = aiBlue
            }
            
            context.setFillColor(color)
            context.fillEllipse(in: CGRect(x: 0, y: 0, width: size, height: size))
            
            context.restoreGState()
            context.saveGState()
            context.setAlpha(CGFloat(opacity))
            context.translateBy(x: center.x, y: center.y)
            context.rotate(by: CGFloat(rotation))
            context.translateBy(x: -center.x, y: -center.y)
        }
        
        context.restoreGState()
    }
    
    // Draw main gradient at 90 degrees (sharp, full opacity)
    context.saveGState()
    context.translateBy(x: center.x, y: center.y)
    context.rotate(by: CGFloat.pi / 2.0)
    context.translateBy(x: -center.x, y: -center.y)
    
    for j in 0..<12 {
        let wedgeAngle = (Double(j) / 12.0) * pi * 2.0
        let wedgeSize = pi / 6.0
        
        let path = CGMutablePath()
        path.move(to: center)
        path.addArc(center: center, radius: radius, startAngle: CGFloat(wedgeAngle), endAngle: CGFloat(wedgeAngle + wedgeSize), clockwise: false)
        path.closeSubpath()
        
        context.addPath(path)
        context.clip()
        
        let color: CGColor
        switch j % 4 {
        case 0: color = aiBlue
        case 1: color = aiPurple
        case 2: color = aiPink
        default: color = aiBlue
        }
        
        context.setFillColor(color)
        context.fillEllipse(in: CGRect(x: 0, y: 0, width: size, height: size))
        
        context.restoreGState()
        context.saveGState()
        context.translateBy(x: center.x, y: center.y)
        context.rotate(by: CGFloat.pi / 2.0)
        context.translateBy(x: -center.x, y: -center.y)
    }
    
    context.restoreGState()
    
    guard let image = context.makeImage() else {
        fatalError("Failed to create image")
    }
    
    // Apply Gaussian blur
    let ciImage = CIImage(cgImage: image)
    let filter = CIFilter(name: "CIGaussianBlur")!
    filter.setValue(ciImage, forKey: kCIInputImageKey)
    filter.setValue(8, forKey: kCIInputRadiusKey)
    
    let ciContext = CIContext(options: nil)
    guard let output = filter.outputImage,
          let result = ciContext.createCGImage(output, from: output.extent) else {
        return image
    }
    
    return result
}

func saveImage(_ image: CGImage, to url: URL) {
    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    CGImageDestinationFinalize(destination)
}

// MARK: - Main

print("🎨 SiriGradientView PNG Export")
print("================================")

let desktopURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")

// Export static gradient (2000×2000)
print("📸 Exporting static gradient (2000×2000)...")
let staticImage = createStaticGradient(size: 2000)
let staticURL = desktopURL.appendingPathComponent("siri_gradient_static_2000x2000.png")
saveImage(staticImage, to: staticURL)
print("✅ Static gradient saved to: \(staticURL.path)")

// Export rotating gradient (1500×1500)
print("📸 Exporting rotating gradient with motion blur (1500×1500)...")
let rotatingImage = createRotatingGradient(size: 1500)
let rotatingURL = desktopURL.appendingPathComponent("siri_gradient_rotating_1500x1500.png")
saveImage(rotatingImage, to: rotatingURL)
print("✅ Rotating gradient saved to: \(rotatingURL.path)")

print("\n✅ Export complete! Check your Desktop for both PNG files.")
