// Renders the 1024 px app icon: swift tools/make-icon.swift Quaystone/Assets.xcassets/AppIcon.appiconset/AppIcon.png
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
let side = 1024
let context = CGContext(
    data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
)!

func color(_ hex: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

// Same artwork as the Android launcher icon, in its 108 unit viewport (y down).
let unit = CGFloat(side) / 108
context.translateBy(x: 0, y: CGFloat(side))
context.scaleBy(x: unit, y: -unit)

context.setFillColor(color(0x0B2545))
context.fill(CGRect(x: 0, y: 0, width: 108, height: 108))
context.setFillColor(color(0x102F57))
context.move(to: CGPoint(x: 0, y: 108))
context.addLine(to: CGPoint(x: 108, y: 0))
context.addLine(to: CGPoint(x: 108, y: 108))
context.closePath()
context.fillPath()

// Enlarge the glyph around the middle of its artwork so it fills a square icon.
let zoom: CGFloat = 1.5
context.translateBy(x: 54, y: 54)
context.scaleBy(x: zoom, y: zoom)
context.translateBy(x: -54.5, y: -57)

context.setLineCap(.round)
context.setStrokeColor(color(0x14B8C6))
context.setLineWidth(7)
context.strokeEllipse(in: CGRect(x: 37, y: 35, width: 34, height: 34))

context.setStrokeColor(color(0xFFFFFF))
context.move(to: CGPoint(x: 60, y: 58))
context.addLine(to: CGPoint(x: 73, y: 71))
context.strokePath()

context.setStrokeColor(color(0x14B8C6))
context.setLineWidth(3)
context.move(to: CGPoint(x: 32, y: 80))
context.addCurve(to: CGPoint(x: 47, y: 80), control1: CGPoint(x: 37, y: 76), control2: CGPoint(x: 42, y: 76))
context.addCurve(to: CGPoint(x: 62, y: 80), control1: CGPoint(x: 52, y: 84), control2: CGPoint(x: 57, y: 84))
context.addCurve(to: CGPoint(x: 77, y: 80), control1: CGPoint(x: 67, y: 76), control2: CGPoint(x: 72, y: 76))
context.strokePath()

let destination = CGImageDestinationCreateWithURL(URL(fileURLWithPath: output) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(destination, context.makeImage()!, nil)
CGImageDestinationFinalize(destination)
