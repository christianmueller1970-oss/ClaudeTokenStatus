#!/usr/bin/env swift
// Erzeugt App/Assets.xcassets mit dem App-Icon: der Ampel-Ring aus der Menüleiste.
// Aufruf im Repo: swift scripts/make-icon.swift
import AppKit

let root = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath()
    .deletingLastPathComponent().deletingLastPathComponent()
let catalog = root.appendingPathComponent("App/Assets.xcassets")
let iconSet = catalog.appendingPathComponent("AppIcon.appiconset")

func drawIcon(pixels: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let size = CGFloat(pixels)
    // macOS-Konvention: Inhalt füllt rund 80 % der Leinwand
    let tile = NSRect(x: size * 0.1, y: size * 0.1, width: size * 0.8, height: size * 0.8)
    NSGradient(starting: NSColor(deviceRed: 0.20, green: 0.24, blue: 0.29, alpha: 1),
               ending: NSColor(deviceRed: 0.09, green: 0.11, blue: 0.14, alpha: 1))!
        .draw(in: NSBezierPath(roundedRect: tile, xRadius: size * 0.18, yRadius: size * 0.18), angle: -90)

    let center = NSPoint(x: size / 2, y: size / 2)
    let radius = size * 0.23
    let track = NSBezierPath()
    track.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 360)
    track.lineWidth = size * 0.085
    NSColor.white.withAlphaComponent(0.18).setStroke()
    track.stroke()

    // Im Uhrzeigersinn ab 12 Uhr, wie in der Menüleiste
    let arc = NSBezierPath()
    arc.appendArc(withCenter: center, radius: radius, startAngle: 90, endAngle: 90 - 360 * 0.68, clockwise: true)
    arc.lineWidth = size * 0.085
    arc.lineCapStyle = .round
    NSColor(deviceRed: 0.24, green: 0.82, blue: 0.42, alpha: 1).setStroke()
    arc.stroke()
    return rep.representation(using: .png, properties: [:])!
}

try FileManager.default.createDirectory(at: iconSet, withIntermediateDirectories: true)
var images: [String] = []
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try drawIcon(pixels: points * scale).write(to: iconSet.appendingPathComponent(name))
        images.append(#"    { "filename" : "\#(name)", "idiom" : "mac", "scale" : "\#(scale)x", "size" : "\#(points)x\#(points)" }"#)
    }
}
let info = #""info" : { "author" : "xcode", "version" : 1 }"#
try Data("{\n  \"images\" : [\n\(images.joined(separator: ",\n"))\n  ],\n  \(info)\n}\n".utf8)
    .write(to: iconSet.appendingPathComponent("Contents.json"))
try Data("{\n  \(info)\n}\n".utf8).write(to: catalog.appendingPathComponent("Contents.json"))
print("Icon erzeugt: \(iconSet.path)")
