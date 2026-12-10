import AppKit

/// First-run explanation of the "Monitoramento de Entrada" (Input Monitoring) permission.
/// Shown when TecTec can't listen to the keyboard yet, instead of dropping the user straight into
/// the system prompt. It closes on its own as soon as the permission works.
final class PermissionWindow: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private let openSettings: () -> Void

    init(openSettings: @escaping () -> Void) {
        self.openSettings = openSettings
    }

    var isVisible: Bool { window?.isVisible ?? false }

    func show() {
        if let window { NSApp.activate(ignoringOtherApps: true); window.makeKeyAndOrderFront(nil); return }

        let icon = NSImageView(image: NSApp.applicationIconImage ?? NSImage())
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 64).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 64).isActive = true
        icon.setAccessibilityElement(false)

        let title = NSTextField(labelWithString: tr("O TecTec precisa ouvir o teclado"))
        title.font = .systemFont(ofSize: 17, weight: .semibold)

        let body = NSTextField(wrappingLabelWithString:
            tr("Para tocar o som de cada tecla, o macOS pede a permissão “Monitoramento de Entrada”.") + "\n\n" +
            tr("O TecTec só vê qual tecla foi apertada, na hora, para tocar o som. Ele não grava, não guarda e não envia o que você digita. Campos de senha nem chegam ao app."))
        body.font = .systemFont(ofSize: 13)
        body.textColor = .secondaryLabelColor
        body.preferredMaxLayoutWidth = 340

        let steps = NSTextField(wrappingLabelWithString: tr("Em Ajustes, ligue o TecTec na lista. O som começa sozinho em seguida."))
        steps.font = .systemFont(ofSize: 12)
        steps.textColor = .secondaryLabelColor
        steps.preferredMaxLayoutWidth = 340

        let later = NSButton(title: tr("Agora não"), target: self, action: #selector(close))
        later.keyEquivalent = "\u{1b}"
        let open = NSButton(title: tr("Abrir Ajustes"), target: self, action: #selector(openTapped))
        open.keyEquivalent = "\r"
        open.bezelColor = .controlAccentColor
        let buttons = NSStackView(views: [later, open])
        buttons.spacing = 8

        let stack = NSStackView(views: [icon, title, body, steps, buttons])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 12
        stack.setCustomSpacing(18, after: steps)
        stack.edgeInsets = NSEdgeInsets(top: 28, left: 28, bottom: 22, right: 28)
        title.alignment = .center; body.alignment = .center; steps.alignment = .center

        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 320),
                         styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.title = tr("Permissão do TecTec")
        w.isReleasedWhenClosed = false
        w.contentView = stack
        w.delegate = self
        w.center()
        window = w
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
    }

    @objc private func openTapped() { openSettings() }
    @objc func close() { window?.close() }

    func windowWillClose(_ notification: Notification) { window = nil }
}
