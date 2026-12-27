import Foundation

struct Problem: LocalizedError {
  let message: String
  init(_ message: String) { self.message = message }
  var errorDescription: String? { message }
}

enum Library {
  static let folder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
    "Movies/Framelet")
  static let shared = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
    "Library/Mobile Documents/com~apple~CloudDocs/Framelet")
  static func newMovie() throws -> URL {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let format = DateFormatter()
    format.locale = Locale(identifier: "en_US_POSIX")
    format.dateFormat = "yyyy-MM-dd HH.mm.ss"
    return folder.appendingPathComponent(
      "Framelet \(format.string(from: Date())) \(UUID().uuidString.prefix(5)).mp4")
  }

  static func publish(_ source: URL, copy: URL) async throws -> (URL, Date?) {
    let fm = FileManager.default
    guard fm.fileExists(atPath: shared.deletingLastPathComponent().path) else {
      throw Problem("Enable iCloud Drive to create a link.")
    }
    try fm.createDirectory(at: shared, withIntermediateDirectories: true)
    try fm.copyItem(at: source, to: copy)
    for _ in 0..<600 {
      var item = copy
      item.removeAllCachedResourceValues()
      let status = try item.resourceValues(forKeys: [
        .ubiquitousItemIsUploadedKey, .ubiquitousItemUploadingErrorKey,
      ])
      if let error = status.ubiquitousItemUploadingError { throw error }
      if status.ubiquitousItemIsUploaded == true {
        var expiry: NSDate?
        let link = try fm.url(forPublishingUbiquitousItemAt: item, expiration: &expiry)
        return (link, expiry as Date?)
      }
      try await Task.sleep(for: .seconds(1))
    }
    throw Problem("iCloud is still syncing. Share the copy from Finder when it finishes.")
  }
}
