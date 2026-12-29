package africa.beelapay.mobile

import io.flutter.embedding.android.FlutterActivity

/// No custom platform-channel code is needed yet — every brief capability
/// (camera, biometrics, push, secure storage, connectivity, deep links)
/// is already covered by a well-maintained Flutter plugin (image_picker,
/// local_auth, firebase_messaging, flutter_secure_storage,
/// connectivity_plus, app_links respectively), so this stays the default
/// FlutterActivity rather than growing speculative native code with
/// nothing to call it.
class MainActivity : FlutterActivity()
