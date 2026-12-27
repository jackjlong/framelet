import AVFoundation
import ScreenCaptureKit
import SwiftUI

@MainActor
final class Recorder: NSObject, ObservableObject, SCStreamDelegate, SCRecordingOutputDelegate {
  enum Phase: Equatable {
    case idle, preparing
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
    case .counting: cancel()
    case .recording: stop()
    default: break
    }
  }

  @Published var mic = true
  @Published var camera = true
  @Published var sound = true
  @Published var display = CGMainDisplayID()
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
    if !screens.contains(where: { $0.displayID == display }) { display = CGMainDisplayID() }
    let files = try? FileManager.default.contentsOfDirectory(
      at: Library.folder, includingPropertiesForKeys: [.fileSizeKey])
    movies = (files ?? []).filter {
      $0.pathExtension == "mp4"
        && ((try? $0.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) > 0
    }.sorted { $0.lastPathComponent > $1.lastPathComponent }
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
        guard let screen = screens.first(where: { $0.displayID == display }) else {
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
        let panel = StopPanel(screen: screen, shortcut: shortcutAvailable ? shortcut : .off) {
          [weak self] in self?.stop()
        }
        controls = panel
        // Register the panel with WindowServer before looking up its capture ID.
        panel.orderFrontRegardless()
        let content = try await SCShareableContent.excludingDesktopWindows(
          false, onScreenWindowsOnly: true)
        panel.orderOut(nil)
        guard
          let controlWindow = content.windows.first(where: {
            $0.windowID == CGWindowID(panel.windowNumber)
          })
        else {
          throw Problem("Couldn’t exclude the Stop control from capture. Try starting again.")
        }
        guard let target = content.displays.first(where: { $0.displayID == display }) else {
          throw Problem("Display disconnected.")
        }
        try Task.checkCancellation()
        if camera {
          bubble = try Bubble(screen: screen)
          try await bubble?.show()
        }
        let config = SCStreamConfiguration()
        let scale = min(
          screen.backingScaleFactor, 3840 / CGFloat(target.width), 2160 / CGFloat(target.height))
        config.width = Int(CGFloat(target.width) * scale) / 2 * 2
        config.height = Int(CGFloat(target.height) * scale) / 2 * 2
        config.minimumFrameInterval = CMTime(value: 1, timescale: Int32(fps))
        config.showsCursor = true
        config.capturesAudio = sound
        config.captureMicrophone = mic
        let filter = SCContentFilter(display: target, excludingWindows: [controlWindow])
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
        finish(error is CancellationError ? "" : error.localizedDescription)
      }
    }
  }

  func cancel() { preparation?.cancel() }

  nonisolated func recordingOutputDidStartRecording(_ recordingOutput: SCRecordingOutput) {
    Task { @MainActor in
      guard self.output === recordingOutput, phase == .starting else { return }
      phase = .recording
      controls?.orderFrontRegardless()
      let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
      status = item
      item.button?.target = self
      item.button?.action = #selector(stop)
      item.button?.title = " ⏹ Stop 00:00 "
      let start = Date()
      timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
        MainActor.assumeIsolated {
          let s = Int(Date().timeIntervalSince(start))
          self.status?.button?.title = String(format: " ⏹ Stop %02d:%02d ", s / 60, s % 60)
        }
      }
    }
  }

  @objc func stop() {
    guard phase == .recording, let capture = stream else { return }
    phase = .saving
    controls?.orderOut(nil)
    timer?.invalidate()
    status?.button?.title = " Saving… "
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
