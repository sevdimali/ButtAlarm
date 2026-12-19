import Cocoa

// "Gəzdim" deyib dərhal kompüterə qayıdanlara küncdə çıxan şirin, narahat etməyən mesajlar.

let cheekyMessages: [(emoji: String, az: String, en: String)] = [
    ("👀", "Deyəsən gəzmədin haa?", "Didn't really walk, did you?"),
    ("🕵️", "Məni aldatmaq istəyirsən? Siçan hələ də istidir…", "Trying to fool me? The mouse is still warm…"),
    ("🐢", "Tez oturdun deyəsən. Rekord qısalıqda gəzinti!", "Back already? A record-short walk!"),
    ("🦴", "Belin pıçıldayır: \"o gəzmədi…\"", "Your back whispers: \"they didn't walk…\""),
    ("🚶", "Gəzinti 3 addımdan uzun olur 😄", "A walk is longer than 3 steps 😄"),
    ("🍵", "Heç olmasa bir stəkan su alıb gəl?", "At least go grab a glass of water?"),
    ("🙃", "Mən hər şeyi görürəm… siçanın hər şeyi danışır", "I see everything… your mouse tells me all"),
    ("🐌", "Bu gəzinti idi, yoxsa stuldan stula keçid?", "Was that a walk or a chair-to-chair transfer?"),
    ("🧘", "Ən azı çiyinlərini bir fırlat. Kimsəyə demərəm", "At least roll your shoulders. I won't tell anyone"),
    ("😏", "\"Getdim\" dedin, amma klaviatura başqa şey deyir", "You said \"walked\", but your keyboard says otherwise"),
    ("🩸", "Damarların hələ də növbədə gözləyir…", "Your veins are still waiting in line…"),
    ("🏃", "Qaçmaq lazım deyil, bircə balaca gəzinti bəsdir!", "No need to run, just a tiny walk!"),
    ("🐈", "Hətta pişik də səndən çox gəzir", "Even a cat walks more than you"),
    ("📝", "Bu dəfə bağışlayıram. Amma qeyd etdim", "I'll let it slide this time. But I took notes"),
    ("☀️", "Pəncərəyə qədər gedib-gəlmək də sayılır!", "Even a trip to the window counts!"),
]

final class ToastView: NSView {
    var onClick: (() -> Void)?
    override func mouseDown(with event: NSEvent) { onClick?() }
}

final class Toaster {
    private var panel: NSPanel?
    private var hideWork: DispatchWorkItem?
    private var queue: [Int] = []

    /// Növbəti mesaj — hamısı göstərilənə qədər təkrar olmur.
    func nextMessage(lang: String) -> (String, String) {
        if queue.isEmpty { queue = Array(cheekyMessages.indices).shuffled() }
        let m = cheekyMessages[queue.removeLast()]
        return (m.emoji, lang == "en" ? m.en : m.az)
    }

    static func makeContent(emoji: String, text: String) -> ToastView {
        let width: CGFloat = 320, textX: CGFloat = 58, pad: CGFloat = 14
        let title = NSTextField(labelWithString: "ButtAlarm 🦴")
        title.font = .systemFont(ofSize: 11, weight: .semibold)
        title.textColor = NSColor.white.withAlphaComponent(0.55)
        let body = NSTextField(wrappingLabelWithString: text)
        body.font = .systemFont(ofSize: 13.5, weight: .medium)
        body.textColor = NSColor.white.withAlphaComponent(0.95)
        body.preferredMaxLayoutWidth = width - textX - pad
        let bodyH = ceil(body.cell!.cellSize(forBounds: NSRect(x: 0, y: 0, width: width - textX - pad, height: 400)).height)
        let height = max(64, pad + 15 + 3 + bodyH + pad)

        let view = ToastView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        let fx = NSVisualEffectView(frame: view.bounds)
        fx.material = .hudWindow
        fx.blendingMode = .behindWindow
        fx.state = .active
        fx.appearance = NSAppearance(named: .vibrantDark)
        fx.wantsLayer = true
        fx.layer?.cornerRadius = 16
        fx.layer?.masksToBounds = true
        fx.layer?.borderWidth = 1
        fx.layer?.borderColor = NSColor.white.withAlphaComponent(0.12).cgColor
        view.addSubview(fx)

        let em = NSTextField(labelWithString: emoji)
        em.font = .systemFont(ofSize: 28)
        em.frame = NSRect(x: pad, y: (height - 36) / 2, width: 40, height: 36)
        fx.addSubview(em)
        title.frame = NSRect(x: textX, y: height - pad - 15, width: width - textX - pad, height: 15)
        fx.addSubview(title)
        body.frame = NSRect(x: textX, y: pad, width: width - textX - pad, height: bodyH)
        fx.addSubview(body)
        return view
    }

    func show(emoji: String, text: String, duration: TimeInterval = 7) {
        dismiss(animated: false)
        let content = Toaster.makeContent(emoji: emoji, text: text)
        let size = content.frame.size
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main else { return }
        let vf = screen.visibleFrame
        let origin = NSPoint(x: vf.maxX - size.width - 16, y: vf.maxY - size.height - 12)

        let p = NSPanel(contentRect: NSRect(origin: origin, size: size),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.level = .statusBar
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        p.hidesOnDeactivate = false
        p.isReleasedWhenClosed = false
        p.contentView = content
        content.onClick = { [weak self] in self?.dismiss(animated: true) }
        p.alphaValue = 0
        p.setFrameOrigin(NSPoint(x: origin.x + 30, y: origin.y))
        p.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.35
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            p.animator().alphaValue = 1
            p.animator().setFrameOrigin(origin)
        }
        panel = p
        let work = DispatchWorkItem { [weak self] in self?.dismiss(animated: true) }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: work)
    }

    func dismiss(animated: Bool) {
        hideWork?.cancel()
        hideWork = nil
        guard let p = panel else { return }
        panel = nil
        if !animated { p.orderOut(nil); return }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.3
            p.animator().alphaValue = 0
        }, completionHandler: { p.orderOut(nil) })
    }
}
