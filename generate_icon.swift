import AppKit
import CoreGraphics
import CoreText

let canvasSize: CGFloat = 1024
let size = CGSize(width: canvasSize, height: canvasSize)

guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { exit(1) }
guard let ctx = CGContext(
    data: nil,
    width: Int(size.width),
    height: Int(size.height),
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { exit(1) }

// MARK: - Background — black
ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1.0))
ctx.fill(CGRect(origin: .zero, size: size))

// Top-down coordinates → CG flipped
func cgY(_ topY: CGFloat) -> CGFloat { canvasSize - topY }

// MARK: - Mount circle (dark navy)
let mountCenter = CGPoint(x: canvasSize / 2, y: cgY(150))
let mountRadius: CGFloat = 60
ctx.setFillColor(CGColor(red: 60/255, green: 78/255, blue: 102/255, alpha: 1.0))
ctx.fillEllipse(in: CGRect(
    x: mountCenter.x - mountRadius,
    y: mountCenter.y - mountRadius,
    width: mountRadius * 2,
    height: mountRadius * 2
))

// MARK: - Sign rectangle (red, rounded)
let signTopY: CGFloat = 360
let signBottomY: CGFloat = 880
let signLeftX: CGFloat = 130
let signRightX: CGFloat = 894
let signTopLeft = CGPoint(x: signLeftX, y: cgY(signTopY))
let signTopRight = CGPoint(x: signRightX, y: cgY(signTopY))
let signRect = CGRect(
    x: signLeftX,
    y: cgY(signBottomY),
    width: signRightX - signLeftX,
    height: signBottomY - signTopY
)

// MARK: - Strings (gray) — from mount to top corners
ctx.setStrokeColor(CGColor(red: 130/255, green: 145/255, blue: 165/255, alpha: 1.0))
ctx.setLineWidth(18)
ctx.setLineCap(.round)
ctx.move(to: CGPoint(x: mountCenter.x, y: mountCenter.y - mountRadius + 4))
ctx.addLine(to: signTopLeft)
ctx.strokePath()
ctx.move(to: CGPoint(x: mountCenter.x, y: mountCenter.y - mountRadius + 4))
ctx.addLine(to: signTopRight)
ctx.strokePath()

// MARK: - Red sign with subtle gradient
let signPath = CGPath(roundedRect: signRect, cornerWidth: 28, cornerHeight: 28, transform: nil)
ctx.saveGState()
ctx.addPath(signPath)
ctx.clip()
let redColors = [
    CGColor(red: 220/255, green: 76/255, blue: 70/255, alpha: 1.0),   // top red
    CGColor(red: 198/255, green: 60/255, blue: 56/255, alpha: 1.0),   // bottom red
] as CFArray
let redGradient = CGGradient(colorsSpace: colorSpace, colors: redColors, locations: [0.0, 1.0])!
ctx.drawLinearGradient(
    redGradient,
    start: CGPoint(x: 0, y: signRect.maxY),
    end: CGPoint(x: 0, y: signRect.minY),
    options: []
)
ctx.restoreGState()

// MARK: - "GYM" text — cream / off-white
let textColor = NSColor(calibratedRed: 240/255, green: 232/255, blue: 220/255, alpha: 1.0)
let attributes: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 270, weight: .medium),
    .foregroundColor: textColor,
    .kern: 14,
]
let text = NSAttributedString(string: "GYM", attributes: attributes)
let line = CTLineCreateWithAttributedString(text)
let bounds = CTLineGetBoundsWithOptions(line, [.useOpticalBounds])

let textX = signRect.midX - bounds.width / 2 - bounds.origin.x
let textY = signRect.midY - bounds.height / 2 - bounds.origin.y

ctx.textPosition = CGPoint(x: textX, y: textY)
CTLineDraw(line, ctx)

// MARK: - Save
guard let cgImage = ctx.makeImage() else { exit(1) }
let bitmap = NSBitmapImageRep(cgImage: cgImage)
guard let pngData = bitmap.representation(using: .png, properties: [:]) else { exit(1) }

let outputURL = URL(fileURLWithPath: CommandLine.arguments[1])
try pngData.write(to: outputURL)
print("Icon saved to: \(outputURL.path)")
