/// Why a microphone did not start, as far as the system says.
///
/// A browser names it: the permission was refused, there is no microphone (a
/// desktop computer without one), or another program holds it. The app told
/// all three "not allowed", and sent the player to look for a permission
/// that was already given. Android gives no such names.
enum MicTrouble {
  denied,
  missing,
  busy;

  /// The trouble [error] names, or null when it says nothing known. Read
  /// from its words ("NotFoundError: Requested device not found"), which are
  /// the same for every browser and in both builds of the web app.
  static MicTrouble? of(Object error) {
    final text = '$error';
    bool names(List<String> errors) => errors.any(text.contains);
    if (names(['NotAllowedError', 'SecurityError'])) return denied;
    if (names(['NotFoundError', 'OverconstrainedError'])) return missing;
    if (names(['NotReadableError', 'AbortError'])) return busy;
    return null;
  }
}
