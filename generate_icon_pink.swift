// Takes a square cartoon image with a white background and renders it onto
// a pink canvas — by flood-filling the white edges to transparent first, so
// internal whites (eye highlights, etc.) are preserved.
import AppKit
import CoreGraphics

guard CommandLine.arguments.count >= 3 else {
    print("usage: swift generate_icon_pink.swift <input> <output>")
    exit(1)
}
let inputPath  = CommandLine.arguments[1]
let outputPath = CommandLine.arguments[2]

// Theme blush (light) — #F5C9D6
let bgR: Double = 245.0/255.0
let bgG: Double = 201.0/255.0
let bgB: Double = 214.0/255.0

guard let src = NSImage(contentsOfFile: inputPath),
      let cgSrc = src.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    print("Failed to load \(inputPath)"); exit(1)
}

let size = 1024
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let bytesPerRow = size * 4
let bufSize = size * size * 4

// 1. Draw the source scaled to 1024×1024 RGBA
let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufSize)
defer { buffer.deallocate() }
buffer.initialize(repeating: 0, count: bufSize)

guard let drawCtx = CGContext(
    data: buffer, width: size, height: size,
    bitsPerComponent: 8, bytesPerRow: bytesPerRow,
    space: cs,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { exit(1) }
drawCtx.interpolationQuality = .high
drawCtx.draw(cgSrc, in: CGRect(x: 0, y: 0, width: size, height: size))

// 2. Flood-fill white from the edges → alpha 0
//    Threshold: 235+ on all 3 channels counts as "white background".
@inline(__always) func idx(_ x: Int, _ y: Int) -> Int { (y * size + x) * 4 }
@inline(__always) func isWhite(_ i: Int) -> Bool {
    buffer[i] > 235 && buffer[i + 1] > 235 && buffer[i + 2] > 235
}

var stack: [Int] = []
stack.reserveCapacity(4 * size)
for x in 0..<size {
    stack.append(idx(x, 0))
    stack.append(idx(x, size - 1))
}
for y in 0..<size {
    stack.append(idx(0, y))
    stack.append(idx(size - 1, y))
}

while !stack.isEmpty {
    let i = stack.removeLast()
    if buffer[i + 3] == 0 { continue }    // already keyed
    if !isWhite(i) { continue }
    buffer[i + 3] = 0                     // make transparent

    let pixelIdx = i / 4
    let y = pixelIdx / size
    let x = pixelIdx % size
    if x > 0          { stack.append(idx(x - 1, y)) }
    if x < size - 1   { stack.append(idx(x + 1, y)) }
    if y > 0          { stack.append(idx(x, y - 1)) }
    if y < size - 1   { stack.append(idx(x, y + 1)) }
}

// 3. Composite onto a pink canvas with alpha blending
let pinkR = UInt8(bgR * 255)
let pinkG = UInt8(bgG * 255)
let pinkB = UInt8(bgB * 255)

for i in stride(from: 0, to: bufSize, by: 4) {
    let a = Double(buffer[i + 3]) / 255.0
    if a < 1.0 {
        let r = Double(buffer[i]) / 255.0
        let g = Double(buffer[i + 1]) / 255.0
        let b = Double(buffer[i + 2]) / 255.0
        let nr = r * a + bgR * (1 - a)
        let ng = g * a + bgG * (1 - a)
        let nb = b * a + bgB * (1 - a)
        buffer[i]     = UInt8(nr * 255)
        buffer[i + 1] = UInt8(ng * 255)
        buffer[i + 2] = UInt8(nb * 255)
        buffer[i + 3] = 255
    }
}

// 4. Encode and save
guard let img = drawCtx.makeImage() else { exit(1) }
let bmp = NSBitmapImageRep(cgImage: img)
guard let png = bmp.representation(using: .png, properties: [:]) else { exit(1) }
try png.write(to: URL(fileURLWithPath: outputPath))
print("Wrote \(outputPath) — pink background applied with chroma key.")
