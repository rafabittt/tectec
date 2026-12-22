import AppKit

/// The volume line of the menu: speaker, slider and percentage, from the column where the menu's
/// texts start to its right margin, with a mark where the sound is the original (100%).
final class VolumeRow: NSView {
    private let icon = NSImageView()
    private let slider: NSSlider
    private let label: NSTextField
    private let mark = NSBox()
    /// Where the menu's texts start; it moves when no item of the same group has a ✓.
    var textColumn: CGFloat = 30 { didSet { needsLayout = true } }

    init(slider: NSSlider, label: NSTextField) {
        self.slider = slider
        self.label = label
        super.init(frame: NSRect(x: 0, y: 0, width: 280, height: 30))
        autoresizingMask = .width   // the menu makes the row as wide as itself
        icon.image = NSImage(systemSymbolName: "speaker.fill", accessibilityDescription: nil)
        icon.contentTintColor = .secondaryLabelColor
        icon.setAccessibilityElement(false)
        mark.boxType = .custom
        mark.borderWidth = 0
        mark.cornerRadius = 1
        mark.fillColor = .secondaryLabelColor
        mark.setAccessibilityElement(false)
        [icon, mark, slider, label].forEach(addSubview)
    }

    required init?(coder: NSCoder) { nil }

    override func layout() {
        super.layout()
        let left = textColumn, right = bounds.width - 18
        icon.frame = NSRect(x: left, y: 7, width: 16, height: 16)
        label.frame = NSRect(x: right - 44, y: 6, width: 44, height: 18)
        slider.frame = NSRect(x: left + 20, y: 3, width: right - 44 - left - 28, height: 24)
        guard let cell = slider.cell as? NSSliderCell else { return }
        // the knob's centre travels inside the bar, half a knob away from each end
        let knob = cell.knobRect(flipped: slider.isFlipped).width, bar = cell.barRect(flipped: slider.isFlipped)
        let x = slider.frame.minX + bar.minX + knob / 2 + (bar.width - knob) * CGFloat(Volume.unity)
        mark.frame = NSRect(x: x - 1, y: 1, width: 2, height: 5)
    }
}
