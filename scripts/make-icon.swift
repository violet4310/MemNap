#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

// Generates a crisp multi-resolution macOS AppIcon.icns for MemNap using CoreGraphics + iconutil.
guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: make-icon.swift <output-icns-path>\n", stderr)
    exit(2)
}

let outputICNS = URL(fileURLWithPath: CommandLine.arguments[1])
let tmpDir = FileManager.default.temporaryDirectory
    .appendingPathComponent("memnap-icon-\(UUID().uuidString).iconset", isDirectory: true)
try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: tmpDir) }

func renderIcon(pixelSize: Int) -> Data? {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else { return nil }

    guard let ctx = NSGraphicsContext(bitmapImageRep: rep)?.cgContext else { return nil }
    let s = CGFloat(pixelSize)
    let cs = CGColorSpaceCreateDeviceRGB()

    // macOS Big Sur+ icon grid inset (~10% padding)
    let inset = s * 0.085
    let rect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let radius = rect.width * 0.225
    let squircle = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)

    // Drop shadow behind icon tile
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.015), blur: s * 0.035, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.38))
    ctx.addPath(squircle)
    ctx.setFillColor(CGColor(red: 0.05, green: 0.06, blue: 0.13, alpha: 1))
    ctx.fillPath()
    ctx.restoreGState()

    // Clip to squircle
    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.clip()

    // 1) Deep cosmic obsidian gradient
    if let bg = CGGradient(
        colorsSpace: cs,
        colors: [
            CGColor(red: 0.05, green: 0.065, blue: 0.145, alpha: 1),
            CGColor(red: 0.095, green: 0.105, blue: 0.23, alpha: 1),
            CGColor(red: 0.04, green: 0.055, blue: 0.12, alpha: 1),
        ] as CFArray,
        locations: [0.0, 0.55, 1.0]
    ) {
        ctx.drawLinearGradient(bg, start: CGPoint(x: rect.minX, y: rect.maxY), end: CGPoint(x: rect.maxX, y: rect.minY), options: [])
    }

    // 2) Dual aurora radial glows (cyan top-left, neon violet bottom-right)
    if let cyanGlow = CGGradient(
        colorsSpace: cs,
        colors: [
            CGColor(red: 0.13, green: 0.84, blue: 0.96, alpha: 0.52),
            CGColor(red: 0.13, green: 0.84, blue: 0.96, alpha: 0.0),
        ] as CFArray,
        locations: [0, 1]
    ) {
        ctx.drawRadialGradient(
            cyanGlow,
            startCenter: CGPoint(x: rect.minX + rect.width * 0.24, y: rect.maxY - rect.height * 0.22),
            startRadius: 0,
            endCenter: CGPoint(x: rect.minX + rect.width * 0.24, y: rect.maxY - rect.height * 0.22),
            endRadius: rect.width * 0.62,
            options: []
        )
    }

    if let violetGlow = CGGradient(
        colorsSpace: cs,
        colors: [
            CGColor(red: 0.66, green: 0.34, blue: 0.99, alpha: 0.55),
            CGColor(red: 0.94, green: 0.30, blue: 0.68, alpha: 0.16),
            CGColor(red: 0.66, green: 0.34, blue: 0.99, alpha: 0.0),
        ] as CFArray,
        locations: [0, 0.5, 1]
    ) {
        ctx.drawRadialGradient(
            violetGlow,
            startCenter: CGPoint(x: rect.maxX - rect.width * 0.22, y: rect.minY + rect.height * 0.24),
            startRadius: 0,
            endCenter: CGPoint(x: rect.maxX - rect.width * 0.22, y: rect.minY + rect.height * 0.24),
            endRadius: rect.width * 0.64,
            options: []
        )
    }

    let cx = rect.midX
    let cy = rect.midY

    // 3) Outer telemetry ring track
    let ringR = rect.width * 0.31
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.14))
    ctx.setLineWidth(rect.width * 0.068)
    ctx.addArc(center: CGPoint(x: cx, y: cy), radius: ringR, startAngle: 0, endAngle: .pi * 2, clockwise: false)
    ctx.strokePath()

    // 4) Luminous glowing 270-degree progress arc
    ctx.saveGState()
    let arcPath = CGMutablePath()
    arcPath.addArc(center: CGPoint(x: cx, y: cy), radius: ringR, startAngle: .pi * 0.5, endAngle: -.pi * 1.05, clockwise: true)
    let stroked = arcPath.copy(strokingWithWidth: rect.width * 0.072, lineCap: .round, lineJoin: .round, miterLimit: 2)
    ctx.setShadow(offset: .zero, blur: rect.width * 0.05, color: CGColor(red: 0.22, green: 0.84, blue: 1.0, alpha: 0.65))
    ctx.addPath(stroked)
    ctx.clip()
    if let arcGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            CGColor(red: 0.16, green: 0.92, blue: 0.98, alpha: 1),
            CGColor(red: 0.52, green: 0.44, blue: 1.00, alpha: 1),
            CGColor(red: 0.96, green: 0.38, blue: 0.76, alpha: 1),
        ] as CFArray,
        locations: [0, 0.55, 1]
    ) {
        ctx.drawLinearGradient(
            arcGrad,
            start: CGPoint(x: cx - ringR, y: cy + ringR),
            end: CGPoint(x: cx + ringR, y: cy - ringR),
            options: []
        )
    }
    ctx.restoreGState()

    // 5) Center crisp geometric crescent-moon (via transparency layer + destinationOut for mathematically clean horns)
    let moonR = rect.width * 0.165
    let moonCenter = CGPoint(x: cx - rect.width * 0.01, y: cy)
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: rect.width * 0.04, color: CGColor(red: 0.55, green: 0.90, blue: 1.0, alpha: 0.72))
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    ctx.setFillColor(CGColor(red: 0.96, green: 0.985, blue: 1.0, alpha: 0.98))
    ctx.addArc(center: moonCenter, radius: moonR, startAngle: 0, endAngle: .pi * 2, clockwise: false)
    ctx.fillPath()
    ctx.setBlendMode(.destinationOut)
    ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
    let cutCenter = CGPoint(x: moonCenter.x + moonR * 0.52, y: moonCenter.y + moonR * 0.24)
    ctx.addArc(center: cutCenter, radius: moonR * 0.82, startAngle: 0, endAngle: .pi * 2, clockwise: false)
    ctx.fillPath()
    ctx.endTransparencyLayer()
    ctx.restoreGState()

    // Tiny floating 4-point sparkle star beside crescent
    let starCenter = CGPoint(x: cx + moonR * 0.58, y: cy + moonR * 0.46)
    let sr = rect.width * 0.042
    let star = CGMutablePath()
    star.move(to: CGPoint(x: starCenter.x, y: starCenter.y + sr))
    star.addQuadCurve(to: CGPoint(x: starCenter.x + sr, y: starCenter.y), control: starCenter)
    star.addQuadCurve(to: CGPoint(x: starCenter.x, y: starCenter.y - sr), control: starCenter)
    star.addQuadCurve(to: CGPoint(x: starCenter.x - sr, y: starCenter.y), control: starCenter)
    star.addQuadCurve(to: CGPoint(x: starCenter.x, y: starCenter.y + sr), control: starCenter)
    star.closeSubpath()
    ctx.addPath(star)
    ctx.setFillColor(CGColor(red: 0.42, green: 0.95, blue: 1.0, alpha: 0.98))
    ctx.fillPath()

    // 6) Crisp inner glossy hairline border
    ctx.addPath(squircle)
    ctx.setStrokeColor(CGColor(red: 0.62, green: 0.88, blue: 1.0, alpha: 0.32))
    ctx.setLineWidth(max(1.5, rect.width * 0.012))
    ctx.strokePath()

    ctx.restoreGState()
    return rep.representation(using: .png, properties: [:])
}

let sizes: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

for (name, px) in sizes {
    guard let png = renderIcon(pixelSize: px) else {
        fputs("Failed to render \(name)\n", stderr)
        exit(1)
    }
    try png.write(to: tmpDir.appendingPathComponent(name))
}

let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
proc.arguments = ["-c", "icns", tmpDir.path, "-o", outputICNS.path]
try proc.run()
proc.waitUntilExit()
if proc.terminationStatus != 0 {
    fputs("iconutil failed with status \(proc.terminationStatus)\n", stderr)
    exit(proc.terminationStatus)
}
print("Generated \(outputICNS.path)")
