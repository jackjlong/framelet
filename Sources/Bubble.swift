@preconcurrency import AVFoundation
import AppKit

private final class CameraView: NSView {
  var anchor = NSPoint.zero
  override func mouseDown(with event: NSEvent) {
    anchor = event.locationInWindow
  }
  override func mouseDragged(with event: NSEvent) {
    guard let window, let bounds = window.screen?.visibleFrame else { return }
    let p = NSEvent.mouseLocation
    window.setFrameOrigin(
      NSPoint(
        x: min(max(p.x - anchor.x, bounds.minX), bounds.maxX - window.frame.width),
        y: min(max(p.y - anchor.y, bounds.minY), bounds.maxY - window.frame.height)))
  }
}

@MainActor final class Bubble {
  private let session = AVCaptureSession()
  private let queue = DispatchQueue(label: "Framelet.camera")
  private let panel: NSPanel

  var windowID: CGWindowID { CGWindowID(panel.windowNumber) }

  init(screen: NSScreen) throws {
    guard let camera = AVCaptureDevice.default(for: .video) else {
      throw Problem("Connect a camera or turn off the webcam.")
    }
    let input = try AVCaptureDeviceInput(device: camera)
    guard session.canAddInput(input) else { throw Problem("Cannot connect to the camera.") }
    session.addInput(input)
    let side: CGFloat = 184
    let frame = screen.visibleFrame
    let rect = NSRect(x: frame.maxX - side - 28, y: frame.minY + 28, width: side, height: side)
    panel = NSPanel(
      contentRect: rect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    panel.level = .floating
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    let view = CameraView(frame: NSRect(origin: .zero, size: rect.size))
    let preview = AVCaptureVideoPreviewLayer(session: session)
    preview.videoGravity = .resizeAspectFill
    preview.cornerRadius = side / 2
    preview.masksToBounds = true
    preview.borderWidth = 3
    preview.borderColor = NSColor.white.cgColor
    view.layer = preview
    view.wantsLayer = true
    panel.contentView = view
  }

  func show() async throws {
    let running = await withCheckedContinuation { continuation in
      queue.async { [session] in
        session.startRunning()
        continuation.resume(returning: session.isRunning)
      }
    }
    guard running else { throw Problem("The camera did not start.") }
    panel.orderFrontRegardless()
  }

  func hide() {
    panel.orderOut(nil)
    queue.async { [session] in session.stopRunning() }
  }
}
