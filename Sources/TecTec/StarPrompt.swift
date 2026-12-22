import AppKit

/// Asks for a star on GitHub, at most three times in all and 30 days apart (same rules as Legroom).
/// TecTec can't see whether someone starred the repository (that would need
/// their GitHub sign-in), so it stops asking once they press "Dar uma estrela"
/// or "Já dei". The first day of use is left alone.
///
/// TecTec lives in the menu bar and the person is usually typing in another
/// app, so the question only comes right after they close TecTec's menu: never
/// in the middle of typing, where a keystroke could press a button by accident.
enum StarPrompt {
    static let repository = URL(string: "https://github.com/rafabittt/tectec")!

    private static let firstSeenKey = "starPrompt.firstSeen"
    private static let lastShownKey = "starPrompt.lastShown"
    private static let timesShownKey = "starPrompt.timesShown"
    private static let doneKey = "starPrompt.done"
    /// `--star-prompt` on the command line: shows it the next time the menu closes, ignoring the rules.
    private static let forced = CommandLine.arguments.contains("--star-prompt")
    private static var shownThisRun = false

    /// Starts counting the first day of use. Call at launch.
    static func noteLaunch(now: Date = .now) {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: firstSeenKey) == nil { defaults.set(now, forKey: firstSeenKey) }
    }

    /// Call when TecTec's menu closes. `canShow` is checked again just before
    /// showing (no permission problem, no other TecTec window open).
    static func showIfDue(canShow: @escaping () -> Bool) {
        guard forced ? !shownThisRun : isDue() else { return }
        // A moment after the menu closes, so the chosen menu item runs first.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            guard forced ? !shownThisRun : isDue(), canShow() else { return }
            shownThisRun = true
            show()
        }
    }

    private static func isDue(now: Date = .now) -> Bool {
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: doneKey) { return false }
        guard let firstSeen = defaults.object(forKey: firstSeenKey) as? Date else {
            defaults.set(now, forKey: firstSeenKey)
            return false
        }
        let lastShown = defaults.object(forKey: lastShownKey) as? Date
        return StarPromptSchedule.isDue(firstSeen: firstSeen, lastShown: lastShown,
                                        timesShown: StarPromptSchedule.timesShown(saved: defaults.object(forKey: timesShownKey) as? Int,
                                                                                                  firstSeen: firstSeen, lastShown: lastShown),
                                        now: now)
    }

    private static func show() {
        let defaults = UserDefaults.standard
        let before = StarPromptSchedule.timesShown(saved: defaults.object(forKey: timesShownKey) as? Int,
                                                   firstSeen: defaults.object(forKey: firstSeenKey) as? Date,
                                                   lastShown: defaults.object(forKey: lastShownKey) as? Date)
        defaults.set(before + 1, forKey: timesShownKey)
        defaults.set(Date.now, forKey: lastShownKey)

        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = tr("Curtindo o TecTec?")
        alert.informativeText = tr("O TecTec é grátis e de código aberto. Uma estrela no GitHub ajuda mais gente a encontrá-lo.")
        alert.addButton(withTitle: tr("Dar uma estrela no GitHub"))
        alert.addButton(withTitle: tr("Agora não"))
        alert.addButton(withTitle: tr("Já dei"))

        switch alert.runModal() {
        case .alertFirstButtonReturn:
            UserDefaults.standard.set(true, forKey: doneKey)
            NSWorkspace.shared.open(repository)
        case .alertThirdButtonReturn:
            UserDefaults.standard.set(true, forKey: doneKey)
        default:
            break   // Agora não: asks again in 30 days, three times in all
        }
    }
}
