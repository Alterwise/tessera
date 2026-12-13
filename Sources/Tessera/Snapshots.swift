import AppKit
import SwiftUI

/// 调试用：把界面渲染成 PNG（tessera --snapshot <目录>），不需要录屏权限也能检查布局和文案。
@MainActor
enum Snapshots {
    static func render(to directory: URL) {
        _ = NSApplication.shared // 界面里用到 NSApp（App 图标），先把它建出来
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let language = Bundle.main.preferredLocalizations.first ?? "en"
        write(OnboardingView(isTrusted: false, onOpenSettings: {}, onDone: {}), "onboarding-waiting-\(language)", directory)
        write(OnboardingView(isTrusted: true, onOpenSettings: {}, onDone: {}), "onboarding-ready-\(language)", directory)
    }

    private static func write<V: View>(_ view: V, _ name: String, _ directory: URL) {
        let renderer = ImageRenderer(content: view.background(Color(nsColor: .windowBackgroundColor)))
        renderer.scale = 2
        guard let image = renderer.nsImage,
              let tiff = image.tiffRepresentation,
              let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else {
            print("snapshot failed: \(name)")
            return
        }
        let url = directory.appendingPathComponent("\(name).png")
        try? png.write(to: url)
        print("wrote \(url.path)")
    }
}
