/// Whether the browser says it has a network (`navigator.onLine`). Outside a
/// browser there is no such answer: true, and the caller checks for itself.
/// The web version is browser_online_web.dart.
bool browserOnline() => true;
