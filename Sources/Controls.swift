import Carbon
import SwiftUI

enum Shortcut: String, CaseIterable {
  case record = "⌃⇧R"
  case alternate = "⌃⌥R"
  case command = "⌘⇧R"
  case off = "Off"
  var modifiers: UInt32 {
    switch self {
    case .record: return UInt32(controlKey | shiftKey)
    case .alternate: return UInt32(controlKey | optionKey)
    case .command: return UInt32(cmdKey | shiftKey)
    case .off: return 0
    }
  }
}

@MainActor final class GlobalShortcut {
  private var key: EventHotKeyRef?
  private var handler: EventHandlerRef?
  private let action: () -> Void
  static let signature: UInt32 = 0x4652_4D4C
  init(action: @escaping () -> Void) {
    self.action = action
    var event = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, context in
        guard let context, let event else { return OSStatus(eventNotHandledErr) }
        var id = EventHotKeyID()
        guard
          GetEventParameter(
            event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
            MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr,
          id.signature == GlobalShortcut.signature, id.id == 1
        else { return OSStatus(eventNotHandledErr) }
        let owner = Unmanaged<GlobalShortcut>.fromOpaque(context).takeUnretainedValue()
        MainActor.assumeIsolated { owner.action() }
        return noErr
      }, 1, &event, Unmanaged.passUnretained(self).toOpaque(), &handler)
  }

  func register(_ choice: Shortcut) -> Bool {
    if let key { UnregisterEventHotKey(key) }
    key = nil
    if choice == .off { return true }
    let id = EventHotKeyID(signature: Self.signature, id: 1)
    return handler != nil
      && RegisterEventHotKey(
        UInt32(kVK_ANSI_R), choice.modifiers, id, GetApplicationEventTarget(), 0, &key) == noErr
  }

  deinit {
    if let key { UnregisterEventHotKey(key) }
    if let handler { RemoveEventHandler(handler) }
  }
}

@MainActor final class StopPanel: NSPanel {
  init(screen: NSScreen, shortcut: Shortcut, stop: @escaping () -> Void) {
    let bounds = screen.visibleFrame
    let rect = NSRect(x: bounds.minX + 20, y: bounds.minY + 20, width: 222, height: 50)
    super.init(
      contentRect: rect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    isOpaque = false
    backgroundColor = .clear
    level = .statusBar
    isMovableByWindowBackground = true
    hidesOnDeactivate = false
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    let button = NSHostingView(
      rootView: Button(action: stop) {
        HStack(spacing: 10) {
          Image(systemName: "stop.circle.fill").font(.system(size: 27)).foregroundStyle(.red)
          Text("Stop").font(.headline)
          Text(Date(), style: .timer).monospacedDigit()
          if shortcut != .off { Text(shortcut.rawValue).font(.caption).foregroundStyle(.secondary) }
        }.padding(.horizontal, 14).frame(height: 44).background(.regularMaterial, in: Capsule())
          .contentShape(Capsule())
      }.buttonStyle(.plain).help("Stop and save recording"))
    contentView = button
  }
}
