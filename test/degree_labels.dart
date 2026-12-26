import 'package:low_end/features/harmony/harmony_music.dart';

/// The Roman numerals of the giro by the pitch class of the root they
/// stand on ("ii" on E in D, or "vi · VI" where two chords share a root);
/// empty outside a progression. Only the tests read them now: the circle
/// shows notes alone since 9 December 2026.
Map<int, String> degreeLabels(HarmonyMusic music) {
  if (!music.showsKey) return const {};
  final labels = <int, List<String>>{};
  for (final chord in music.giro.bars) {
    final root = (music.pitchClass + chord.offset) % 12;
    final list = labels.putIfAbsent(root, () => []);
    if (!list.contains(chord.numeral)) list.add(chord.numeral);
  }
  return {for (final e in labels.entries) e.key: e.value.join(' · ')};
}
