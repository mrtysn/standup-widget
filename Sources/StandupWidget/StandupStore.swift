import Foundation
import Combine
import AppKit
import SwiftUI

class StandupStore: ObservableObject {
    @Published var currentDay: StandupDay?
    @Published var currentDate: Date = Date()
    @Published var isGenerating = false
    @Published var isFullscreen = false
    @Published var availableDates: [String] = []

    private let standupDir: String
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    private var fileWatcherSource: DispatchSourceFileSystemObject?
    private var fileDescriptor: Int32 = -1

    init() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        standupDir = "\(home)/dev/cypher-backend-core/.local-logs/standup"
        refreshAvailableDates()
        loadMostRecent()
        startFileWatcher()
    }

    deinit {
        fileWatcherSource?.cancel()
        if fileDescriptor >= 0 { close(fileDescriptor) }
    }

    func loadDate(_ date: Date) {
        currentDate = date
        let key = dateFormatter.string(from: date)
        let path = "\(standupDir)/\(key).md"
        guard let content = try? String(contentsOfFile: path, encoding: .utf8) else {
            currentDay = nil
            return
        }
        currentDay = StandupParser.parse(content)
    }

    func navigateDay(offset: Int) {
        let currentKey = dateFormatter.string(from: currentDate)
        let todayKey = dateFormatter.string(from: Date())

        if offset < 0 {
            // Previous: find the latest date before current
            if let idx = availableDates.lastIndex(where: { $0 < currentKey }) {
                loadDateString(availableDates[idx])
            }
        } else {
            // Next: find the earliest available date after current, or today
            if let idx = availableDates.firstIndex(where: { $0 > currentKey }) {
                loadDateString(availableDates[idx])
            } else if currentKey < todayKey {
                // No more available dates ahead, but today is still in the future — jump to today
                loadDate(Date())
            }
        }
    }

    func goToToday() {
        loadDate(Date())
    }

    var canGoBack: Bool {
        let currentKey = dateFormatter.string(from: currentDate)
        return availableDates.contains(where: { $0 < currentKey })
    }

    var canGoForward: Bool {
        let currentKey = dateFormatter.string(from: currentDate)
        let todayKey = dateFormatter.string(from: Date())
        // Can go forward if there's a later available date, or if we're behind today
        return availableDates.contains(where: { $0 > currentKey }) || currentKey < todayKey
    }

    var isToday: Bool {
        Calendar.current.isDateInToday(currentDate)
    }

    /// Generate only makes sense for past dates that don't already have a file
    var canGenerate: Bool {
        if isToday { return false }
        let currentKey = dateFormatter.string(from: currentDate)
        let todayKey = dateFormatter.string(from: Date())
        if currentKey >= todayKey { return false }
        return currentDay == nil
    }

    var displayDate: String {
        if isToday { return "Today" }
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f.string(from: currentDate)
    }

    func refreshAvailableDates() {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(atPath: standupDir) else {
            availableDates = []
            return
        }
        availableDates = files
            .filter { $0.hasSuffix(".md") }
            .map { String($0.dropLast(3)) }
            .sorted()
    }

    func generateStandup() {
        guard !isGenerating else { return }
        isGenerating = true

        let dateStr = dateFormatter.string(from: currentDate)
        let targetDate = currentDate
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let claudePath = "\(home)/.local/bin/claude"
        let workDir = "\(home)/dev/cypher-backend-core"

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: claudePath)
            process.arguments = [
                "-p", "/standup \(dateStr)",
                "--allowedTools", "Bash,Write"
            ]
            process.currentDirectoryURL = URL(fileURLWithPath: workDir)

            // Inherit PATH so claude can find its dependencies
            var env = ProcessInfo.processInfo.environment
            env["HOME"] = home
            process.environment = env

            let errPipe = Pipe()
            process.standardOutput = FileHandle.nullDevice
            process.standardError = errPipe

            do {
                try process.run()
                process.waitUntilExit()
            } catch {
                NSLog("StandupWidget: failed to launch claude: \(error)")
            }

            let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
            if !errData.isEmpty, let errStr = String(data: errData, encoding: .utf8) {
                NSLog("StandupWidget: claude stderr: \(errStr.prefix(500))")
            }
            NSLog("StandupWidget: claude exit code: \(process.terminationStatus)")

            DispatchQueue.main.async {
                self?.isGenerating = false
                self?.refreshAvailableDates()
                self?.loadDate(targetDate)
            }
        }
    }

    func toggleFullscreen() {
        isFullscreen.toggle()
        guard let window = NSApp.windows.first else { return }

        if isFullscreen {
            // Save widget position before going fullscreen
            UserDefaults.standard.set(window.frame.origin.x, forKey: "standupWindowX")
            UserDefaults.standard.set(window.frame.origin.y, forKey: "standupWindowY")

            guard let screen = NSScreen.main else { return }
            window.styleMask.insert(.resizable)
            window.setFrame(screen.visibleFrame, display: true, animate: true)
            window.level = .normal
        } else {
            window.styleMask.remove(.resizable)
            window.level = .floating
            // Restore position — the hosting view will resize via fixedSize
            let savedX = UserDefaults.standard.double(forKey: "standupWindowX")
            let savedY = UserDefaults.standard.double(forKey: "standupWindowY")
            // Trigger SwiftUI relayout first, then reposition after a tick
            DispatchQueue.main.async {
                if let hostingView = window.contentView as? NSHostingView<StandupView> {
                    let size = hostingView.fittingSize
                    window.setContentSize(size)
                }
                window.setFrameOrigin(NSPoint(x: savedX, y: savedY))
            }
        }
    }

    // MARK: - Private

    private func loadMostRecent() {
        let todayKey = dateFormatter.string(from: Date())
        // If today has a standup, show it
        if availableDates.contains(todayKey) {
            loadDate(Date())
            return
        }
        // Otherwise show the most recent available date
        if let latest = availableDates.last, let date = dateFormatter.date(from: latest) {
            loadDate(date)
        } else {
            loadDate(Date())
        }
    }

    private func loadDateString(_ dateString: String) {
        if let date = dateFormatter.date(from: dateString) {
            loadDate(date)
        }
    }

    private func startFileWatcher() {
        let fm = FileManager.default
        if !fm.fileExists(atPath: standupDir) {
            try? fm.createDirectory(atPath: standupDir, withIntermediateDirectories: true)
        }

        fileDescriptor = Darwin.open(standupDir, O_EVTONLY)
        guard fileDescriptor >= 0 else { return }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fileDescriptor,
            eventMask: .write,
            queue: .main
        )
        source.setEventHandler { [weak self] in
            self?.refreshAvailableDates()
            self?.loadDate(self?.currentDate ?? Date())
        }
        source.setCancelHandler { [weak self] in
            if let fd = self?.fileDescriptor, fd >= 0 {
                Darwin.close(fd)
                self?.fileDescriptor = -1
            }
        }
        source.resume()
        fileWatcherSource = source
    }
}
