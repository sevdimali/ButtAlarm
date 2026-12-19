import Cocoa
import WebKit

// ButtAlarm — hər saat səni durub gəzməyə məcbur edən, zəhlətökən xatırladıcı.

final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class AppDelegate: NSObject, NSApplicationDelegate, WKScriptMessageHandler {
    var statusItem: NSStatusItem!
    var infoItem: NSMenuItem!

    var interval: TimeInterval = 3600      // 1 saat
    let snoozeInterval: TimeInterval = 300 // 5 dəqiqə
    let idleReset: TimeInterval = 300      // 5 dəq toxunmasan — demək durub getmisən
    let overlayIdleDone: TimeInterval = 60 // xəbərdarlıq açıqkən 1 dəq toxunmasan — durub getmisən
    var overlayShownAt = Date()

    // Bağlama tapşırığı hər dəfə dəyişir: onurğa → boyun → tromb
    let fixKinds = ["spine", "neck", "clot"]
    var fixIndex = Int.random(in: 0..<3)

    // "Gəzdim" dedikdən sonrakı 5 dəqiqəni izləyirik: dərhal oturub işləyirsə, küncdə şirin mesaj
    let toaster = Toaster()
    let watchWindow: TimeInterval = 300     // 5 dəq izlə
    let watchGrace: TimeInterval = 20       // ilk 20 san-ni sayma (pəncərələri bağlayır, qalxır)
    let walkedIdle: TimeInterval = 60       // 1 dəq toxunmasa — həqiqətən gedib, izləməni dayandır
    let activeToNag = 6                     // ~30 san aktivlik (5 san-lik 6 yoxlama) → mesaj
    let nagGap: TimeInterval = 75           // mesajlar arası ən az 75 san
    let maxNags = 3                         // bir dəfədə ən çox 3 mesaj
    var watchStart: Date?
    var activeSamples = 0
    var nagsShown = 0
    var lastNag = Date.distantPast

    var nextFire = Date()
    var sitStart = Date()
    var snoozeCount = 0
    var windows: [NSWindow] = []
    var webViews: [WKWebView] = []
    var timer: Timer?
    var pausedUntil: Date?
    var pauseEndItem: NSMenuItem!
    let emergencySnooze: TimeInterval = 900 // təcili çıxışdan sonra 15 dəq
    var keyMonitor: Any?
    var emergencyHeld = false
    var emergencyTimer: Timer?
    var lang = "az"

    /// Dil seçimi / language pick: "az" və ya "en"
    func t(_ az: String, _ en: String) -> String { lang == "en" ? en : az }

    func applicationDidFinishLaunching(_ n: Notification) {
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--interval"), i + 1 < args.count, let v = Double(args[i + 1]) {
            interval = v
        }
        if let i = args.firstIndex(of: "--lang"), i + 1 < args.count {
            lang = args[i + 1] == "en" ? "en" : "az"
        } else if let saved = UserDefaults.standard.string(forKey: "lang") {
            lang = saved
        } else {
            lang = (Locale.preferredLanguages.first ?? "").hasPrefix("az") ? "az" : "en"
        }
        nextFire = Date().addingTimeInterval(interval)
        setupStatusItem()

        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer!, forMode: .common)

        let wsnc = NSWorkspace.shared.notificationCenter
        wsnc.addObserver(self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
        wsnc.addObserver(self, selector: #selector(didWake), name: NSWorkspace.screensDidWakeNotification, object: nil)

        if args.contains("--now") { showOverlay() }
        if args.contains("--toast") {   // test: bir mesaj göstər
            let (e, txt) = toaster.nextMessage(lang: lang)
            toaster.show(emoji: e, text: txt)
        }
        tick()
    }

    // MARK: - Status bar

    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        buildMenu()
    }

    func buildMenu() {
        let menu = NSMenu()
        infoItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        infoItem.isEnabled = false
        menu.addItem(infoItem)
        menu.addItem(.separator())
        menu.addItem(withTitle: t("İndi göstər 💀", "Show now 💀"), action: #selector(showNow), keyEquivalent: "").target = self
        menu.addItem(withTitle: t("Gəzdim, sayğacı sıfırla", "I walked — reset timer"), action: #selector(resetNow), keyEquivalent: "").target = self
        menu.addItem(.separator())
        for (title, mins) in [(t("⏸ 30 dəq dayandır", "⏸ Pause 30 min"), 30), (t("⏸ 1 saat dayandır", "⏸ Pause 1 hour"), 60), (t("⏸ 2 saat dayandır", "⏸ Pause 2 hours"), 120)] {
            let it = NSMenuItem(title: title, action: #selector(pauseFor(_:)), keyEquivalent: "")
            it.target = self
            it.tag = mins
            menu.addItem(it)
        }
        pauseEndItem = NSMenuItem(title: t("▶︎ Fasiləni bitir", "▶︎ End pause"), action: #selector(endPause), keyEquivalent: "")
        pauseEndItem.target = self
        menu.addItem(pauseEndItem)
        let hint = NSMenuItem(title: t("Təcili çıxış: ⌘⇧Esc — 2 san basıb saxla", "Emergency exit: hold ⌘⇧Esc for 2 s"), action: nil, keyEquivalent: "")
        hint.isEnabled = false
        menu.addItem(hint)
        menu.addItem(.separator())
        let langItem = NSMenuItem(title: t("Dil / Language", "Language / Dil"), action: nil, keyEquivalent: "")
        let langMenu = NSMenu()
        for (title, code) in [("Azərbaycanca", "az"), ("English", "en")] {
            let it = NSMenuItem(title: title, action: #selector(setLang(_:)), keyEquivalent: "")
            it.target = self
            it.representedObject = code
            it.state = lang == code ? .on : .off
            langMenu.addItem(it)
        }
        langItem.submenu = langMenu
        menu.addItem(langItem)
        menu.addItem(.separator())
        menu.addItem(withTitle: t("Çıxış…", "Quit…"), action: #selector(quitAsk), keyEquivalent: "").target = self
        statusItem.menu = menu
        updateStatus()
    }

    @objc func setLang(_ sender: NSMenuItem) {
        guard let code = sender.representedObject as? String else { return }
        lang = code
        UserDefaults.standard.set(code, forKey: "lang")
        buildMenu()
    }

    func updateStatus() {
        let left = max(0, Int(ceil(nextFire.timeIntervalSinceNow / 60)))
        let sat = Int(Date().timeIntervalSince(sitStart) / 60)
        if let until = pausedUntil, until > Date() {
            let p = Int(ceil(until.timeIntervalSinceNow / 60))
            statusItem.button?.title = "⏸ \(p)"
            infoItem.title = t("Fasilə: \(p) dəq qalıb  ·  Oturursan: \(sat) dəq", "Paused: \(p) min left  ·  Sitting: \(sat) min")
            pauseEndItem.isHidden = false
        } else {
            statusItem.button?.title = "🦴 \(left)"
            infoItem.title = t("Növbəti xəbərdarlıq: \(left) dəq  ·  Oturursan: \(sat) dəq", "Next reminder: \(left) min  ·  Sitting: \(sat) min")
            pauseEndItem.isHidden = true
        }
    }

    // MARK: - Timer logic

    func tick() {
        let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState,
                                                           eventType: CGEventType(rawValue: ~0)!)
        checkCheating(idle: idle)
        if !windows.isEmpty && idle >= overlayIdleDone
            && Date().timeIntervalSince(overlayShownAt) >= overlayIdleDone {
            // Xəbərdarlığı görən kimi durub getdin — gəzmiş sayılır.
            markDone()
        }
        if idle >= idleReset {
            // Kompüterdən uzaqdasan — deməli durmusan. Sayğacı sıfırla.
            if !windows.isEmpty { closeOverlay() }
            sitStart = Date()
            nextFire = Date().addingTimeInterval(interval)
            snoozeCount = 0
        }
        if let until = pausedUntil {
            if until > Date() {
                if nextFire < until { nextFire = until }
                updateStatus()
                return
            }
            pausedUntil = nil
        }
        if windows.isEmpty && Date() >= nextFire {
            showOverlay()
        }
        updateStatus()
    }

    // MARK: - "Həqiqətən gəzdin?" yoxlaması

    func startWatch() {
        watchStart = Date()
        activeSamples = 0
        nagsShown = 0
        lastNag = .distantPast
    }

    func checkCheating(idle: TimeInterval) {
        guard let start = watchStart else { return }
        let elapsed = Date().timeIntervalSince(start)
        if elapsed >= watchWindow || idle >= walkedIdle || !windows.isEmpty || nagsShown >= maxNags {
            watchStart = nil   // ya vaxt bitdi, ya da həqiqətən gedib
            return
        }
        guard elapsed >= watchGrace else { return }
        if idle < 5 { activeSamples += 1 }
        if activeSamples >= activeToNag && Date().timeIntervalSince(lastNag) >= nagGap {
            let (e, txt) = toaster.nextMessage(lang: lang)
            toaster.show(emoji: e, text: txt)
            nagsShown += 1
            lastNag = Date()
            activeSamples = 0
        }
    }

    @objc func didWake() {
        sitStart = Date()
        nextFire = Date().addingTimeInterval(interval)
        snoozeCount = 0
        updateStatus()
    }

    @objc func showNow() { pausedUntil = nil; showOverlay() }

    @objc func pauseFor(_ sender: NSMenuItem) {
        let until = Date().addingTimeInterval(TimeInterval(sender.tag * 60))
        pausedUntil = until
        if nextFire < until { nextFire = until }
        updateStatus()
    }

    @objc func endPause() {
        pausedUntil = nil
        if nextFire.timeIntervalSinceNow > interval { nextFire = Date().addingTimeInterval(interval) }
        updateStatus()
    }

    // MARK: - Emergency escape (⌘⇧Esc, 2 san)

    func installKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) { [weak self] ev in
            guard let self = self else { return ev }
            let combo: NSEvent.ModifierFlags = [.command, .shift]
            let modsOK = ev.modifierFlags.intersection(.deviceIndependentFlagsMask).isSuperset(of: combo)
            switch ev.type {
            case .keyDown where ev.keyCode == 53: // Esc
                if modsOK {
                    if !self.emergencyHeld { self.startEmergency() }
                    return nil
                }
            case .keyUp where ev.keyCode == 53:
                self.cancelEmergency()
                return nil
            case .flagsChanged:
                if !modsOK { self.cancelEmergency() }
            default: break
            }
            return ev
        }
    }

    func removeKeyMonitor() {
        if let m = keyMonitor { NSEvent.removeMonitor(m) }
        keyMonitor = nil
        cancelEmergency()
    }

    func startEmergency() {
        emergencyHeld = true
        webViews.first?.evaluateJavaScript("window.emergency && window.emergency(true)")
        emergencyTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: false) { [weak self] _ in
            guard let self = self, self.emergencyHeld else { return }
            self.emergencyHeld = false
            self.closeOverlay()
            self.nextFire = Date().addingTimeInterval(self.emergencySnooze)
            self.updateStatus()
        }
    }

    func cancelEmergency() {
        guard emergencyHeld else { return }
        emergencyHeld = false
        emergencyTimer?.invalidate()
        emergencyTimer = nil
        webViews.first?.evaluateJavaScript("window.emergency && window.emergency(false)")
    }

    @objc func resetNow() {
        sitStart = Date()
        nextFire = Date().addingTimeInterval(interval)
        snoozeCount = 0
        startWatch()
        updateStatus()
    }

    @objc func quitAsk() {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = t("Həqiqətən? 🥲", "Really? 🥲")
        a.informativeText = t("Belin, boynun və damarların bunu yadda saxlayacaq.", "Your back, neck and veins will remember this.")
        a.addButton(withTitle: t("Yox, qalsın", "No, keep it"))
        a.addButton(withTitle: t("Bəli, çıx", "Yes, quit"))
        if a.runModal() == .alertSecondButtonReturn { NSApp.terminate(nil) }
    }

    // MARK: - Overlay

    func showOverlay() {
        toaster.dismiss(animated: false)
        guard windows.isEmpty,
              let url = Bundle.main.url(forResource: "overlay", withExtension: "html") else { return }
        let mins = max(1, Int(Date().timeIntervalSince(sitStart) / 60))
        // Əsas məzmun siçanın olduğu ekranda göstərilir — istifadəçi ora baxır
        let mouse = NSEvent.mouseLocation
        let main = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main ?? NSScreen.screens.first

        for screen in NSScreen.screens {
            let w = OverlayWindow(contentRect: screen.frame, styleMask: [.borderless],
                                  backing: .buffered, defer: false)
            w.setFrame(screen.frame, display: true)
            w.level = .screenSaver
            w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            w.isOpaque = false
            w.backgroundColor = .black
            w.isReleasedWhenClosed = false

            let cfg = WKWebViewConfiguration()
            cfg.mediaTypesRequiringUserActionForPlayback = []
            cfg.userContentController.add(self, name: "buttalarm")
            let wv = WKWebView(frame: NSRect(origin: .zero, size: screen.frame.size), configuration: cfg)
            wv.autoresizingMask = [.width, .height]
            w.contentView = wv

            var comps = URLComponents(url: url, resolvingAgainstBaseURL: false)!
            comps.queryItems = [
                URLQueryItem(name: "primary", value: screen == main ? "1" : "0"),
                URLQueryItem(name: "mins", value: String(mins)),
                URLQueryItem(name: "snoozes", value: String(snoozeCount)),
                URLQueryItem(name: "lang", value: lang),
                URLQueryItem(name: "fix", value: fixKinds[fixIndex % fixKinds.count]),
            ]
            wv.loadFileURL(comps.url!, allowingReadAccessTo: url.deletingLastPathComponent())

            w.makeKeyAndOrderFront(nil)
            if screen == main { w.makeKey() }
            windows.append(w)
            if screen == main { webViews.insert(wv, at: 0) } else { webViews.append(wv) }
        }
        overlayShownAt = Date()
        fixIndex += 1
        NSApp.activate(ignoringOtherApps: true)
        installKeyMonitor()
    }

    func markDone() {
        closeOverlay()
        sitStart = Date()
        nextFire = Date().addingTimeInterval(interval)
        snoozeCount = 0
    }

    func closeOverlay() {
        removeKeyMonitor()
        for wv in webViews {
            wv.configuration.userContentController.removeScriptMessageHandler(forName: "buttalarm")
            wv.stopLoading()
        }
        for w in windows { w.orderOut(nil); w.close() }
        webViews.removeAll()
        windows.removeAll()
    }

    func userContentController(_ ucc: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let action = body["action"] as? String else { return }
        switch action {
        case "done":
            markDone()
            startWatch()
        case "snooze":
            closeOverlay()
            snoozeCount += 1
            nextFire = Date().addingTimeInterval(snoozeInterval)
        default: break
        }
        updateStatus()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
