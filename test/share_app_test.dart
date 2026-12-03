import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/about.dart';
import 'package:low_end/app/share_app.dart';
import 'package:low_end/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart' show Locale;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the message has both links, Google Play first, in every language', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final text = shareAppText(lookupAppLocalizations(locale));
      final play = text.indexOf(playStoreUrl);
      final web = text.indexOf(webAppUrl);
      expect(play, greaterThan(0), reason: '$locale');
      expect(web, greaterThan(play), reason: '$locale');
      // A sentence, an empty line, then one line per link.
      expect(text.split('\n'), hasLength(4), reason: '$locale');
      expect(text, contains('Low End'), reason: '$locale');
    }
    expect(
      shareAppText(lookupAppLocalizations(const Locale('it'))),
      'Ti consiglio Low End: metronomo, armonia, accordatore e lettore di '
      'tracce, gratis e senza pubblicità.\n\n'
      'Android: $playStoreUrl\n'
      'iPhone e iPad: $webAppUrl',
    );
  });

  test('without a share sheet the message is copied', () async {
    final l10n = lookupAppLocalizations(const Locale('en'));
    String? copied;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final sent = <String>[];
    // A share sheet (also one closed without choosing): nothing copied.
    expect(
      await shareLowEnd(
        l10n,
        share: (text) async {
          sent.add(text);
          return true;
        },
      ),
      false,
    );
    expect(copied, isNull);
    // None: copied, and the caller says so.
    expect(await shareLowEnd(l10n, share: (_) async => false), true);
    expect(copied, sent.single);
  });
}
