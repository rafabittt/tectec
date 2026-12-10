import AppKit
import Sparkle

/// Shows a new version inside TecTec itself (first item of the menu and a dot on
/// the menu bar icon) instead of Sparkle popping its own window in the middle of typing.
///
/// Two states, both through Sparkle's public delegate API:
/// - available: the daily check found a version. Sparkle's "gentle reminders" let
///   TecTec show it; the menu item then calls `checkForUpdates()`, which brings up
///   Sparkle's window for that version (download, install and relaunch).
/// - ready: Sparkle already downloaded it in the background (only when the person
///   chose "download and install automatically"). The menu item installs it and
///   relaunches TecTec at once. Quitting TecTec also installs it.
///
/// `TECTEC_FAKE_UPDATE=1.0.9` in the environment shows the notice with that version
/// (for screenshots; nothing is installed). Add `TECTEC_FAKE_UPDATE_READY=1` for the ready state.
final class UpdateNotice: NSObject, SPUUpdaterDelegate, SPUStandardUserDriverDelegate {
    /// Called on the main thread whenever the notice appears, changes or goes away.
    var onChange: (() -> Void)?

    /// Version found by a scheduled check that TecTec is showing on its own.
    private var availableVersion: String?
    /// Version already downloaded, with Sparkle's block that installs it and relaunches.
    private var readyVersion: String?
    private var installNow: (() -> Void)?

    override init() {
        let env = ProcessInfo.processInfo.environment
        if let fake = env["TECTEC_FAKE_UPDATE"]?.trimmingCharacters(in: .whitespaces), !fake.isEmpty {
            if env["TECTEC_FAKE_UPDATE_READY"] == "1" { readyVersion = fake } else { availableVersion = fake }
        }
        super.init()
    }

    /// Version to show in the menu, or nil when there's nothing to show.
    var version: String? { readyVersion ?? availableVersion }
    /// The update is downloaded: the action installs and relaunches without another window.
    var isReady: Bool { readyVersion != nil }

    /// What the menu item does. Returns false when Sparkle has to show its own window
    /// (the caller then runs `checkForUpdates()`).
    func installIfReady() -> Bool {
        guard let installNow else { return false }
        installNow()
        return true
    }

    private func changed() {
        if Thread.isMainThread { onChange?() } else { DispatchQueue.main.async { self.onChange?() } }
    }

    private static func displayVersion(_ item: SUAppcastItem) -> String {
        item.displayVersionString.isEmpty ? item.versionString : item.displayVersionString
    }

    // MARK: - SPUStandardUserDriverDelegate (gentle reminders)

    var supportsGentleScheduledUpdateReminders: Bool { true }

    /// Scheduled checks: TecTec shows the notice itself, no Sparkle window over what the person is typing.
    func standardUserDriverShouldHandleShowingScheduledUpdate(_ update: SUAppcastItem, andInImmediateFocus immediateFocus: Bool) -> Bool {
        false
    }

    func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState) {
        // "Procurar atualizações…" (user-initiated): Sparkle's window is already on screen.
        guard !handleShowingUpdate else { return }
        availableVersion = Self.displayVersion(update)
        changed()
    }

    func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        guard availableVersion != nil else { return }
        availableVersion = nil
        changed()
    }

    func standardUserDriverWillFinishUpdateSession() {
        guard availableVersion != nil else { return }
        availableVersion = nil
        changed()
    }

    // MARK: - SPUUpdaterDelegate

    /// Downloaded in the background: keep Sparkle's block so one click installs and relaunches.
    func updater(_ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem, immediateInstallationBlock immediateInstallHandler: @escaping () -> Void) -> Bool {
        readyVersion = Self.displayVersion(item)
        installNow = immediateInstallHandler
        changed()
        return true
    }
}
