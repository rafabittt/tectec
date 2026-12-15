import AppKit
import ServiceManagement
import Sparkle

final class Settings {
    private let d = UserDefaults.standard
    init() {
        d.register(defaults: [
            "enabled": true, "profile": SwitchInfo.defaultID, "spatial": true, "headphones": false,
            "pitch": true, "upSounds": true, "ignoreRepeats": true, "fixedVolume": true,
        ])
    }
    var enabled: Bool { get { d.bool(forKey: "enabled") } set { d.set(newValue, forKey: "enabled") } }
    var profile: String { get { d.string(forKey: "profile") ?? SwitchInfo.defaultID } set { d.set(newValue, forKey: "profile") } }
    /// Volume do TecTec (0…1 na escala em dB). Migra o "volume" linear da 1.0.0.
    var volumeLevel: Float {
        get {
            if d.object(forKey: "volumeLevel") != nil { return d.float(forKey: "volumeLevel") }
            if d.object(forKey: "volume") != nil { return Volume.level(fromLinear: d.float(forKey: "volume")) }
            return Volume.unity
        }
        set { d.set(newValue, forKey: "volumeLevel") }
    }
    /// O TecTec compensa as mudanças no volume do Mac para soar sempre igual.
    var fixedVolume: Bool { get { d.bool(forKey: "fixedVolume") } set { d.set(newValue, forKey: "fixedVolume") } }
    /// Volume do Mac (dB) de referência: o TecTec soa como se o Mac estivesse sempre nesse volume.
    var volumeAnchorDB: Float? {
        get { d.object(forKey: "volumeAnchorDB") == nil ? nil : d.float(forKey: "volumeAnchorDB") }
        set { if let v = newValue { d.set(v, forKey: "volumeAnchorDB") } else { d.removeObject(forKey: "volumeAnchorDB") } }
    }
    var spatial: Bool { get { d.bool(forKey: "spatial") } set { d.set(newValue, forKey: "spatial") } }
    var headphones: Bool { get { d.bool(forKey: "headphones") } set { d.set(newValue, forKey: "headphones") } }
    var pitch: Bool { get { d.bool(forKey: "pitch") } set { d.set(newValue, forKey: "pitch") } }
    var upSounds: Bool { get { d.bool(forKey: "upSounds") } set { d.set(newValue, forKey: "upSounds") } }
    var ignoreRepeats: Bool { get { d.bool(forKey: "ignoreRepeats") } set { d.set(newValue, forKey: "ignoreRepeats") } }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settings = Settings()
    private let sound = SoundEngine()
    private let keys = KeyMonitor()
    private let systemVolume = SystemVolume()
    private var statusItem: NSStatusItem!
    private var retryTimer: Timer?
    private lazy var permissionWindow = PermissionWindow { [weak self] in self?.openPermissions() }
    private var previewWork: [DispatchWorkItem] = []
    /// Versão nova encontrada pelo Sparkle, mostrada no próprio menu (e um ponto no ícone).
    private let updateNotice = UpdateNotice()
    /// Atualizações via Sparkle: lê appcast.xml no GitHub e verifica sozinho (1x por dia).
    private let updater: SPUStandardUpdaterController
    private var updateDot: NSView?

    override init() {
        updater = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: updateNotice, userDriverDelegate: updateNotice)
        super.init()
    }

    func applicationDidFinishLaunching(_ note: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        updateNotice.onChange = { [weak self] in self?.updateIcon() }
        updateIcon()

        sound.level = settings.volumeLevel
        systemVolume.onChange = { [weak self] in self?.updateCompensation() }
        systemVolume.onDeviceChange = { [weak self] in self?.resetVolumeAnchor() }
        updateCompensation()
        sound.spatial = settings.spatial
        sound.headphones = settings.headphones
        sound.pitchVariation = settings.pitch
        keys.ignoreRepeats = settings.ignoreRepeats
        loadProfile(settings.profile, preview: false)

        keys.onKey = { [weak self] code, down in
            guard let self, self.settings.enabled else { return }
            if !down && !self.settings.upSounds { return }
            self.sound.play(keyCode: code, isDown: down)
        }
        startMonitoring()
        StarPrompt.noteLaunch()
    }

    // MARK: - Permissão / monitor

    private func startMonitoring() {
        if keys.start() { retryTimer?.invalidate(); retryTimer = nil; updateIcon(); return }
        // explain first; the system prompt comes from the window's "Abrir Ajustes" button
        if !KeyMonitor.hasPermission { permissionWindow.show() }
        retryTimer?.invalidate()
        retryTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            guard let self else { return }
            if self.keys.start() {
                self.retryTimer?.invalidate(); self.retryTimer = nil; self.updateIcon()
                self.permissionWindow.close()
            }
        }
    }

    private func updateIcon() {
        let img: NSImage?
        if keys.isRunning {
            img = Self.menuBarIcon
        } else {
            img = NSImage(systemSymbolName: "exclamationmark.triangle", accessibilityDescription: tr("TecTec sem permissão"))
            img?.isTemplate = true
        }
        statusItem.button?.image = img
        statusItem.button?.appearsDisabled = !settings.enabled
        // the dimmed icon alone says nothing to VoiceOver
        var label = !keys.isRunning ? tr("TecTec, sem permissão") : (settings.enabled ? "TecTec" : tr("TecTec, sons desativados"))
        if updateNotice.version != nil { label += tr(", atualização disponível") }
        statusItem.button?.setAccessibilityLabel(label)
        updateUpdateDot()
    }

    /// Small yellow dot (the Ç key colour) at the top right of the menu bar icon while an update waits.
    private func updateUpdateDot() {
        guard let button = statusItem.button else { return }
        guard updateNotice.version != nil else { updateDot?.removeFromSuperview(); updateDot = nil; return }
        if updateDot == nil {
            let dot = NSView()
            dot.wantsLayer = true
            dot.layer?.backgroundColor = Self.accent.cgColor
            dot.layer?.cornerRadius = 3.5
            dot.layer?.borderWidth = 1
            dot.layer?.borderColor = NSColor.black.withAlphaComponent(0.35).cgColor
            button.addSubview(dot)
            updateDot = dot
        }
        let size: CGFloat = 7
        let b = button.bounds
        // icon is 18 pt, centred: the dot sits on its top-right corner
        let x = b.midX + 9 - size + 1.5
        let y = button.isFlipped ? b.midY - 9 - 1.5 : b.midY + 9 - size + 1.5
        updateDot?.frame = NSRect(x: x, y: y, width: size, height: size)
    }

    /// TecTec's one bright colour: the yellow of the Ç key (#FFD43B).
    static let accent = NSColor(srgbRed: 1, green: 0xD4 / 255.0, blue: 0x3B / 255.0, alpha: 1)

    /// Ícone da barra de menus: tecla com Ç, desenhada como template (segue modo claro/escuro).
    static let menuBarIcon: NSImage = {
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { rect in
            let key = rect.insetBy(dx: 1.4, dy: 1.4)
            let path = NSBezierPath(roundedRect: key, xRadius: 4.2, yRadius: 4.2)
            path.lineWidth = 1.6
            NSColor.black.setStroke()
            path.stroke()
            let font = NSFont.systemFont(ofSize: 10.5, weight: .bold)
            let str = NSAttributedString(string: "Ç", attributes: [.font: font, .foregroundColor: NSColor.black])
            let size = str.size()
            str.draw(at: NSPoint(x: rect.midX - size.width / 2, y: rect.midY - font.capHeight / 2 + font.descender + 0.8))
            return true
        }
        img.isTemplate = true
        img.accessibilityDescription = "TecTec"
        return img
    }()

    // MARK: - Volume independente do Mac

    /// Cancela a mudança do volume do Mac: se ele subiu 10 dB, o TecTec abaixa 10 dB (e vice-versa,
    /// até o limite do reforço). Com o Mac no mudo não há o que fazer, então nada muda.
    private func updateCompensation() {
        guard settings.fixedVolume else { sound.compensationDB = 0; return }
        guard let now = systemVolume.decibels else { return }
        let anchor = settings.volumeAnchorDB ?? now
        if settings.volumeAnchorDB == nil { settings.volumeAnchorDB = now }
        sound.compensationDB = anchor - now
    }

    /// Volume de referência = o volume atual do Mac (o TecTec fica como está agora).
    private func resetVolumeAnchor() {
        settings.volumeAnchorDB = systemVolume.decibels
        updateCompensation()
    }

    // MARK: - Sons

    private func loadProfile(_ id: String, preview: Bool) {
        if id.hasPrefix("pack:") {
            let name = String(id.dropFirst(5))
            let dir = CustomPacks.folder.appendingPathComponent(name)
            do {
                sound.bank = try CustomPacks.load(dir)
            } catch {
                alert(tr("Não consegui carregar o pacote “%@”", name), error.localizedDescription)
                loadProfile(SwitchInfo.defaultID, preview: false)
                return
            }
        } else {
            let info = SwitchInfo.byID(id) ?? SwitchInfo.byID(SwitchInfo.defaultID)!
            do {
                sound.bank = try SwitchBank.load(info)
            } catch {
                alert(tr("Não consegui carregar o switch “%@”", info.name), error.localizedDescription)
                return
            }
            settings.profile = info.id
            if preview { playPreview() }
            return
        }
        settings.profile = id
        if preview { playPreview() }
    }

    /// Mesma ideia do demo do site do Klack: digita uma palavra com down/up espaçados.
    private func playPreview() {
        previewWork.forEach { $0.cancel() }
        previewWork = []
        var t = 0.0
        for ch in "TECTEC BRASIL\n" {
            guard let code = ABNT2.letters[ch] else { continue }
            let down = DispatchWorkItem { [weak self] in self?.sound.play(keyCode: code, isDown: true) }
            let up = DispatchWorkItem { [weak self] in self?.sound.play(keyCode: code, isDown: false) }
            DispatchQueue.main.asyncAfter(deadline: .now() + t, execute: down)
            DispatchQueue.main.asyncAfter(deadline: .now() + t + 0.075, execute: up)
            previewWork += [down, up]
            t += ch == " " ? 0.32 : 0.16
        }
    }

    // MARK: - Menu

    /// The star question comes only here, right after the person used TecTec's menu.
    func menuDidClose(_ menu: NSMenu) {
        StarPrompt.showIfDue { [weak self] in
            guard let self, self.keys.isRunning, NSApp.modalWindow == nil else { return false }
            // no About panel or permission window open
            return !NSApp.windows.contains { $0.isVisible && $0.styleMask.contains(.titled) }
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        if let version = updateNotice.version {
            menu.addItem(updateItem(version))
            menu.addItem(.separator())
        }

        let header = NSMenuItem(title: keys.isRunning ? "TecTec · by rafabittt" : tr("TecTec — sem permissão"), action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        if !keys.isRunning {
            let allow = item(tr("Permitir “Monitoramento de Entrada”…"), #selector(openPermissions))
            allow.image = NSImage(systemSymbolName: "exclamationmark.triangle", accessibilityDescription: tr("Atenção"))
            menu.addItem(allow)
            menu.addItem(item(tr("Reiniciar TecTec"), #selector(relaunch)))
        }

        let toggle = item(tr("Sons ativados"), #selector(toggleEnabled), key: "")
        toggle.state = settings.enabled ? .on : .off
        menu.addItem(toggle)
        menu.addItem(.separator())

        for type in SwitchType.allCases {
            menu.addItem(sectionHeader(type.title))
            for p in SwitchInfo.all where p.type == type {
                let mi = item(p.name, #selector(selectProfile(_:)))
                mi.representedObject = p.id
                mi.state = settings.profile == p.id ? .on : .off
                mi.toolTip = p.sound
                let title = NSMutableAttributedString(string: p.name, attributes: [.font: NSFont.menuFont(ofSize: 0)])
                title.append(NSAttributedString(string: "  " + p.sound, attributes: [
                    .font: NSFont.menuFont(ofSize: NSFont.smallSystemFontSize), .foregroundColor: NSColor.secondaryLabelColor]))
                mi.attributedTitle = title
                mi.indentationLevel = 1
                menu.addItem(mi)
            }
        }
        menu.addItem(.separator())

        let packs = CustomPacks.list()
        let packsItem = NSMenuItem(title: tr("Pacotes personalizados"), action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for dir in packs {
            let id = "pack:" + dir.lastPathComponent
            let mi = item(dir.lastPathComponent, #selector(selectProfile(_:)))
            mi.representedObject = id
            mi.state = settings.profile == id ? .on : .off
            sub.addItem(mi)
        }
        if packs.isEmpty {
            let none = NSMenuItem(title: tr("Nenhum pacote ainda"), action: nil, keyEquivalent: "")
            none.isEnabled = false
            sub.addItem(none)
        }
        sub.addItem(.separator())
        sub.addItem(item(tr("Abrir pasta de pacotes…"), #selector(openPacks)))
        packsItem.submenu = sub
        menu.addItem(packsItem)
        menu.addItem(item(tr("Tocar prévia"), #selector(preview), key: "p"))

        menu.addItem(.separator())
        menu.addItem(volumeItem())
        // the slider inside a menu is hard to reach by keyboard or VoiceOver: same control as menu items
        menu.addItem(volumeStep(tr("Aumentar volume"), +1, NSUpArrowFunctionKey))
        menu.addItem(volumeStep(tr("Diminuir volume"), -1, NSDownArrowFunctionKey))

        let opts = NSMenuItem(title: tr("Opções"), action: nil, keyEquivalent: "")
        let om = NSMenu()
        om.addItem(check(tr("Áudio espacial (posição da tecla)"), settings.spatial, #selector(toggleSpatial)))
        let headphones = check(tr("Som 3D no fone de ouvido"), settings.headphones, #selector(toggleHeadphones))
        headphones.toolTip = tr("Com fone, o som parece vir do lugar da tecla, como num teclado de verdade (áudio 3D, HRTF).")
        om.addItem(headphones)
        let fixed = check(tr("Volume fixo (ignora o volume do Mac)"), settings.fixedVolume, #selector(toggleFixedVolume))
        fixed.toolTip = tr("O TecTec compensa quando você muda o volume do Mac, e o teclado continua soando igual. Ajuste o volume dele pela barra acima.")
        om.addItem(fixed)
        om.addItem(check(tr("Variação aleatória de tom"), settings.pitch, #selector(togglePitch)))
        om.addItem(check(tr("Som ao soltar a tecla"), settings.upSounds, #selector(toggleUp)))
        om.addItem(check(tr("Ignorar tecla segurada (repetição)"), settings.ignoreRepeats, #selector(toggleRepeats)))
        om.addItem(.separator())
        om.addItem(check(tr("Abrir ao iniciar o Mac"), SMAppService.mainApp.status == .enabled, #selector(toggleLogin)))
        opts.submenu = om
        menu.addItem(opts)

        menu.addItem(.separator())
        let upd = NSMenuItem(title: tr("Procurar atualizações…"), action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)), keyEquivalent: "")
        upd.target = updater
        menu.addItem(upd)
        menu.addItem(item(tr("Sobre o TecTec"), #selector(about)))
        menu.addItem(item(tr("Sair"), #selector(quit), key: "q"))
    }

    /// First item of the menu while a new version waits: one click updates and restarts TecTec.
    private func updateItem(_ version: String) -> NSMenuItem {
        // ready: installs right away; otherwise Sparkle's window opens (hence the "…")
        let title = updateNotice.isReady ? tr("Atualizar para a versão %@ e reiniciar", version)
                                         : tr("Atualizar para a versão %@ e reiniciar…", version)
        let mi = item(title, #selector(installUpdate))
        mi.attributedTitle = NSAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: NSFont.menuFont(ofSize: 0).pointSize, weight: .semibold)])
        if #available(macOS 14.4, *) {
            mi.subtitle = updateNotice.isReady ? tr("A versão nova já foi baixada") : tr("Há uma versão nova do TecTec")
        }
        let config = NSImage.SymbolConfiguration(pointSize: 16, weight: .regular, scale: .large)
            .applying(.init(paletteColors: [.black, Self.accent]))
        mi.image = NSImage(systemSymbolName: "arrow.down.circle.fill", accessibilityDescription: tr("Atualização"))?
            .withSymbolConfiguration(config)
        return mi
    }

    private func item(_ title: String, _ sel: Selector, key: String = "") -> NSMenuItem {
        let mi = NSMenuItem(title: title, action: sel, keyEquivalent: key)
        mi.target = self
        return mi
    }

    /// Section title in the menu (native section header on macOS 14+, a disabled item on 13).
    private func sectionHeader(_ title: String) -> NSMenuItem {
        if #available(macOS 14.0, *) { return .sectionHeader(title: title) }
        let mi = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        mi.isEnabled = false
        return mi
    }

    private func volumeStep(_ title: String, _ direction: Float, _ arrow: Int) -> NSMenuItem {
        let mi = item(title, #selector(stepVolume(_:)), key: String(Character(UnicodeScalar(arrow)!)))
        mi.keyEquivalentModifierMask = [.command]
        mi.tag = Int(direction)
        return mi
    }

    private func check(_ title: String, _ on: Bool, _ sel: Selector) -> NSMenuItem {
        let mi = item(title, sel)
        mi.state = on ? .on : .off
        return mi
    }

    private var volumeLabel: NSTextField?
    private var volumeSlider: NSSlider?
    private var lastVolumeTick = Date.distantPast

    private func volumeItem() -> NSMenuItem {
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 280, height: 30))
        let low = NSImageView(frame: NSRect(x: 16, y: 7, width: 16, height: 16))
        low.image = NSImage(systemSymbolName: "speaker.fill", accessibilityDescription: nil)
        low.contentTintColor = .secondaryLabelColor
        let slider = NSSlider(value: Double(settings.volumeLevel), minValue: 0, maxValue: 1, target: self, action: #selector(volumeChanged(_:)))
        slider.frame = NSRect(x: 38, y: 5, width: 172, height: 20)
        slider.isContinuous = true
        // marquinha no som original (100%)
        slider.numberOfTickMarks = 4
        slider.allowsTickMarkValuesOnly = false
        slider.toolTip = tr("Volume do TecTec. 100% = som original; acima disso o TecTec reforça o som. Com “Volume fixo” ligado, mudar o volume do Mac não altera o TecTec.")
        slider.setAccessibilityLabel(tr("Volume do TecTec"))
        slider.setAccessibilityValueDescription("\(Volume.percent(settings.volumeLevel))%")
        volumeSlider = slider
        let label = NSTextField(labelWithString: "\(Volume.percent(settings.volumeLevel))%")
        label.frame = NSRect(x: 214, y: 6, width: 52, height: 18)
        label.alignment = .right
        label.font = .monospacedDigitSystemFont(ofSize: NSFont.smallSystemFontSize, weight: .medium)
        label.textColor = .secondaryLabelColor
        volumeLabel = label
        view.addSubview(low); view.addSubview(slider); view.addSubview(label)
        let mi = NSMenuItem()
        mi.view = view
        return mi
    }

    // MARK: - Ações

    @objc private func installUpdate() {
        if updateNotice.installIfReady() { return }   // Sparkle installs and relaunches TecTec
        updater.updater.checkForUpdates()              // Sparkle's window for this version
    }
    @objc private func toggleEnabled() { settings.enabled.toggle(); updateIcon() }
    @objc private func selectProfile(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        loadProfile(id, preview: true)
    }
    @objc private func preview() { playPreview() }
    @objc private func volumeChanged(_ s: NSSlider) {
        settings.volumeLevel = s.floatValue
        sound.level = s.floatValue
        volumeLabel?.stringValue = "\(Volume.percent(s.floatValue))%"
        s.setAccessibilityValueDescription("\(Volume.percent(s.floatValue))%")
        // um "tec" enquanto arrasta, para ouvir o nível na hora
        if Date().timeIntervalSince(lastVolumeTick) > 0.12 {
            lastVolumeTick = Date()
            sound.play(keyCode: 40, isDown: true)
        }
    }
    /// ⌘↑ / ⌘↓ in the menu: 5% of the bar per step, with the same "tec" as dragging.
    @objc private func stepVolume(_ sender: NSMenuItem) {
        let v = min(1, max(0, settings.volumeLevel + Float(sender.tag) * 0.05))
        settings.volumeLevel = v
        sound.level = v
        volumeSlider?.floatValue = v
        volumeSlider?.setAccessibilityValueDescription("\(Volume.percent(v))%")
        volumeLabel?.stringValue = "\(Volume.percent(v))%"
        sound.play(keyCode: 40, isDown: true)
    }
    @objc private func toggleSpatial() { settings.spatial.toggle(); sound.spatial = settings.spatial }
    @objc private func toggleHeadphones() { settings.headphones.toggle(); sound.headphones = settings.headphones }
    @objc private func toggleFixedVolume() {
        settings.fixedVolume.toggle()
        if settings.fixedVolume { resetVolumeAnchor() } else { updateCompensation() }
    }
    @objc private func togglePitch() { settings.pitch.toggle(); sound.pitchVariation = settings.pitch }
    @objc private func toggleUp() { settings.upSounds.toggle() }
    @objc private func toggleRepeats() { settings.ignoreRepeats.toggle(); keys.ignoreRepeats = settings.ignoreRepeats }
    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            alert(tr("Não deu para alterar a abertura automática"), tr("Mova o TecTec.app para a pasta Aplicativos e tente de novo.") + "\n\n" + error.localizedDescription)
        }
    }
    @objc private func openPacks() { NSWorkspace.shared.open(CustomPacks.folder) }
    @objc private func openPermissions() {
        KeyMonitor.requestPermission()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }
    @objc private func relaunch() {
        let path = Bundle.main.bundlePath
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "sleep 0.6; /usr/bin/open \"$0\"", path]
        try? p.run()
        NSApp.terminate(nil)
    }
    @objc private func about() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "TecTec",
            .credits: Self.aboutCredits,
        ])
    }

    /// Credits with the system's small font and label colour (readable in dark mode) and a real link to kbsim.
    static var aboutCredits: NSAttributedString {
        let base: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
                                                   .foregroundColor: NSColor.labelColor]
        let text = NSMutableAttributedString(string: tr("Som de teclado mecânico em cada tecla, feito para o layout ABNT2.\nSons: gravações reais de switches do projeto "), attributes: base)
        var link = base
        link[.link] = URL(string: "https://github.com/tplai/kbsim")!
        text.append(NSAttributedString(string: "kbsim", attributes: link))
        text.append(NSAttributedString(string: tr(", licença MIT, © Thomas Lai.") + "\n\nby ", attributes: base))
        var dev = base
        dev[.link] = URL(string: "https://github.com/rafabittt")!
        text.append(NSAttributedString(string: "rafabittt", attributes: dev))
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        text.addAttribute(.paragraphStyle, value: style, range: NSRange(location: 0, length: text.length))
        return text
    }
    @objc private func quit() { NSApp.terminate(nil) }

    private func alert(_ title: String, _ text: String) {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text
        a.runModal()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
