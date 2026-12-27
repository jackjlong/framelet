import Carbon
import SwiftUI

@main struct Smoke {
  @MainActor static func main() throws {
    _ = NSApplication.shared
    let model = Recorder()
    model.refresh()
    precondition(
      model.display == Recorder.systemPicker
        || model.screens.contains { $0.displayID == model.display })
    let first = try Library.newMovie()
    let second = try Library.newMovie()
    precondition(first != second && first.pathExtension == "mp4")
    model.movies = [first, second]
    model.fallback = first
    model.message = String(repeating: "Test error ", count: 10)
    let dashboard = Dashboard(recorder: model)
    let view = NSHostingView(rootView: dashboard)
    view.frame.size = view.fittingSize
    view.layoutSubtreeIfNeeded()
    print("Layout:", view.fittingSize)
    precondition(dashboard.action == "Start Recording")
    model.phase = .choosing
    precondition(dashboard.action.contains("Cancel"))
    model.phase = .counting(2)
    precondition(dashboard.action.contains("Cancel"))
    model.phase = .recording
    precondition(dashboard.action == "Stop Recording")
    precondition(
      CapturePlan.choose(appListed: true, camera: true, bubbleListed: true, panelListed: false)
        == .excludeApp)
    precondition(
      CapturePlan.choose(appListed: true, camera: false, bubbleListed: false, panelListed: false)
        == .excludeApp)
    precondition(
      CapturePlan.choose(appListed: true, camera: true, bubbleListed: false, panelListed: true)
        == .excludePanel)
    precondition(
      CapturePlan.choose(appListed: true, camera: true, bubbleListed: false, panelListed: false)
        == .includeControls)
    precondition(
      CapturePlan.choose(appListed: false, camera: false, bubbleListed: false, panelListed: false)
        == .includeControls)
    print("Capture plans passed with and without a listed Stop panel")
    var stops = 0
    let panel = StopPanel(screen: NSScreen.main!, shortcut: .record) { stops += 1 }
    panel.orderFrontRegardless()
    let id = panel.windowNumber
    panel.orderOut(nil)
    panel.orderFrontRegardless()
    precondition(panel.isVisible && panel.windowNumber == id)
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
      let event = NSEvent.mouseEvent(
        with: type, location: NSPoint(x: 111, y: 25), modifierFlags: [],
        timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: id, context: nil,
        eventNumber: 1, clickCount: 1, pressure: 1)!
      panel.sendEvent(event)
    }
    panel.orderOut(nil)
    precondition(stops == 1, "Stop panel did not receive click")

    var presses = 0
    let key = GlobalShortcut { presses += 1 }
    precondition(key.register(.alternate))
    var event: EventRef?
    precondition(
      CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed), 0, 0, &event)
        == noErr)
    var hotID = EventHotKeyID(signature: GlobalShortcut.signature, id: 1)
    precondition(
      SetEventParameter(
        event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
        MemoryLayout<EventHotKeyID>.size, &hotID) == noErr)
    precondition(SendEventToEventTarget(event, GetApplicationEventTarget()) == noErr)
    ReleaseEvent(event)
    precondition(presses == 1 && key.register(.off))
    print("Display, filenames, recording controls, Stop panel click and shortcut event passed")
  }
}
