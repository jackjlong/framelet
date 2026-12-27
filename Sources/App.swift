import SwiftUI

let coral = Color(red: 1, green: 0.42, blue: 0.36)
private struct RecordStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.foregroundStyle(.white).padding(.vertical, 7)
      .background(Color(red: 0.86, green: 0.17, blue: 0.19).gradient, in: Capsule())
      .overlay(Capsule().strokeBorder(.white.opacity(0.18)))
      .opacity(configuration.isPressed ? 0.78 : 1)
  }
}

private struct DisplayArt: View {
  let camera: Bool
  var body: some View {
    Canvas { ctx, size in
      let w = size.width
      let h = size.height
      ctx.fill(
        Path(CGRect(origin: .zero, size: size)),
        with: .linearGradient(
          Gradient(colors: [.indigo, coral, .orange]), startPoint: .zero,
          endPoint: CGPoint(x: w * 0.3, y: h)))
      ctx.fill(
        Path(ellipseIn: CGRect(x: w * 0.61, y: h * 0.2, width: 24, height: 24)),
        with: .color(Color(red: 1, green: 0.86, blue: 0.68)))
      for (index, heights) in [
        [0.62, 0.32, 0.59, 0.48, 0.65, 0.42], [0.7, 0.65, 0.76, 0.6, 0.42, 0.64],
        [0.62, 0.75, 0.82, 0.78, 0.88, 0.84],
      ].enumerated() {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: h))
        for (i, y) in heights.enumerated() {
          path.addLine(to: CGPoint(x: w * CGFloat(i) / 5, y: h * y))
        }
        path.addLine(to: CGPoint(x: w, y: h))
        path.closeSubpath()
        ctx.fill(
          path,
          with: .color(
            [
              Color.indigo.opacity(0.62), Color(red: 0.24, green: 0.19, blue: 0.45),
              Color(red: 0.1, green: 0.09, blue: 0.23),
            ][index]))
      }
    }.frame(width: 122, height: 76).clipShape(RoundedRectangle(cornerRadius: 8))
      .overlay(alignment: .bottomTrailing) {
        if camera {
          Image(systemName: "person.fill").foregroundStyle(.white).frame(width: 24, height: 24)
            .background(.indigo, in: Circle()).overlay(Circle().stroke(.white, lineWidth: 1.5))
            .padding(6)
        }
      }.accessibilityHidden(true)
  }
}

private struct RecordingTitle: View {
  let url: URL
  var body: some View {
    let info = try? url.resourceValues(forKeys: [.creationDateKey, .fileSizeKey])
    VStack(alignment: .leading, spacing: 2) {
      if let date = info?.creationDate, url.lastPathComponent.hasPrefix("Framelet ") {
        Text(date.formatted(.dateTime.month().day().hour().minute().second())).fontWeight(.medium)
      } else {
        Text(url.deletingPathExtension().lastPathComponent)
      }
      if let bytes = info?.fileSize {
        Text("MP4 · " + ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file))
          .font(.caption).foregroundStyle(.secondary)
      }
    }.lineLimit(1)
  }
}

struct Dashboard: View {
  @ObservedObject var recorder: Recorder
  @Environment(\.colorScheme) var scheme
  private var group: Color { scheme == .dark ? Color.white.opacity(0.07) : .white }
  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Text("Framelet").font(.system(size: 27, weight: .bold))
        Spacer()
        Text("MP4").foregroundStyle(.secondary)
        Picker("Frame rate", selection: $recorder.fps) {
          Text("30 fps").tag(30)
          Text("60 fps").tag(60)
        }.labelsHidden().pickerStyle(.segmented).fixedSize().disabled(recorder.phase != .idle)
      }
      VStack(spacing: 0) {
        HStack(spacing: 16) {
          DisplayArt(camera: recorder.camera)
          VStack(alignment: .leading, spacing: 7) {
            Text("Full Screen").font(.system(size: 16, weight: .semibold))
            Picker("Display", selection: $recorder.display) {
              Text("Choose with macOS…").tag(Recorder.systemPicker)
              ForEach(recorder.screens, id: \.displayID) { screen in
                Text(screen.localizedName).tag(screen.displayID)
              }
            }.labelsHidden().pickerStyle(.menu)
          }
          Spacer(minLength: 0)
        }.padding(.vertical, 16)
        Divider()
        source("Camera", "video.fill", .green, $recorder.camera)
        Divider().padding(.leading, 40)
        source("Microphone", "mic.fill", .orange, $recorder.mic)
        Divider().padding(.leading, 40)
        source("Mac Audio", "speaker.wave.2.fill", .blue, $recorder.sound)
      }.padding(.horizontal, 16).background(
        group, in: RoundedRectangle(cornerRadius: 16)
      )
      .disabled(recorder.phase != .idle)
      Button {
        recorder.toggleRecording()
      } label: {
        HStack {
          Image(systemName: recorder.phase == .idle ? "record.circle" : "stop.fill")
          Text(action)
        }.font(.system(size: 16, weight: .semibold))
          .frame(maxWidth: .infinity).frame(height: 33)
      }.buttonStyle(RecordStyle()).help("Start Recording (⌘R)").keyboardShortcut("r").disabled(
        recorder.sharing != nil || [.saving, .starting, .preparing].contains(recorder.phase))
      HStack {
        Label(
          recorder.shortcutAvailable ? "Start / Stop Shortcut" : "Shortcut unavailable",
          systemImage: "keyboard"
        )
        .foregroundStyle(recorder.shortcutAvailable ? Color.secondary : .red)
        Spacer()
        Picker("Global start / stop", selection: $recorder.shortcut) {
          ForEach(Shortcut.allCases, id: \.rawValue) { choice in Text(choice.rawValue).tag(choice) }
        }.labelsHidden().fixedSize().disabled(recorder.phase != .idle)
      }.font(.callout)
      Label("Click the menu bar timer or Dock icon to stop.", systemImage: "timer")
        .font(.callout).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
      Divider()
      library
      if !recorder.message.isEmpty {
        Text(recorder.message).font(.callout).foregroundStyle(Color.accentColor).lineLimit(3).help(
          recorder.message)
        if let url = recorder.fallback {
          Button("Show iCloud copy to share in Finder") {
            NSWorkspace.shared.activateFileViewerSelecting([url])
          }
        }
      }
    }.padding(22).frame(width: 448, alignment: .top)
      .background(
        scheme == .dark ? Color(white: 0.10) : Color(red: 0.949, green: 0.949, blue: 0.969)
      )
      .onReceive(
        NotificationCenter.default.publisher(
          for: NSApplication.didChangeScreenParametersNotification)
      ) { _ in recorder.refresh() }
  }

  private var library: some View {
    VStack(spacing: 12) {
      HStack {
        Text("Recordings").font(.headline)
        Spacer()
        Button("Open Folder", systemImage: "folder") {
          do {
            try FileManager.default.createDirectory(
              at: Library.folder, withIntermediateDirectories: true)
            NSWorkspace.shared.open(Library.folder)
          } catch { recorder.message = error.localizedDescription }
        }.buttonStyle(.plain).foregroundStyle(Color.accentColor)
      }
      if recorder.movies.isEmpty {
        HStack {
          Image(systemName: "film").font(.title2)
          Text("Videos save to Movies/Framelet").font(.callout)
        }.foregroundStyle(.secondary).frame(maxWidth: .infinity, minHeight: 54).background(
          group, in: RoundedRectangle(cornerRadius: 12))
      } else {
        ScrollView {
          LazyVStack(spacing: 10) {
            ForEach(recorder.movies, id: \.self) { url in
              HStack {
                Button {
                  NSWorkspace.shared.open(url)
                } label: {
                  HStack(spacing: 9) {
                    Image(systemName: "play.circle.fill").font(.title2).foregroundStyle(
                      Color.accentColor)
                    RecordingTitle(url: url)
                  }
                }.buttonStyle(.plain).help(url.lastPathComponent)
                Spacer()
                Button {
                  NSWorkspace.shared.activateFileViewerSelecting([url])
                } label: {
                  Image(systemName: "folder")
                }.help("Show in Finder")
                Button(recorder.sharing == url ? "Uploading…" : "Copy Link", systemImage: "link") {
                  recorder.share(url)
                }
                .disabled(recorder.sharing != nil || recorder.phase != .idle)
              }
            }
          }
        }.frame(height: recorder.movies.count == 1 ? 40 : 90)
          .padding(12).background(group, in: RoundedRectangle(cornerRadius: 14))
        Text(
          "Anyone with the temporary iCloud link can view the video."
        ).font(.caption).foregroundStyle(.secondary)
      }
    }
  }

  func source(_ name: String, _ icon: String, _ color: Color, _ on: Binding<Bool>) -> some View {
    HStack(spacing: 12) {
      Image(systemName: icon).font(.system(size: 13, weight: .medium)).foregroundStyle(.white)
        .frame(width: 27, height: 27).background(color, in: RoundedRectangle(cornerRadius: 7))
      Text(name).font(.system(size: 14, weight: .medium))
      Spacer()
      Toggle(name, isOn: on).labelsHidden().toggleStyle(.switch).tint(.green)
    }.frame(height: 43)
  }
  var action: String {
    switch recorder.phase {
    case .idle: return "Start Recording"
    case .choosing: return "Choose a display · Cancel"
    case .preparing: return "Getting ready…"
    case .counting(let n): return "Starting in \(n) · Cancel"
    case .starting: return "Starting…"
    case .recording: return "Stop Recording"
    case .saving: return "Saving…"
    }
  }

}
#if !TESTING
  @main @MainActor final class App: NSObject, NSApplicationDelegate {
    let recorder = Recorder()
    var window: NSWindow!
    static func main() {
      let app = NSApplication.shared
      let delegate = App()
      app.delegate = delegate
      app.setActivationPolicy(.regular)
      withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
      let menu = NSMenu()
      let main = menu.addItem(withTitle: "Framelet", action: nil, keyEquivalent: "")
      let submenu = NSMenu()
      submenu.addItem(withTitle: "Show Framelet", action: #selector(show), keyEquivalent: "0")
        .target = self
      submenu.addItem(
        withTitle: "Quit Framelet", action: #selector(NSApplication.terminate(_:)),
        keyEquivalent: "q")
      main.submenu = submenu
      NSApp.mainMenu = menu
      window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 448, height: 630),
        styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
      window.title = "Framelet"
      window.titleVisibility = .hidden
      window.titlebarAppearsTransparent = true
      window.isReleasedWhenClosed = false
      window.contentViewController = NSHostingController(rootView: Dashboard(recorder: recorder))
      window.center()
      recorder.window = window
      recorder.configureShortcut()
      show()
      if CommandLine.arguments.contains("--choose-display") {
        recorder.display = Recorder.systemPicker
        recorder.start()
      }
    }

    @objc func show() {
      if recorder.phase != .recording && recorder.phase != .saving && recorder.phase != .starting {
        recorder.present()
      }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool)
      -> Bool
    {
      recorder.reopen()
      return true
    }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
      if recorder.phase == .idle && recorder.sharing == nil { return .terminateNow }
      if recorder.phase == .recording {
        recorder.stop()
      } else if recorder.phase != .saving {
        recorder.cancel()
      }
      return .terminateCancel
    }
  }
#endif
