import Flutter
import UIKit
import gumlet_video_player

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  /// Offline downloads keep running after the app is suspended. iOS hands the
  /// completion handler back here when that work finishes; forwarding it to the
  /// plugin is what lets the SDK commit the final chunk of a download.
  ///
  /// Without this, a download that completes in the background can be left
  /// unfinished until the app is next launched.
  override func application(
    _ application: UIApplication,
    handleEventsForBackgroundURLSession identifier: String,
    completionHandler: @escaping () -> Void
  ) {
    FluttersdkPlugin.handleBackgroundSessionEvents(identifier, completionHandler)
  }
}
