import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/notice.dart';
import '../../app/style.dart';
import '../../app/system_io.dart'
    if (dart.library.js_interop) '../../app/system_web.dart'
    as system;
import '../../app/theme.dart';
import '../../audio/audio_scope.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/choice_menu.dart';
import '../../widgets/row_controls.dart';
import '../../widgets/selected.dart';
import '../harmony/harmony.dart';
import '../harmony/harmony_setup.dart';
import '../harmony/harmony_styles.dart';
import '../metronome/signature_sheet.dart';
import '../metronome/tempo_dialog.dart';
import 'song.dart';
import 'song_bars.dart';
import 'song_book.dart';
import 'song_draft.dart';
import 'song_key_sheet.dart';
import 'song_link.dart';
import 'song_share_page.dart';

/// Opens the page of a song over [navigator]: of the one on screen in Harmony
/// (one of the player's own, to change it; an example, to make a copy of it;
/// or, when it is no song, the progression as a new one); of a new song
/// ([blank]), whose key it asks first; or of one [received] from someone.
Future<void> openSongEditor(
  NavigatorState navigator, {
  bool blank = false,
  Song? received,
}) {
  final scope = AudioScope.of(navigator.context);
  final l10n = AppLocalizations.of(navigator.context);
  final (:harmony, :metronome, :songs) = (
    harmony: scope.harmony,
    metronome: scope.metronome,
    songs: scope.songs,
  );
  // What was said on the way here ("saved") would cover the page's own bar.
  NoticeHost.of(navigator.context).hide();
  final onScreen = blank || received != null
      ? null
      : songs.playing(harmony.music);
  final saved = songs.ownPlaying(harmony.music);
  final title = received?.title ?? onScreen?.title;
  // The draft plays at once, so it is made here and not as the page builds.
  final draft = SongDraft(
    harmony: harmony,
    metronome: metronome,
    songs: songs,
    saved: onScreen == null ? null : saved,
    artist: onScreen == null || onScreen.own
        ? ''
        : exampleSongs.firstWhere((s) => s.title == onScreen.title).artist,
    song: blank
        ? Song(
            title: '',
            pitchClass: harmony.music.pitchClass,
            flat: harmony.music.spelledFlat(harmony.music.pitchClass),
            giro: SongDraft.blank(minor: false),
            bpm: metronome.bpm,
            signature: metronome.signature,
            style: harmony.style,
          )
        : received,
  );
  final closed = navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => SongEditorPage(
        draft: draft,
        name: switch (title) {
          null => _newTitle(l10n, songs),
          final title when draft.saved != null || received != null => title,
          final title => songs.freeTitle(title),
        },
        copyOf: draft.saved == null ? onScreen?.title : null,
        received: received != null,
        asksKey: blank,
      ),
    ),
  );
  if (kIsWeb) _keepOverReload(draft, received, closed);
  return closed;
}

/// A browser may open the app's page again while a song is on its own: on a
/// first visit the app itself does, to get its steady sound
/// (web/flutter_bootstrap.js), and a phone does with a tab it had closed. A
/// [received] song stays in the address until its page is [closed], so it
/// comes back; one that is being written makes the first visit's reload wait.
void _keepOverReload(SongDraft draft, Song? received, Future<void> closed) {
  void address(Uri uri) =>
      SystemNavigator.routeInformationUpdated(uri: uri, replace: true);
  void hold() {
    if (received == null || draft.changed) system.holdPageReload(true);
  }

  if (received != null) address(songRoute(received));
  hold();
  draft.addListener(hold);
  closed.whenComplete(() {
    address(Uri(path: '/'));
    system.holdPageReload(false);
  });
}

/// "Song 1", or the first number still free.
String _newTitle(AppLocalizations l10n, SongBook songs) {
  for (var n = 1; ; n++) {
    final title = l10n.songNumbered('$n');
    if (songs.freeTitle(title) == title) return title;
  }
}

/// Asks a question about a song ("Delete “Ballad”?") with two answers;
/// true when the second, [yes], is chosen. A [yes] that [loses] something is
/// in the colour of errors.
Future<bool> askAboutSong(
  BuildContext context, {
  required String title,
  required String no,
  required String yes,
  bool loses = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(no),
          ),
          TextButton(
            key: const Key('songYes'),
            // In the colour of errors, as every button that deletes.
            style: loses
                ? TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  )
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(yes),
          ),
        ],
      ),
    ) ??
    false;

/// The page where a song is written: its name, its bars, and how it is
/// played. A bar touched opens the chords under it (SongChordPanel). See
/// [openSongEditor].
///
/// Harmony plays the song as it is written ([SongDraft]); Save keeps it
/// among the player's own, and closing without saving gives Harmony back as
/// it was.
class SongEditorPage extends StatefulWidget {
  const SongEditorPage({
    super.key,
    required this.draft,
    required this.name,
    this.copyOf,
    this.received = false,
    this.asksKey = false,
  });

  /// The song being written; the page disposes of it.
  final SongDraft draft;

  /// The name proposed, or the saved song's.
  final String name;

  /// The title of the song this one is a copy of, or null.
  final String? copyOf;

  /// Whether someone sent it.
  final bool received;

  /// Whether it is a new song: the key is asked first, then the chords of
  /// the first bar are open.
  final bool asksKey;

  @override
  State<SongEditorPage> createState() => _SongEditorPageState();
}

class _SongEditorPageState extends State<SongEditorPage> {
  SongDraft get _draft => widget.draft;

  /// The name the page opened with, or that of the copy made here.
  late var _named = widget.name;
  late final _name = TextEditingController(text: widget.name);
  final _nameFocus = FocusNode();
  late final _artist = TextEditingController(text: _draft.song.artist);
  final _artistFocus = FocusNode();

  /// Whether the field of the artist is there: many songs have none, and
  /// closed it leaves its room to the bars.
  late var _artistOpen = _draft.song.artist.isNotEmpty;
  final _songScroll = ScrollController();
  final _playedScroll = ScrollController();

  late var _copyOf = widget.copyOf;

  /// The bar whose chord is being chosen, and which half of it.
  int? _bar;
  var _half = 0;

  @override
  void initState() {
    super.initState();
    // With the keyboard up there is no room for the chords too.
    for (final focus in [_nameFocus, _artistFocus]) {
      focus.addListener(() {
        if (focus.hasFocus) setState(() => _bar = null);
      });
    }
    if (kIsWeb) {
      _name.addListener(() {
        // See _keepOverReload.
        if (_title != _named) system.holdPageReload(true);
      });
    }
    if (widget.asksKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _askKeyFirst());
    }
  }

  Future<void> _askKeyFirst() async {
    final l10n = AppLocalizations.of(context);
    await showSongKeySheet(context, _draft, title: l10n.songKeyQuestion);
    if (mounted) setState(() => _bar = 0);
  }

  @override
  void dispose() {
    _draft.dispose();
    _name.dispose();
    _nameFocus.dispose();
    _artist.dispose();
    _artistFocus.dispose();
    _songScroll.dispose();
    _playedScroll.dispose();
    super.dispose();
  }

  String get _title {
    final typed = Song.tidyTitle(_name.text);
    return typed.isEmpty ? _named : typed;
  }

  void _save() {
    // The name may have got a number, where another song had it.
    final kept = _draft.save(_title);
    _leave(AppLocalizations.of(context).songSaved(kept.title));
  }

  /// Closes the page, and says on the screen under it what became of the
  /// song.
  void _leave(String notice) {
    final notices = NoticeHost.of(context);
    Navigator.of(context).pop();
    notices.show(notice);
  }

  /// Closes the page and gives Harmony back, asking first when something
  /// would be lost.
  Future<void> _close() async {
    if (_draft.changed || _title != _named) {
      final l10n = AppLocalizations.of(context);
      final leave = await askAboutSong(
        context,
        title: l10n.songLeaveQuestion,
        no: l10n.songKeepEditing,
        yes: l10n.songLeave,
      );
      if (!leave || !mounted) return;
    }
    _draft.giveBack();
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final title = _draft.saved!.title;
    final sure = await askAboutSong(
      context,
      title: l10n.songDeleteQuestion(title),
      no: MaterialLocalizations.of(context).cancelButtonLabel,
      yes: l10n.takeDelete,
      loses: true,
    );
    if (!sure || !mounted) return;
    _draft.delete();
    _leave(l10n.songDeleted(title));
  }

  /// The copy is among the songs at once, and the page goes on with it.
  void _duplicate() {
    final title = _draft.saved!.title;
    final copy = _draft.duplicate(_title);
    setState(() {
      _copyOf = title;
      _name.text = _named = copy.title;
    });
  }

  Future<void> _restoreChords() async {
    final l10n = AppLocalizations.of(context);
    final sure = await askAboutSong(
      context,
      title: l10n.songRestoreQuestion,
      no: MaterialLocalizations.of(context).cancelButtonLabel,
      yes: l10n.songRestore,
    );
    if (!sure || !mounted) return;
    setState(() => _bar = null);
    _draft.restoreChords();
  }

  void _choose(int bar, int half) {
    _nameFocus.unfocus();
    _artistFocus.unfocus();
    setState(() {
      _closeEmptyArtist();
      _bar = bar;
      _half = half;
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (popped) return;
      // Back closes the chords first, as it would a sheet.
      if (_bar != null) {
        setState(() => _bar = null);
      } else {
        _close();
      }
    },
    // Not at every chord that sounds: the bars follow those by themselves.
    child: Selected(listenable: _draft, select: _shown, builder: _page),
  );

  /// What the page shows of the song and of its sound.
  Object _shown() {
    final harmony = _draft.harmony;
    return (
      _draft.song,
      _draft.saved,
      _draft.moved.map((field) => field.name).join(' '),
      harmony.music,
      harmony.isPlaying,
      harmony.isStarting && harmony.showsWait,
      harmony.startsSlowly,
      harmony.audioFailed,
    );
  }

  Widget _page(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final own = _draft.saved != null;
    final harmony = _draft.harmony;
    return Scaffold(
      appBar: AppBar(
        leading: CloseButton(onPressed: _close),
        // Whole on narrow phones and with large text too.
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            own
                ? l10n.songEdit
                : widget.received && _copyOf == null
                ? l10n.songReceived
                : l10n.songNew,
          ),
        ),
        actions: [
          IconButton(
            key: const Key('shareSong'),
            tooltip: l10n.shareButton,
            onPressed: () => shareSong(context, _draft.song.retitled(_title)),
            icon: const Icon(Icons.share_outlined),
          ),
          if (own)
            PopupMenuButton<VoidCallback>(
              key: const Key('songMore'),
              tooltip: l10n.songMore,
              onSelected: (run) => run(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _duplicate,
                  child: Text(l10n.songDuplicate),
                ),
                PopupMenuItem(value: _delete, child: Text(l10n.takeDelete)),
              ],
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_soundLine(context) case final line?)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: line),
              Row(
                children: [
                  // The one sound started away from the centre of a dial: this
                  // page has no dial, and says what it does in a word.
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('songListen'),
                      // With a bar open, from there: what is being written.
                      onPressed: () => _draft.listen(bar: _bar),
                      child: Text(
                        harmony.isPlaying ? l10n.songStop : l10n.startListening,
                      ),
                    ),
                  ),
                  const SizedBox(width: rowGap),
                  Expanded(
                    child: FilledButton(
                      key: const Key('songSave'),
                      onPressed: _save,
                      child: Text(l10n.takeSave),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(bottom: false, child: LayoutBuilder(builder: _body)),
    );
  }

  /// Why nothing is heard, as the middle of Harmony's dial says it: the
  /// sounds are still being read, or could not be (RF-ARM-13).
  Widget? _soundLine(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final harmony = _draft.harmony;
    final (text, color) = harmony.audioFailed
        ? (
            kIsWeb ? l10n.audioDownloadFailed : l10n.audioUnavailable,
            theme.colorScheme.error,
          )
        : harmony.isStarting && harmony.showsWait
        ? (
            kIsWeb && harmony.startsSlowly
                ? l10n.soundsDownloadingSlowly
                : l10n.soundsPreparing,
            theme.colorScheme.onSurfaceVariant,
          )
        : (null, null);
    if (text == null) return null;
    return Semantics(
      liveRegion: true,
      child: Text(
        text,
        key: const Key('songSound'),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(color: color),
      ),
    );
  }

  Widget _body(BuildContext context, BoxConstraints room) {
    final sideways = room.maxWidth > math.max(560, room.maxHeight);
    final bar = _bar;
    final panel = bar == null || bar >= _draft.giro.length
        ? null
        : SongChordPanel(
            draft: _draft,
            bar: bar,
            half: _half,
            low: sideways,
            onHalf: (half) => setState(() => _half = half),
            onDone: () => setState(() => _bar = null),
          );
    // The bar at the side says that there is more under the edge: with
    // twelve bars on a small phone nothing else would.
    Widget page(ScrollController scroll, List<Widget> children) => Scrollbar(
      controller: scroll,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(
          SongBars.margin,
          8,
          SongBars.margin,
          16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
    final name = [
      _nameField(context),
      if (_artistOpen) ...[const SizedBox(height: 16), _artistField(context)],
      if (_draft.moved.isNotEmpty) _movedLine(context),
      const SizedBox(height: 16),
    ];
    final chords = [
      SongBars(draft: _draft, bar: bar, half: _half, onChosen: _choose),
      // Under the bars, which do not move when it comes and goes.
      if (_draft.chordsChanged)
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            key: const Key('songRestore'),
            onPressed: _restoreChords,
            icon: const Icon(Icons.undo),
            label: Text(AppLocalizations.of(context).songRestoreChords),
          ),
        ),
    ];
    final played = [_howItIsPlayed(context)];
    // A phone on its side: the bars on the right, and beside them what the
    // song is, or the chords to choose from.
    if (sideways) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: panel == null
                ? page(_playedScroll, [...name, ...played])
                : Align(alignment: Alignment.bottomCenter, child: panel),
          ),
          Expanded(child: page(_songScroll, chords)),
        ],
      );
    }
    return Column(
      children: [
        Expanded(
          child: page(_songScroll, [
            ...name,
            ...played,
            const SizedBox(height: 16),
            ...chords,
          ]),
        ),
        if (panel != null)
          // With very large text it scrolls, and the bars stay in sight.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: room.maxHeight * 0.66),
            child: panel,
          ),
      ],
    );
  }

  /// A long name goes on under itself (maxLines null), to be read whole: one
  /// line would cut it at the edge, or at the button of the artist. It is
  /// still one line of text.
  static final _nameFormatters = [
    FilteringTextInputFormatter.singleLineFormatter,
    LengthLimitingTextInputFormatter(Song.titleLength),
  ];

  /// An artist's field opened and left empty gives its line back: when the
  /// writing is over, not at every loss of focus, which would move what is
  /// under the finger.
  void _closeEmptyArtist() {
    if (_draft.song.artist.isEmpty) _artistOpen = false;
  }

  Widget _nameField(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextField(
      key: const Key('songName'),
      controller: _name,
      focusNode: _nameFocus,
      textCapitalization: TextCapitalization.sentences,
      // From the name to the artist, when its field is there.
      textInputAction: _artistOpen
          ? TextInputAction.next
          : TextInputAction.done,
      minLines: 1,
      maxLines: null,
      keyboardType: TextInputType.text,
      inputFormatters: _nameFormatters,
      // A name proposed by the app is replaced by the first letter typed.
      onTap: () {
        if (_draft.saved == null && _name.text == _named) {
          _name.selection = TextSelection(
            baseOffset: 0,
            extentOffset: _named.length,
          );
        }
      },
      decoration: InputDecoration(
        labelText: l10n.songName,
        helperText: switch (_copyOf) {
          final title? => l10n.songCopyOf(title),
          null => widget.received ? l10n.songReceivedHint : null,
        },
        helperMaxLines: 2,
        suffixIcon: _artistOpen ? null : _artistButton(context),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(LowEndShape.fieldRadius),
          ),
        ),
      ),
    );
  }

  /// At the end of the name, where it takes no line of its own: opens the
  /// field of the artist, ready to write in.
  Widget _artistButton(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    widthFactor: 1,
    heightFactor: 1,
    child: TextButton.icon(
      key: const Key('songArtistOpen'),
      onPressed: () {
        setState(() => _artistOpen = true);
        _artistFocus.requestFocus();
      },
      // In the colour of touch: in ivory it reads as a piece of the name.
      style: TextButton.styleFrom(
        foregroundColor: LowEndColors.of(context).pressFill,
      ),
      iconAlignment: IconAlignment.end,
      icon: const Icon(Icons.expand_more),
      label: Text(
        AppLocalizations.of(context).songArtistOpen,
        semanticsLabel: AppLocalizations.of(context).songArtistAdd,
      ),
    ),
  );

  Widget _artistField(BuildContext context) => TextField(
    key: const Key('songArtist'),
    controller: _artist,
    focusNode: _artistFocus,
    textCapitalization: TextCapitalization.words,
    textInputAction: TextInputAction.done,
    minLines: 1,
    maxLines: null,
    keyboardType: TextInputType.text,
    inputFormatters: _nameFormatters,
    onChanged: _draft.setArtist,
    onSubmitted: (_) => setState(_closeEmptyArtist),
    decoration: InputDecoration(
      labelText: AppLocalizations.of(context).songArtist,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(LowEndShape.fieldRadius),
        ),
      ),
    ),
  );

  /// "In the saved song: ♩ = 72", for what had been changed in Harmony or on
  /// the metronome, with a button to take it back.
  Widget _movedLine(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final saved = _draft.saved!;
    final values = [
      for (final field in SongField.values)
        if (_draft.moved.contains(field))
          switch (field) {
            SongField.key => songKeyName(
              context,
              saved.pitchClass,
              minor: saved.giro.minor,
              flat: saved.flat,
            ),
            SongField.signature => saved.signature.label,
            SongField.bpm =>
              '${saved.signature.beatUnit.symbol} = ${saved.bpm}',
            SongField.style => styleNameOf(l10n, saved.style),
          },
    ].join(', ');
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 16, top: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.songSavedAs(values),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          TextButton(
            key: const Key('songPutBack'),
            onPressed: _draft.putBack,
            child: Text(l10n.songPutBack),
          ),
        ],
      ),
    );
  }

  /// The key, how many bars and the meter; then the style and the tempo. The
  /// narrow fields are as wide as a bar of the lines of four under them, so
  /// that the edges of the page meet.
  Widget _howItIsPlayed(BuildContext context) => LayoutBuilder(
    builder: (context, room) {
      final bar = (room.maxWidth - 3 * rowGap) / 4;
      return Column(
        children: [
          // The label of a field is on its edge: room for it to grow.
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _keyField(context)),
              const SizedBox(width: rowGap),
              SizedBox(width: bar, child: _lengthField(context)),
              const SizedBox(width: rowGap),
              SizedBox(width: bar, child: _meterField(context)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _styleField(context)),
              const SizedBox(width: rowGap),
              SizedBox(width: bar, child: _tempoField(context)),
            ],
          ),
        ],
      );
    },
  );

  Widget _keyField(BuildContext context) {
    final song = _draft.song;
    return LabeledField(
      key: const Key('songKey'),
      label: AppLocalizations.of(context).songKey,
      value: songKeyName(
        context,
        song.pitchClass,
        minor: song.giro.minor,
        flat: song.flat,
      ),
      fitValue: true,
      onTap: () => showSongKeySheet(context, _draft),
    );
  }

  Widget _lengthField(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final length = _draft.giro.length;
    return Builder(
      builder: (field) => LabeledField(
        key: const Key('songLength'),
        label: l10n.songBars,
        value: '$length',
        fitValue: true,
        onTap: () async {
          final picked = await showChoiceMenu<int>(
            anchor: field,
            selected: length,
            choices: [
              for (final n in Song.lengths) Choice(value: n, title: '$n'),
            ],
          );
          if (picked == null || !mounted) return;
          _draft.setLength(picked);
          if ((_bar ?? 0) >= picked) setState(() => _bar = null);
        },
      ),
    );
  }

  Widget _meterField(BuildContext context) {
    final signature = _draft.song.signature;
    return LabeledField(
      key: const Key('songSignature'),
      label: AppLocalizations.of(context).songMeter,
      value: signature.label,
      fitValue: true,
      onTap: () async {
        final s = await askSignature(context, current: signature);
        if (s != null && mounted) _draft.setSignature(s);
      },
    );
  }

  Widget _styleField(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = _draft.song.style;
    return Builder(
      builder: (field) => LabeledField(
        key: const Key('songStyle'),
        label: l10n.songStyle,
        value: styleNameOf(l10n, style),
        leading: styleIconOf(style),
        fitValue: true,
        onTap: () async {
          // The walking bass may be chosen: it is read meanwhile.
          _draft.harmony.prepareBass();
          final picked = await showChoiceMenu<HarmonyStyle>(
            anchor: field,
            selected: style,
            choices: [
              for (final s in HarmonyStyle.values)
                Choice(
                  value: s,
                  title: styleNameOf(l10n, s),
                  leading: styleIconOf(s),
                ),
            ],
          );
          if (picked != null && mounted) _draft.setStyle(picked);
        },
      ),
    );
  }

  Widget _tempoField(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bpm = _draft.song.bpm;
    return LabeledField(
      key: const Key('songTempo'),
      typed: true,
      label: l10n.tempoLabel,
      value: '$bpm',
      spoken: l10n.bpmValue('$bpm'),
      fitValue: true,
      onTap: () async {
        final typed = await askTempo(context, _draft.metronome);
        if (typed != null && mounted) _draft.setBpm(typed);
      },
    );
  }
}
