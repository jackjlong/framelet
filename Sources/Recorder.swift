import AVFoundation
import ScreenCaptureKit
import SwiftUI

// ScreenCaptureKit can omit newly created panels from a window snapshot.
enum CapturePlan: Equatable {
  case excludeApp, excludePanel, hidePanel

  static func choose(appListed: Bool, camera: Bool, bubbleListed: Bool, panelListed: Bool) -> Self {
    if appListed && (!camera || bubbleListed) { return .excludeApp }
    return panelListed ? .excludePanel : .hidePanel
  }
}

@MainActor
final class Recorder: NSObject, ObservableObject, SCStreamDelegate, SCRecordingOutputDelegate {
  enum Phase: Equatable {
    case idle, preparing, choosing
    case counting(Int)
    case starting, recording, saving
  }
  @Published var phase = Phase.idle
  @Published var fps = UserDefaults.standard.integer(forKey: "fps") == 60 ? 60 : 30 {
    didSet { UserDefaults.standard.set(fps, forKey: "fps") }
  }
  @Published var shortcut =
    Shortcut(rawValue: UserDefaults.standard.string(forKey: "shortcut") ?? "") ?? .record
  {
    didSet { configureShortcut() }
  }
  @Published var shortcutAvailable = true
  private lazy var hotkey = GlobalShortcut { [weak self] in self?.toggleRecording() }
  private var controls: StopPanel?

  func configureShortcut() {
    shortcutAvailable = hotkey.register(shortcut)
    UserDefaults.standard.set(shortcut.rawValue, forKey: "shortcut")
  }

  func toggleRecording() {
    switch phase {
    case .idle where sharing == nil:
      present()
      start()
    case .counting, .choosing: cancel()
    case .recording: stop()
    default: break
    }
  }

  @Published var mic = true
  @Published var camera = true
  @Published var sound = true
  static let systemPicker: CGDirectDisplayID = 0
  private let picker = DisplayPicker()
  @Published var display =
    CGPreflightScreenCaptureAccess() ? CGMainDisplayID() : Recorder.systemPicker
  @Published var screens = NSScreen.screens
  @Published var movies: [URL] = []
  @Published var message = ""
  @Published var sharing: URL?
  @Published var fallback: URL?
  weak var window: NSWindow?
  private var stream: SCStream?
  private var output: SCRecordingOutput?
  private var bubble: Bubble?
  private var file: URL?
  private var timer: Timer?
  private var status: NSStatusItem?
  private var preparation: Task<Void, Never>?

  func refresh() {
    screens = NSScreen.screens
    if display != Self.systemPicker && !screens.contains(where: { $0.displayID == display }) {
      display = CGMainDisplayID()
    }
    let files = try? FileManager.default.contentsOfDirectory(
      at: Library.folder, includingPropertiesForKeys: [.fileSizeKey])
    movies = (files ?? []).filter {
      $0.pathExtension == "mp4"
        && ((try? $0.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) > 0
    }.sorted { $0.lastPathComponent > $1.lastPathComponent }
  }

  func reopen() {
    switch phase {
    case .recording: stop()
    case .starting, .saving: break
    default: present()
    }
  }

  func present() {
    NSApp.activate(ignoringOtherApps: true)
    window?.makeKeyAndOrderFront(nil)
    refresh()
  }

  func share(_ url: URL) {
    guard sharing == nil else { return }
    sharing = url
    fallback = nil
    message = "Uploading to iCloud Drive…"
    let copy = Library.shared.appendingPathComponent(UUID().uuidString + ".mp4")
    Task {
      defer { sharing = nil }
      do {
        let (link, expiry) = try await Library.publish(url, copy: copy)
        NSPasteboard.general.clearContents()
        guard NSPasteboard.general.setString(link.absoluteString, forType: .string) else {
          throw Problem("Clipboard unavailable.")
        }
        message =
          "Link copied"
          + (expiry.map { " · Expires " + $0.formatted() } ?? " · Temporary iCloud link")
      } catch {
        message = error.localizedDescription
        if FileManager.default.fileExists(atPath: copy.path) { fallback = copy }
      }
    }
  }

  func start() {
    guard phase == .idle else { return }
    phase = .preparing
    message = ""
    fallback = nil
    preparation = Task { [self] in
      do {
        // Never enumerate windows when the app lacks persistent capture access.
        // The system picker grants a filter for the display the user approves.
        var selected: SCContentFilter?
        if display == Self.systemPicker || !CGPreflightScreenCaptureAccess() {
          display = Self.systemPicker
          phase = .choosing
          selected = try await picker.choose()
          try Task.checkCancellation()
          phase = .preparing
        }
        var screenID = display
        if let selected {
          if #available(macOS 15.2, *), let chosen = selected.includedDisplays.first {
            screenID = chosen.displayID
          } else {
            screenID =
              NSScreen.screens.first { CGDisplayBounds($0.displayID) == selected.contentRect }?
              .displayID ?? CGMainDisplayID()
          }
        }
        guard let screen = NSScreen.screens.first(where: { $0.displayID == screenID }) else {
          throw Problem("Select a connected display.")
        }
        if mic {
          guard await AVCaptureDevice.requestAccess(for: .audio),
            AVCaptureDevice.default(for: .audio) != nil
          else {
            throw Problem(
              "Allow Microphone in System Settings → Privacy & Security or turn it off.")
          }
        }
        if camera {
          guard await AVCaptureDevice.requestAccess(for: .video) else {
            throw Problem("Allow Camera in System Settings → Privacy & Security or turn it off.")
          }
        }
        try Task.checkCancellation()
        if camera {
          bubble = try Bubble(screen: screen)
          try await bubble?.show()
        }
        let filter: SCContentFilter
        if let selected {
          filter = selected
          // Keep the picker’s authorized filter intact. Never create an overlay for it.
        } else {
          let panel = StopPanel(screen: screen, shortcut: shortcutAvailable ? shortcut : .off) {
            [weak self] in self?.stop()
          }
          // Prefer excluding Framelet as a whole, with only the webcam allowed back in.
          // Query at normal level because high-level panels can be absent from the list.
          panel.level = .normal
          panel.orderFrontRegardless()
          let panelID = CGWindowID(panel.windowNumber)
          let bubbleID = bubble?.windowID
          var snapshot: SCShareableContent?
          for delay in [80, 160, 300] {
            try await Task.sleep(for: .milliseconds(delay))
            let content = try await SCShareableContent.excludingDesktopWindows(
              false, onScreenWindowsOnly: false)
            snapshot = content
            if content.windows.contains(where: { $0.windowID == panelID })
              || (content.applications.contains(where: { $0.processID == getpid() })
                && (!camera || content.windows.contains(where: { $0.windowID == bubbleID })))
            {
              break
            }
          }
          panel.orderOut(nil)
          panel.level = .statusBar
          guard let content = snapshot,
            let target = content.displays.first(where: { $0.displayID == display })
          else {
            throw Problem("Display disconnected.")
          }
          let ownApps = content.applications.filter { $0.processID == getpid() }
          let cameraWindows = content.windows.filter { $0.windowID == bubbleID }
          let stopWindows = content.windows.filter { $0.windowID == panelID }
          switch CapturePlan.choose(
            appListed: !ownApps.isEmpty, camera: camera,
            bubbleListed: !cameraWindows.isEmpty, panelListed: !stopWindows.isEmpty)
          {
          case .excludeApp:
            controls = panel
            filter = SCContentFilter(
              display: target, excludingApplications: ownApps, exceptingWindows: cameraWindows)
          case .excludePanel:
            controls = panel
            filter = SCContentFilter(display: target, excludingWindows: stopWindows)
          case .hidePanel:
            filter = SCContentFilter(display: target, excludingWindows: [])
          }
        }
        let size = filter.contentRect.size
        guard size.width > 0, size.height > 0 else {
          throw Problem("This display has no capture area.")
        }
        let config = SCStreamConfiguration()
        let scale = min(
          screen.backingScaleFactor, 3840 / size.width, 2160 / size.height)
        config.width = Int(size.width * scale) / 2 * 2
        config.height = Int(size.height * scale) / 2 * 2
        config.minimumFrameInterval = CMTime(value: 1, timescale: Int32(fps))
        config.showsCursor = true
        config.capturesAudio = sound
        config.captureMicrophone = mic
        let capture = SCStream(filter: filter, configuration: config, delegate: self)
        let settings = SCRecordingOutputConfiguration()
        settings.outputURL = try Library.newMovie()
        file = settings.outputURL
        let writer = SCRecordingOutput(configuration: settings, delegate: self)
        try capture.addRecordingOutput(writer)
        stream = capture
        output = writer
        for i in (1...3).reversed() {
          phase = .counting(i)
          try await Task.sleep(for: .seconds(1))
        }
        phase = .starting
        window?.orderOut(nil)
        try await Task.sleep(for: .milliseconds(250))
        try await capture.startCapture()
      } catch {
        if (error as NSError).domain == SCStreamErrorDomain && (error as NSError).code == -3801 {
          display = Self.systemPicker
          finish("Screen access denied. Start again to choose a display in the macOS picker.")
        } else {
          finish(error is CancellationError ? "" : error.localizedDescription)
        }
      }
    }
  }

  func cancel() {
    preparation?.cancel()
    if phase == .choosing { picker.end() }
  }

  nonisolated func recordingOutputDidStartRecording(_ recordingOutput: SCRecordingOutput) {
    Task { @MainActor in
      guard self.output === recordingOutput, phase == .starting else { return }
      phase = .recording
      controls?.orderFrontRegardless()
      let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
      status = item
      item.button?.target = self
      item.button?.action = #selector(stop)
      item.button?.setAccessibilityLabel("Stop and save recording")
      item.button?.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
      item.button?.title = "00:00"
      let start = Date()
      timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
        MainActor.assumeIsolated {
          let s = Int(Date().timeIntervalSince(start))
          self.status?.button?.title = String(format: "%02d:%02d", s / 60, s % 60)
        }
      }
    }
  }

  @objc func stop() {
    guard phase == .recording, let capture = stream else { return }
    phase = .saving
    controls?.orderOut(nil)
    timer?.invalidate()
    Task {
      do { try await capture.stopCapture() } catch {
        if stream === capture { finish(error.localizedDescription) }
      }
    }
  }

  nonisolated func recordingOutputDidFinishRecording(_ recordingOutput: SCRecordingOutput) {
    Task { @MainActor in
      guard self.output === recordingOutput else { return }
      let saved = file
      finish("")
      message =
        movies.contains(where: { $0 == saved }) ? "Saved to Movies/Framelet" : "No video was saved."
    }
  }

  nonisolated func recordingOutput(
    _ recordingOutput: SCRecordingOutput, didFailWithError error: Error
  ) {
    Task { @MainActor in
      if self.output === recordingOutput { finish(error.localizedDescription) }
    }
  }

  nonisolated func stream(_ stream: SCStream, didStopWithError error: Error) {
    Task { @MainActor in
      if self.stream === stream { finish(error.localizedDescription) }
    }
  }

  private func finish(_ notice: String) {
    if let status { NSStatusBar.system.removeStatusItem(status) }
    timer?.invalidate()
    status = nil
    controls?.orderOut(nil)
    controls = nil
    bubble?.hide()
    bubble = nil
    if phase != .saving { stream?.stopCapture(completionHandler: nil) }
    stream = nil
    output = nil
    file = nil
    picker.end()
    phase = .idle
    message = notice
    present()
  }
}

extension NSScreen {
  var displayID: CGDirectDisplayID {
    deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? UInt32 ?? 0
  }
}
