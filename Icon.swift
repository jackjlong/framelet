import AppKit

let image = NSImage(size: NSSize(width: 1024, height: 1024))
image.lockFocus()
let base = NSBezierPath(
  roundedRect: NSRect(x: 76, y: 76, width: 872, height: 872), xRadius: 200, yRadius: 200)
NSGradient(
  starting: NSColor(srgbRed: 0.22, green: 0.24, blue: 0.32, alpha: 1),
  ending: NSColor(srgbRed: 0.06, green: 0.07, blue: 0.11, alpha: 1))!.draw(in: base, angle: -90)
NSColor(srgbRed: 0.54, green: 0.91, blue: 0.79, alpha: 1).setStroke()
let frame = NSBezierPath(
  roundedRect: NSRect(x: 205, y: 277, width: 614, height: 470), xRadius: 90, yRadius: 90)
frame.lineWidth = 48
frame.stroke()
NSColor(srgbRed: 1, green: 0.37, blue: 0.32, alpha: 1).setFill()
NSBezierPath(ovalIn: NSRect(x: 380, y: 380, width: 264, height: 264)).fill()
image.unlockFocus()
let bitmap = NSBitmapImageRep(data: image.tiffRepresentation!)!
try bitmap.representation(using: .png, properties: [:])!.write(
  to: URL(fileURLWithPath: CommandLine.arguments[1]))
