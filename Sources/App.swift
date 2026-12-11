import AppKit
import SwiftUI
import ServiceManagement

final class ClockPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    let state = ClockState()
    var panel: ClockPanel!
    var statusItem: NSStatusItem!
    var timer: Timer?
    let menu = NSMenu()

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let index = CommandLine.arguments.firstIndex(of: "--snapshot"), CommandLine.arguments.count > index + 1 {
            renderSnapshot(to: CommandLine.arguments[index + 1])
            NSApp.terminate(nil)
            return
        }
        setupMainMenu()
        setupPanel()
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        statusItem.button?.setAccessibilityLabel("Red Dead Online game clock")
        menu.delegate = self
        menu.autoenablesItems = false
        statusItem.menu = menu
        tick()
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(wokeUp), name: NSWorkspace.didWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(screenLayoutChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        if !UserDefaults.standard.bool(forKey: "widgetHidden") { showPanel() }
    }

    func setupMainMenu() {
        // Text fields in accessory apps still need responder-chain editing shortcuts.
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        let quitItem = NSMenuItem(title: "Quit RDR2 ToD", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        appMenu.addItem(quitItem)
        appItem.submenu = appMenu
        main.addItem(appItem)
        let editItem = NSMenuItem()
        let edit = NSMenu(title: "Edit")
        for (title, action, key) in [("Undo", "undo:", "z"), ("Cut", "cut:", "x"),
                                     ("Copy", "copy:", "c"), ("Paste", "paste:", "v"),
                                     ("Select All", "selectAll:", "a")] {
            edit.addItem(NSMenuItem(title: title, action: Selector(action), keyEquivalent: key))
        }
        editItem.submenu = edit
        main.addItem(editItem)
        NSApp.mainMenu = main
    }

    func setupPanel() {
        let host = NSHostingView(rootView: ClockView(state: state,
            onPin: { [weak self] in self?.togglePin() },
            onSettings: { [weak self] in self?.showSettingsMenu() },
            onExpand: { [weak self] in self?.toggleExpanded() },
            onMatch: { [weak self] in self?.calibrate() },
            onReset: { [weak self] in self?.resetClock() }))
        host.sizingOptions = []
        let size = state.panelSize
        panel = ClockPanel(contentRect: NSRect(origin: .zero, size: size),
                          styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.title = "RDR2 ToD"
        panel.contentView = host
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.level = state.pinned ? .floating : .normal
        panel.delegate = self
        if !panel.setFrameUsingName("FrontierClock") {
            if let screen = NSScreen.main {
                panel.setFrameOrigin(NSPoint(x: screen.visibleFrame.maxX - size.width - 30,
                                             y: screen.visibleFrame.maxY - size.height - 30))
            }
        }
        panel.setFrameAutosaveName("FrontierClock")
        resizePanel()
        // Recover a saved location if its monitor has been disconnected.
        if !NSScreen.screens.contains(where: { $0.visibleFrame.intersection(panel.frame).width > 80 && $0.visibleFrame.intersection(panel.frame).height > 80 }) {
            panel.center()
        }
    }

    func resizePanel() {
        // Keep the top edge anchored while unfolding, including after restoring an old frame.
        var frame = NSRect(x: panel.frame.minX, y: panel.frame.maxY - state.panelSize.height,
                           width: state.panelSize.width, height: state.panelSize.height)
        if let visible = (panel.screen ?? NSScreen.main)?.visibleFrame {
            frame.origin.x = min(max(frame.minX, visible.minX), visible.maxX - frame.width)
            frame.origin.y = min(max(frame.minY, visible.minY), visible.maxY - frame.height)
        }
        panel.setFrame(frame, display: true)
    }

    @objc func toggleExpanded() {
        state.expanded.toggle()
        UserDefaults.standard.set(state.expanded, forKey: "expanded")
        resizePanel()
    }

    func tick() {
        state.now = Date() // Recompute from wall time, never accumulate timer drift.
        let clock = state.clock
        let time = clock.digits(at: state.now, use24Hour: state.use24Hour)
        let suffix = state.use24Hour ? "" : " \(clock.meridiem(at: state.now))"
        statusItem.button?.title = "ToD \(time)\(suffix)"
        statusItem.button?.toolTip = "Red Dead Online · \(state.calibrated ? "Session calibration" : "Community clock")"
    }

    @objc func wokeUp() { tick() }
    @objc func screenLayoutChanged() { resizePanel() }

    func menuWillOpen(_ menu: NSMenu) { rebuildMenu() }

    func rebuildMenu() {
        menu.removeAllItems()
        let heading = NSMenuItem(title: "RDR2 ToD · Red Dead Online", action: nil, keyEquivalent: "")
        heading.isEnabled = false
        menu.addItem(heading)
        menu.addItem(.separator())
        add(panel.isVisible ? "Hide Desktop Clock" : "Show Desktop Clock", #selector(togglePanel))
        add(state.expanded ? "Collapse Clock" : "Expand Clock", #selector(toggleExpanded))
        add("Keep on Top", #selector(togglePin), checked: state.pinned)
        add("Use 24-Hour Time", #selector(toggleFormat), checked: state.use24Hour)
        let loginStatus = SMAppService.mainApp.status
        let login = add(loginStatus == .requiresApproval ? "Launch at Login — Approval Needed…" : "Launch at Login",
                        #selector(toggleLogin), checked: loginStatus == .enabled)
        if loginStatus == .requiresApproval { login.state = .mixed }
        menu.addItem(.separator())
        add("Match My Game Time…", #selector(calibrate))
        let reset = add("Reset to Community Clock", #selector(resetClock))
        reset.isEnabled = state.calibrated
        menu.addItem(.separator())
        add("About RDR2 ToD…", #selector(showAbout))
        add("Quit RDR2 ToD", #selector(quit), key: "q")
    }

    @discardableResult
    func add(_ title: String, _ selector: Selector, checked: Bool? = nil, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: key)
        item.target = self
        if let checked { item.state = checked ? .on : .off }
        menu.addItem(item)
        return item
    }

    func showSettingsMenu() {
        rebuildMenu()
        menu.popUp(positioning: nil, at: NSPoint(x: panel.frame.width - 35, y: 35), in: panel.contentView)
    }

    func showPanel() {
        UserDefaults.standard.set(false, forKey: "widgetHidden")
        panel.orderFrontRegardless()
    }

    func hidePanel() {
        UserDefaults.standard.set(true, forKey: "widgetHidden")
        panel.orderOut(nil)
    }

    @objc func togglePanel() { panel.isVisible ? hidePanel() : showPanel() }
    @objc func togglePin() {
        state.pinned.toggle()
        panel.level = state.pinned ? .floating : .normal
        UserDefaults.standard.set(state.pinned, forKey: "pinned")
    }
    @objc func toggleFormat() {
        state.use24Hour.toggle()
        UserDefaults.standard.set(state.use24Hour, forKey: "use24Hour")
        tick()
    }

    @objc func toggleLogin() {
        let service = SMAppService.mainApp
        if service.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
            return
        }
        if Bundle.main.bundleURL.path.hasPrefix("/Volumes/") {
            showMessage("Install RDR2 ToD first", "Drag RDR2 ToD into Applications, then open that copy before enabling Launch at Login.")
            return
        }
        do {
            if service.status == .enabled { try service.unregister() }
            else {
                try service.register()
                if service.status == .requiresApproval {
                    showMessage("Approve Launch at Login", "Enable RDR2 ToD in System Settings → General → Login Items. You can return there using this menu.")
                }
            }
        } catch {
            showMessage("Couldn’t change Launch at Login", error.localizedDescription)
        }
    }

    func showMessage(_ title: String, _ message: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    @objc func calibrate() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Match your game time"
        alert.informativeText = "Enter the time shown in Red Dead Online, using 24-hour time. Press Match time as that minute begins in your game."
        alert.addButton(withTitle: "Match time")
        alert.addButton(withTitle: "Cancel")
        let input = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 42))
        input.placeholderString = "HH:MM"
        input.stringValue = state.clock.digits(at: Date(), use24Hour: true)
        input.font = .monospacedDigitSystemFont(ofSize: 28, weight: .medium)
        input.setAccessibilityLabel("Current game time, 24-hour format")
        alert.accessoryView = input
        alert.window.initialFirstResponder = input
        while alert.runModal() == .alertFirstButtonReturn {
            guard let parsed = GameClock.parseTime(input.stringValue) else {
                alert.informativeText = "Use a time from 00:00 to 23:59, such as 09:05 or 21:30."
                continue
            }
            state.offset = GameClock.calibrationOffset(hour: parsed.hour, minute: parsed.minute, at: Date())
            state.calibrated = true
            UserDefaults.standard.set(state.offset, forKey: "gameOffset")
            UserDefaults.standard.set(true, forKey: "calibrated")
            tick()
            return
        }
    }

    @objc func resetClock() {
        state.offset = 0
        state.calibrated = false
        UserDefaults.standard.removeObject(forKey: "gameOffset")
        UserDefaults.standard.removeObject(forKey: "calibrated")
        tick()
    }

    @objc func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "RDR2 ToD"
        alert.informativeText = "RDR2 ToD (Time of Day)\nA live Red Dead Online desktop and menu-bar clock.\n\nUses the community RDO Map formula: Unix time × 30, in UTC. One game day is 48 real minutes. The day/night indicator follows the map’s 05:00 and 22:00 boundaries.\n\nThis is an estimate, not a live connection to your game. Missions or a desynchronized session may differ. Use Match My Game Time to adjust, then reset when you return to normal free roam.\n\nDrag the clock to move it. Use the pin to keep it above other windows. Preferences are saved on this Mac. No network access or game login is needed.\n\nIndependent companion app; not affiliated with Rockstar Games."
        alert.addButton(withTitle: "Done")
        alert.addButton(withTitle: "Community Map")
        if alert.runModal() == .alertSecondButtonReturn {
            NSWorkspace.shared.open(URL(string: "https://jeanropke.github.io/RDOMap/")!)
        }
    }

    @objc func quit() { NSApp.terminate(nil) }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showPanel()
        return true
    }
    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        panel?.saveFrame(usingName: "FrontierClock")
    }
    func windowDidMove(_ notification: Notification) { panel.saveFrame(usingName: "FrontierClock") }

    func renderSnapshot(to path: String) {
        let preview = ClockState()
        preview.now = Date(timeIntervalSince1970: 2_600) // 21:40 community time
        preview.offset = 0
        preview.use24Hour = CommandLine.arguments.contains("--24-hour")
        preview.calibrated = CommandLine.arguments.contains("--matched")
        preview.expanded = CommandLine.arguments.contains("--expanded")
        preview.pinned = false
        let host = NSHostingView(rootView: ClockView(state: preview))
        let size = host.fittingSize
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return }
        host.cacheDisplay(in: host.bounds, to: bitmap)
        if let png = bitmap.representation(using: .png, properties: [:]) {
            try? png.write(to: URL(fileURLWithPath: path))
        }
    }
}

@main
enum RDR2ToD {
    @MainActor static func main() {
        if !CommandLine.arguments.contains("--snapshot") { migratePrototypePreferences() }
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.setActivationPolicy(.accessory)
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    static func migratePrototypePreferences() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: "prototypePreferencesMigrated") else { return }
        if let legacy = defaults.persistentDomain(forName: "com.dbrum.frontierclock") {
            for key in ["gameOffset", "calibrated", "use24Hour", "pinned", "expanded", "widgetHidden", "NSWindow Frame FrontierClock"] {
                if defaults.object(forKey: key) == nil, let value = legacy[key] { defaults.set(value, forKey: key) }
            }
        }
        defaults.set(true, forKey: "prototypePreferencesMigrated")
    }
}
