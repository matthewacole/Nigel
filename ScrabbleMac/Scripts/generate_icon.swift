import Cocoa

let size: CGFloat = 1024
let margin: CGFloat = size * 0.08
let cornerRadius: CGFloat = size * 0.15
let tileRect = CGRect(x: margin, y: margin, width: size - 2*margin, height: size - 2*margin)

let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect -> Bool in
    guard let ctx = NSGraphicsContext.current?.cgContext else { return false }

    // Shadow
    ctx.setShadow(offset: CGSize(width: 0, height: size * 0.02), blur: size * 0.04, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.25))

    // Tile background
    let tilePath = CGPath(roundedRect: tileRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    ctx.addPath(tilePath)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 0.97, alpha: 1))
    ctx.fillPath()

    // Purple glow border
    ctx.setShadow(offset: .zero, blur: size * 0.06, color: CGColor(red: 135/255, green: 94/255, blue: 247/255, alpha: 0.5))
    ctx.addPath(tilePath)
    ctx.setStrokeColor(CGColor(red: 135/255, green: 94/255, blue: 247/255, alpha: 1))
    ctx.setLineWidth(size * 0.025)
    ctx.strokePath()

    // Letter "N"
    ctx.setShadow(offset: .zero, blur: 0, color: .clear)
    let fontSize = size * 0.55
    let font = CTFontCreateWithName("HelveticaNeue-Bold" as CFString, fontSize, nil)
    let letter = "N" as CFString
    let attrStr = CFAttributedStringCreate(nil, letter, [
        kCTFontAttributeName: font,
        kCTForegroundColorAttributeName: CGColor(red: 0.15, green: 0.15, blue: 0.17, alpha: 1)
    ] as CFDictionary)
    let line = CTLineCreateWithAttributedString(attrStr!)
    let textBounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    let textX = tileRect.midX - textBounds.midX
    let textY = tileRect.midY - textBounds.midY
    ctx.textPosition = CGPoint(x: textX, y: textY)
    CTLineDraw(line, ctx)

    // Score "1"
    let scoreSize = size * 0.2
    let scoreFont = CTFontCreateWithName("HelveticaNeue-Medium" as CFString, scoreSize, nil)
    let scoreStr = "1" as CFString
    let scoreAttr = CFAttributedStringCreate(nil, scoreStr, [
        kCTFontAttributeName: scoreFont,
        kCTForegroundColorAttributeName: CGColor(red: 0.15, green: 0.15, blue: 0.17, alpha: 0.65)
    ] as CFDictionary)
    let scoreLine = CTLineCreateWithAttributedString(scoreAttr!)
    let scoreBounds = CTLineGetBoundsWithOptions(scoreLine, .useGlyphPathBounds)
    let scoreX = tileRect.maxX - scoreBounds.width - size * 0.05
    let scoreY = tileRect.minY + size * 0.03
    ctx.textPosition = CGPoint(x: scoreX, y: scoreY)
    CTLineDraw(scoreLine, ctx)

    return true
}

// Save as PNG
let outputPath = CommandLine.arguments[1]
let rep = NSBitmapImageRep(data: image.tiffRepresentation!)!
let pngData = rep.representation(using: .png, properties: [:])
try! pngData!.write(to: URL(fileURLWithPath: outputPath))
print("Icon saved to \(outputPath)")
