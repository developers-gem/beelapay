import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // No custom platform-channel code is needed yet — every brief
    // capability (camera, biometrics, push, secure storage,
    // connectivity, deep links) is already covered by a well-maintained
    // Flutter plugin (image_picker, local_auth, firebase_messaging,
    // flutter_secure_storage, connectivity_plus, app_links respectively),
    // so this stays the default FlutterAppDelegate rather than growing
    // speculative native code with nothing to call it.
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
