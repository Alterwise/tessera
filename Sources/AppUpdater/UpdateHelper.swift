import AppKit

/// 收尾的助手进程。App 换好新版后要退出，得有人把新版打开，打不开还要换回旧版。
/// 用的是旧版自己的程序（换下来那份，加 --finish-update 参数），不是新版的：新版坏了它也能干活。
@MainActor
public enum UpdateHelper {
    private nonisolated static let argument = "--finish-update"

    struct Job {
        /// 要退出的旧版进程。
        var pid: pid_t
        /// App 的位置，现在放着新版。
        var app: URL
        /// 换下来的旧版，在 workspace 里面。
        var previous: URL
        /// 这次更新的临时目录，完事整个删掉。
        var workspace: URL

        var arguments: [String] { [argument, "\(pid)", app.path, previous.path, workspace.path] }

        init(pid: pid_t, app: URL, previous: URL, workspace: URL) {
            self.pid = pid
            self.app = app
            self.previous = previous
            self.workspace = workspace
        }

        init?(arguments: [String]) {
            guard arguments.count == 5, arguments[0] == argument, let pid = pid_t(arguments[1]), pid > 1 else { return nil }
            self.init(pid: pid, app: URL(filePath: arguments[2]), previous: URL(filePath: arguments[3]),
                      workspace: URL(filePath: arguments[4]))
            // 只动自己这个 App 的两份。
            guard let id = Bundle.main.bundleIdentifier, previous.path.hasPrefix(workspace.path + "/"),
                  [app, previous].allSatisfy({ (try? BundleCheck.infoDictionary(of: $0))?["CFBundleIdentifier"] as? String == id })
            else { return nil }
        }
    }

    /// main.swift 一开始就调：带着 --finish-update 启动的不是 App，是助手，做完就退出。
    public static func runIfRequested() {
        let arguments = Array(CommandLine.arguments.dropFirst())
        guard arguments.first == argument else { return }
        guard let job = Job(arguments: arguments) else { exit(2) }
        exit(finish(job, store: UpdateStore(defaults: .standard)) ? 0 : 1)
    }

    static func launch(_ job: Job) throws {
        guard let name = try BundleCheck.infoDictionary(of: job.previous)["CFBundleExecutable"] as? String else {
            throw UpdateError.replaceFailed
        }
        let process = Process()
        process.executableURL = job.previous.appending(path: "Contents/MacOS/\(name)")
        process.arguments = job.arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
    }

    private static func finish(_ job: Job, store: UpdateStore) -> Bool {
        // 旧版一直不退出（比如有对话框没关）：新版已经放好了，下次打开就是它，这里什么都不做。
        guard wait(seconds: 60, until: { kill(job.pid, 0) != 0 && errno == ESRCH }) else { return false }
        if open(job.app, confirmedBy: { store.pendingVersion == nil }) {
            try? FileManager.default.removeItem(at: job.workspace)
            return true
        }
        // 新版没起来：换回旧版再打开。旧版启动时看到 pendingVersion 还在，会告诉用户恢复了。
        guard (try? BundleSwap().exchange(job.previous, job.app)) != nil else { return false }
        _ = open(job.app, confirmedBy: { store.pendingVersion == nil })
        try? FileManager.default.removeItem(at: job.workspace)
        return false
    }

    /// 打开 App，等它启动完。打不开，或者还没启动完就没了（崩溃），返回 false。
    /// 30 秒后还在运行但没确认，也算成功：可能是系统弹了什么在等用户点。
    private static func open(_ app: URL, confirmedBy confirmed: @escaping () -> Bool) -> Bool {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        configuration.addsToRecentItems = false
        configuration.createsNewApplicationInstance = true
        let result = LaunchResult()
        NSWorkspace.shared.openApplication(at: app, configuration: configuration) { running, _ in
            Task { @MainActor in
                result.app = running
                result.isFinished = true
            }
        }
        guard wait(seconds: 30, until: { result.isFinished }), let opened = result.app else { return false }
        _ = wait(seconds: 30, until: { confirmed() || opened.isTerminated })
        return confirmed() || !opened.isTerminated
    }

    private static func wait(seconds: TimeInterval, until done: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while !done() {
            guard Date() < deadline else { return false }
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        }
        return true
    }
}

@MainActor
private final class LaunchResult {
    var app: NSRunningApplication?
    var isFinished = false
}
