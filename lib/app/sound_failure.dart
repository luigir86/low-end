import 'package:flutter/foundation.dart';

import '../audio/web_audio_engine.dart';
import '../l10n/app_localizations.dart';

/// Why a sound could not start, under the dial that asked for it. In a
/// browser it is a download that failed, or the browser holding the sound
/// (a call going on, a page just back from the background).
String soundFailure(AppLocalizations l10n) => !kIsWeb
    ? l10n.audioUnavailable
    : webSoundHeld()
    ? l10n.audioHeld
    : l10n.audioDownloadFailed;
