import ScreenCaptureKit

@MainActor final class DisplayPicker: NSObject, SCContentSharingPickerObserver {
  private var pending: CheckedContinuation<SCContentFilter, Error>?
  private var active = false

  func choose() async throws -> SCContentFilter {
    let picker = SCContentSharingPicker.shared
    var configuration = SCContentSharingPickerConfiguration()
    configuration.allowedPickerModes = [.singleDisplay]
    configuration.allowsChangingSelectedContent = false
    picker.defaultConfiguration = configuration
    picker.add(self)
    picker.isActive = true
    active = true
    return try await withCheckedThrowingContinuation { continuation in
      pending = continuation
      picker.present(using: .display)
    }
  }

  func end() {
    guard active else { return }
    active = false
    SCContentSharingPicker.shared.remove(self)
    SCContentSharingPicker.shared.isActive = false
    complete(.failure(CancellationError()))
  }

  private func complete(_ result: Result<SCContentFilter, Error>) {
    let continuation = pending
    pending = nil
    continuation?.resume(with: result)
  }

  nonisolated func contentSharingPicker(
    _ picker: SCContentSharingPicker, didUpdateWith filter: SCContentFilter, for stream: SCStream?
  ) {
    guard stream == nil else { return }
    Task { @MainActor in self.complete(.success(filter)) }
  }

  nonisolated func contentSharingPicker(
    _ picker: SCContentSharingPicker, didCancelFor stream: SCStream?
  ) {
    Task { @MainActor in self.complete(.failure(CancellationError())) }
  }

  nonisolated func contentSharingPickerStartDidFailWithError(_ error: Error) {
    Task { @MainActor in self.complete(.failure(error)) }
  }
}
