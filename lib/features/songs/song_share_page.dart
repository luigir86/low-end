import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/notice.dart';
import '../../app/share_app.dart';
import '../../app/style.dart';
import '../../audio/audio_scope.dart';
import '../../l10n/app_localizations.dart';
import 'song.dart';
import 'song_link.dart';
import 'song_qr.dart';

/// Opens the page that shares [song]: its QR code, for a phone nearby, and a
/// button that sends it to one far away.
Future<void> shareSong(BuildContext context, Song song) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => SongSharePage(song: song)));

/// The QR code of a [song], large: another phone's camera opens the song with
/// it. "Send" gives the share sheet the same code as a picture, with the
/// message (songMessage) that has the chords and the link.
class SongSharePage extends StatefulWidget {
  const SongSharePage({super.key, required this.song});

  final Song song;

  @override
  State<SongSharePage> createState() => _SongSharePageState();
}

class _SongSharePageState extends State<SongSharePage> {
  late final _code = songQr(widget.song);
  ui.Image? _mark;

  /// Made as the page opens: a browser shares only right after the touch.
  Uint8List? _picture;

  @override
  void initState() {
    super.initState();
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    final mark = await loadSongQrMark();
    if (!mounted) {
      mark.dispose();
      return;
    }
    setState(() => _mark = mark);
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    final picture = await songPicture(widget.song, mark, fontFamily: family);
    if (mounted) _picture = picture;
  }

  @override
  void dispose() {
    _mark?.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final notices = NoticeHost.of(context);
    final scope = AudioScope.of(context);
    final names = scope.settings.noteNames(Localizations.localeOf(context));
    final text = songMessage(widget.song, l10n, names);
    final picture = _picture;
    if (picture != null &&
        await scope.songPictures.share(
          picture,
          name: widget.song.title,
          text: text,
        )) {
      return;
    }
    // Without the picture the message still has the whole song.
    if (await shareOrCopy(text)) notices.show(l10n.songCopied);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final song = widget.song;
    Widget code(double side) => Semantics(
      image: true,
      label: l10n.songQrOf(song.title),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(LowEndShape.radius),
        child: CustomPaint(
          key: const Key('songQr'),
          size: Size.square(side),
          painter: SongQrPainter(
            code: _code,
            mark: _mark,
            pixelRatio: MediaQuery.devicePixelRatioOf(context),
          ),
        ),
      ),
    );
    final words = [
      Text(
        song.title,
        textAlign: TextAlign.center,
        style: theme.textTheme.headlineSmall,
      ),
      if (song.artist.isNotEmpty)
        Text(
          song.artist,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
      const SizedBox(height: 8),
      Text(
        l10n.songQrHint,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    ];
    final send = FilledButton.icon(
      key: const Key('songSend'),
      onPressed: _send,
      icon: const Icon(Icons.share_outlined),
      label: Text(l10n.songSend),
    );
    return Scaffold(
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(l10n.songShareTitle),
        ),
      ),
      body: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, room) {
            // Beside the words on a phone on its side; larger than this a
            // camera gains nothing.
            const largest = 420.0;
            if (room.maxWidth > room.maxHeight) {
              return Row(
                children: [
                  code(
                    math.min(
                      largest,
                      math.min(room.maxHeight, room.maxWidth / 2),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ...words,
                            const SizedBox(height: 16),
                            send,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          code(math.min(largest, room.maxWidth)),
                          const SizedBox(height: 16),
                          ...words,
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                send,
              ],
            );
          },
        ),
      ),
    );
  }
}
