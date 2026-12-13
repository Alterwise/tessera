// 生成 Tessera 的 App 图标：深色圆角底板上拼着几块彩色「马赛克」，像几扇贴好位置的窗口。
// 用法：swift scripts/make-icon.swift <输出的 .icns 路径>
import AppKit

let palette = (
    top: NSColor(srgbRed: 0.13, green: 0.17, blue: 0.29, alpha: 1),
    bottom: NSColor(srgbRed: 0.07, green: 0.09, blue: 0.17, alpha: 1),
    coral: NSColor(srgbRed: 1.00, green: 0.42, blue: 0.36, alpha: 1),
    amber: NSColor(srgbRed: 1.00, green: 0.71, blue: 0.28, alpha: 1),
    teal: NSColor(srgbRed: 0.18, green: 0.77, blue: 0.71, alpha: 1),
    cream: NSColor(srgbRed: 0.96, green: 0.93, blue: 0.86, alpha: 1)
)

func drawIcon(pixels: Int) -> Data {
    let size = CGFloat(pixels)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    // macOS 图标网格：底板约占画布的 80%，四周留白。
    let inset = size * 0.1
    let plate = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let plateRadius = plate.width * 0.225
    let platePath = NSBezierPath(roundedRect: plate, xRadius: plateRadius, yRadius: plateRadius)

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    shadow.shadowOffset = NSSize(width: 0, height: -size * 0.012)
    shadow.shadowBlurRadius = size * 0.03
    shadow.set()
    palette.bottom.setFill()
    platePath.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGradient(starting: palette.top, ending: palette.bottom)!.draw(in: platePath, angle: -90)

    // 马赛克：左边一块占半宽整高，右上一块，右下两小块。
    let pad = plate.width * 0.13
    let gap = plate.width * 0.045
    let area = plate.insetBy(dx: pad, dy: pad)
    let halfW = (area.width - gap) / 2
    let halfH = (area.height - gap) / 2
    let quarterW = (halfW - gap) / 2
    let tileRadius = plate.width * 0.05
    let tiles: [(NSRect, NSColor)] = [
        (NSRect(x: area.minX, y: area.minY, width: halfW, height: area.height), palette.coral),
        (NSRect(x: area.minX + halfW + gap, y: area.minY + halfH + gap, width: halfW, height: halfH), palette.amber),
        (NSRect(x: area.minX + halfW + gap, y: area.minY, width: quarterW, height: halfH), palette.teal),
        (NSRect(x: area.minX + halfW + gap * 2 + quarterW, y: area.minY, width: quarterW, height: halfH), palette.cream),
    ]
    for (rect, color) in tiles {
        color.setFill()
        NSBezierPath(roundedRect: rect, xRadius: tileRadius, yRadius: tileRadius).fill()
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let args = CommandLine.arguments
guard args.count == 2 else {
    FileHandle.standardError.write("用法：swift make-icon.swift <输出的 .icns 路径>\n".data(using: .utf8)!)
    exit(2)
}
let output = URL(fileURLWithPath: args[1])
let iconset = FileManager.default.temporaryDirectory
    .appendingPathComponent("Tessera-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    try drawIcon(pixels: base).write(to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    try drawIcon(pixels: base * 2).write(to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", output.path]
try iconutil.run()
iconutil.waitUntilExit()
try? FileManager.default.removeItem(at: iconset)
exit(iconutil.terminationStatus)
