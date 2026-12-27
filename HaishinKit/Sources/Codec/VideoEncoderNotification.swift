import Foundation

extension Notification.Name {
    /// Posted when the VideoToolbox compression session fails with a fatal error and
    /// will be recreated with the current settings on the next input frame.
    ///
    /// The `object` is nil. The `userInfo` contains ``VideoEncoderNotificationKey/status``.
    /// Posted synchronously on the encoding thread; observers must not block.
    public static let videoEncoderWillRecover = Notification.Name("HaishinKit.videoEncoderWillRecover")
}

/// Keys for the `userInfo` dictionary of video encoder notifications.
public enum VideoEncoderNotificationKey {
    /// The `OSStatus` reported by VideoToolbox for the failed conversion.
    public static let status = "HaishinKit.videoEncoderStatus"
}
