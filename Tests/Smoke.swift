import SwiftUI

@main struct Smoke {
  @MainActor static func main() throws {
    _ = NSApplication.shared
    let model = Recorder()
    model.refresh()
    precondition(model.screens.contains { $0.displayID == model.display })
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
    model.phase = .counting(2)
    precondition(dashboard.action.contains("Cancel"))
    model.phase = .recording
    precondition(dashboard.action == "Stop Recording")
    print("Display, filenames and controls passed")
  }
}
