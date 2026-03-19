class AppMode {
  AppMode._();

  static bool firebaseReady = false;
  static bool get isDemo => !firebaseReady;
}
