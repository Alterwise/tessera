import AppKit
import TesseraCore

/// 读桌面（Space）：每块屏有哪些桌面、现在在哪个，某扇窗口在哪个桌面。只读，不切换、不搬。
///
/// macOS 没有公开接口读这些。先用 SkyLight 里只读的私有接口（Hammerspoon、yabai 等都在用，macOS 27.2.1 上实测可用），
/// 读不到就退回读系统的设置文件 com.apple.spaces（只有桌面列表和当前桌面，查不了窗口在哪）。都读不到时桌面功能不可用，
/// 屏和位置照常工作。搬窗口不用私有接口，见 SpaceMover。
enum Spaces {
    private typealias MainConnection = @convention(c) () -> Int32
    private typealias CopyManagedDisplaySpaces = @convention(c) (Int32) -> Unmanaged<CFArray>?
    private typealias CopySpacesForWindows = @convention(c) (Int32, Int32, CFArray) -> Unmanaged<CFArray>?

    private static let skyLight = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW)
    private static func symbol<T>(_ name: String, _: T.Type) -> T? {
        dlsym(skyLight, name).map { unsafeBitCast($0, to: T.self) }
    }
    private static let mainConnection = symbol("SLSMainConnectionID", MainConnection.self)
    private static let copyManagedDisplaySpaces = symbol("SLSCopyManagedDisplaySpaces", CopyManagedDisplaySpaces.self)
    private static let copySpacesForWindows = symbol("SLSCopySpacesForWindows", CopySpacesForWindows.self)

    /// 一个桌面：UUID、系统这次登录里给它的数字编号（查窗口在哪时要用，每次登录会变，不存），是不是全屏 App 占的空间。
    private struct Entry {
        var uuid: String
        var managedID: UInt64
        var isFullScreen: Bool
    }

    /// 生成 README 截图时用的示例桌面（只有 ReadmeImages 会设，和 Displays.sample 配套），平时为 nil，读系统。
    static var sample: [DisplayDesktops]?

    /// 现在每块屏的桌面。读不到返回空数组。
    /// 菜单里只列普通桌面；算 ⌃← / ⌃→ 要按几次时要带上全屏 App 占的空间（includeFullScreen），因为切桌面也会经过它们。
    static func layout(includeFullScreen: Bool = false) -> [DisplayDesktops] {
        if let sample { return sample }
        return readRaw().map { display in
            let spaces = display.spaces.filter { includeFullScreen || !$0.isFullScreen }
            return DisplayDesktops(displayUUID: display.display, desktopUUIDs: spaces.map(\.uuid), currentUUID: display.current)
        }
    }

    /// 窗口所在桌面的 UUID；查不了（没有私有接口、窗口不认识）返回 nil。
    static func desktop(ofWindow windowID: CGWindowID) -> String? {
        guard let connection = mainConnection, let copy = copySpacesForWindows,
              let ids = copy(connection(), 0x7, [NSNumber(value: windowID)] as CFArray)?.takeRetainedValue() as? [NSNumber]
        else { return nil }
        let all = readRaw().flatMap(\.spaces)
        for id in ids {
            if let match = all.first(where: { $0.managedID == id.uint64Value }) { return match.uuid }
        }
        return nil
    }

    /// 某块屏现在在哪个桌面。
    static func current(onDisplay displayUUID: String) -> String? {
        let all = layout()
        return (all.first { $0.displayUUID == displayUUID } ?? (all.count == 1 ? all.first : nil))?.currentUUID
    }

    /// 辅助功能接口里的一扇窗口在 CGWindowList 里的编号：按 pid 和位置大小对上（包括不在当前桌面上的窗口）。
    static func windowID(of window: AXWindow) -> CGWindowID? {
        let frame = window.frame
        guard frame.width > 0, frame.height > 0,
              let list = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
        else { return nil }
        for info in list where (info[kCGWindowOwnerPID as String] as? pid_t) == window.pid
            && (info[kCGWindowLayer as String] as? Int) == 0 {
            guard let b = info[kCGWindowBounds as String] as? [String: CGFloat] else { continue }
            if abs((b["X"] ?? 0) - frame.minX) < 2, abs((b["Y"] ?? 0) - frame.minY) < 2,
               abs((b["Width"] ?? 0) - frame.width) < 2, abs((b["Height"] ?? 0) - frame.height) < 2,
               let id = info[kCGWindowNumber as String] as? CGWindowID {
                return id
            }
        }
        return nil
    }

    // MARK: - 读原始数据

    private struct RawDisplay {
        var display: String
        var spaces: [Entry]
        var current: String?
    }

    private static func readRaw() -> [RawDisplay] {
        if let connection = mainConnection, let copy = copyManagedDisplaySpaces,
           let list = copy(connection())?.takeRetainedValue() as? [[String: Any]] {
            return list.map(parse)
        }
        // 退路：系统设置文件（由程序坞写，桌面增删、切换时更新）。
        CFPreferencesAppSynchronize("com.apple.spaces" as CFString)
        guard let configuration = CFPreferencesCopyAppValue("SpacesDisplayConfiguration" as CFString,
                                                             "com.apple.spaces" as CFString) as? [String: Any],
              let monitors = (configuration["Management Data"] as? [String: Any])?["Monitors"] as? [[String: Any]]
        else { return [] }
        return monitors.map(parse).filter { !$0.spaces.isEmpty }
    }

    private static func parse(_ item: [String: Any]) -> RawDisplay {
        let display = item["Display Identifier"] as? String ?? ""
        let spaces = (item["Spaces"] as? [[String: Any]] ?? []).compactMap { space -> Entry? in
            guard let id = (space["ManagedSpaceID"] as? NSNumber)?.uint64Value else { return nil }
            let uuid = space["uuid"] as? String ?? ""
            // 普通桌面是 type 0，全屏 App 占的空间是 type 4。
            // 个别系统上每块屏第一个桌面的 uuid 是空的，用屏的 UUID 加编号顶上，同一次登录里可用。
            return Entry(uuid: uuid.isEmpty ? "\(display)#\(id)" : uuid, managedID: id,
                         isFullScreen: (space["type"] as? Int ?? 0) != 0)
        }
        let currentDict = item["Current Space"] as? [String: Any]
        let currentID = (currentDict?["ManagedSpaceID"] as? NSNumber)?.uint64Value
        let current = spaces.first { $0.managedID == currentID }?.uuid
        return RawDisplay(display: display, spaces: spaces, current: current)
    }
}
