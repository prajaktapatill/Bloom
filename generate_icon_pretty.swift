// Renders a polished icon:
//  • Flood-fills the source image's white background → transparent
//  • Crops to the character's bounding box so she fills the icon
//  • Pink → lavender gradient background (Bloom palette)
//  • Subtle white radial glow behind the character
//  • Soft drop shadow under the character for depth
import AppKit
import CoreGraphics

guard CommandLine.arguments.count >= 3 else {
    print("usage: swift generate_icon_pretty.swift <input> <output>")
    exit(1)
}
let inputPath  = CommandLine.arguments[1]
let outputPath = CommandLine.arguments[2]

guard let nsImg = NSImage(contentsOfFile: inputPath),
      let cgSrc = nsImg.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    print("Failed to load \(inputPath)"); exit(1)
}

let cs = CGColorSpace(name: CGColorSpace.sRGB)!

// ─── 1. Draw source into RGBA buffer ──────────────────────────────────────────
let sw = cgSrc.width, sh = cgSrc.height
let srcBuf = UnsafeMutablePointer<UInt8>.allocate(capacity: sw * sh * 4)
defer { srcBuf.deallocate() }
srcBuf.initialize(repeating: 0, count: sw * sh * 4)

guard let srcCtx = CGContext(
    data: srcBuf, width: sw, height: sh,
    bitsPerComponent: 8, bytesPerRow: sw * 4,
    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { exit(1) }
srcCtx.draw(cgSrc, in: CGRect(x: 0, y: 0, width: sw, height: sh))

// ─── 2. Flood-fill the white background → alpha 0 ────────────────────────────
@inline(__always) func sidx(_ x: Int, _ y: Int) -> Int { (y * sw + x) * 4 }
var stack: [Int] = []
for x in 0..<sw { stack.append(sidx(x, 0)); stack.append(sidx(x, sh - 1)) }
for y in 0..<sh { stack.append(sidx(0, y)); stack.append(sidx(sw - 1, y)) }
while !stack.isEmpty {
    let i = stack.removeLast()
    if srcBuf[i + 3] == 0 { continue }
    // Aggressive threshold so JPG-compressed anti-aliased edges around the
    // character also get caught — leaves clean alpha boundaries.
    if !(srcBuf[i] > 215 && srcBuf[i + 1] > 215 && srcBuf[i + 2] > 215) { continue }
    srcBuf[i + 3] = 0
    let p = i / 4
    let y = p / sw, x = p % sw
    if x > 0       { stack.append(sidx(x - 1, y)) }
    if x < sw - 1  { stack.append(sidx(x + 1, y)) }
    if y > 0       { stack.append(sidx(x, y - 1)) }
    if y < sh - 1  { stack.append(sidx(x, y + 1)) }
}

// ─── 3. Find the character's bounding box ────────────────────────────────────
var minX = sw, maxX = 0, minY = sh, maxY = 0
for y in 0..<sh {
    for x in 0..<sw where srcBuf[sidx(x, y) + 3] > 0 {
        if x < minX { minX = x }
        if x > maxX { maxX = x }
        if y < minY { minY = y }
        if y > maxY { maxY = y }
    }
}
let bboxW = maxX - minX + 1
let bboxH = maxY - minY + 1
print("Character bbox: \(bboxW) × \(bboxH)  (origin \(minX),\(minY))")

guard let keyedImg = srcCtx.makeImage() else { exit(1) }
guard let cropped = keyedImg.cropping(to: CGRect(
    x: minX, y: minY, width: bboxW, height: bboxH
)) else { exit(1) }

// ─── 4. Render the polished final canvas ─────────────────────────────────────
let outSize = 1024
guard let outCtx = CGContext(
    data: nil, width: outSize, height: outSize,
    bitsPerComponent: 8, bytesPerRow: 0,
    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { exit(1) }

// 4a. Gradient: misty rose → blush → soft lavender (top-left → bottom-right)
let bgColors = [
    CGColor(red: 1.00, green: 0.91, blue: 0.93, alpha: 1),  // #FFE9EE misty rose
    CGColor(red: 0.96, green: 0.79, blue: 0.84, alpha: 1),  // #F5C9D6 blush
    CGColor(red: 0.83, green: 0.71, blue: 0.89, alpha: 1),  // #D4B5E0 soft lavender
] as CFArray
let grad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.5, 1.0])!
outCtx.drawLinearGradient(grad,
    start: CGPoint(x: 0, y: outSize),         // top-left
    end:   CGPoint(x: outSize, y: 0),         // bottom-right
    options: [])

// 4b. Vignette — corners darker by a touch so focus stays on the character.
let vignette = [
    CGColor(red: 0, green: 0, blue: 0, alpha: 0.0),
    CGColor(red: 0.4, green: 0.25, blue: 0.4, alpha: 0.12),
] as CFArray
let vGrad = CGGradient(colorsSpace: cs, colors: vignette, locations: [0.4, 1.0])!
outCtx.drawRadialGradient(vGrad,
    startCenter: CGPoint(x: outSize/2, y: outSize/2), startRadius: 0,
    endCenter:   CGPoint(x: outSize/2, y: outSize/2), endRadius:   720,
    options: [])

// 4c. Soft alpha-aware drop shadow under the character for depth
outCtx.setShadow(
    offset: CGSize(width: 0, height: -8),
    blur: 16,
    color: CGColor(red: 0.2, green: 0.1, blue: 0.2, alpha: 0.22)
)

// 4d. Scale & center the character so she fills ~92% of the icon
let target = Double(outSize) * 0.92
let scale  = target / Double(max(bboxW, bboxH))
let drawW  = Double(bboxW) * scale
let drawH  = Double(bboxH) * scale
let drawX  = (Double(outSize) - drawW) / 2
let drawY  = (Double(outSize) - drawH) / 2
outCtx.draw(cropped, in: CGRect(x: drawX, y: drawY, width: drawW, height: drawH))

// ─── 5. Save ─────────────────────────────────────────────────────────────────
guard let outImg = outCtx.makeImage() else { exit(1) }
let bmp = NSBitmapImageRep(cgImage: outImg)
guard let png = bmp.representation(using: .png, properties: [:]) else { exit(1) }
try png.write(to: URL(fileURLWithPath: outputPath))
print("Wrote pretty icon → \(outputPath)")
