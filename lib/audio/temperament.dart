/// PROTOTYPE (not for main): historic temperaments, as cents away from
/// equal temperament for each pitch class counted from C, C being 0.
enum Temperament {
  equal('Equabile', '', [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
  vallotti('Vallotti', 'Barocco: suona in tutte le tonalità, ognuna col suo colore', [
    0, -5.865, -3.91, -1.955, -7.82, 1.955, -7.82, -1.955, -3.91, -5.865, 0, -9.775,
  ]),
  werckmeister3('Werckmeister III', 'Barocco tedesco (Bach): tutte le tonalità, le vicine più dolci', [
    0, -9.775, -7.82, -5.865, -9.775, -1.955, -11.73, -3.91, -7.82, -11.73, -3.91, -7.82,
  ]),
  meantone('Mesotonico', 'Rinascimento: terze pure, poche tonalità; lontano dalla nota di partenza stona', [
    0, -23.951, -6.843, 10.265, -13.686, 3.422, -20.529, -3.422, -27.373, -10.265, 6.843, -17.108,
  ]),
  pythagorean('Pitagorico', 'Medioevo: quinte pure, terze larghe; lontano dalla nota di partenza stona', [
    0, 13.685, 3.91, -5.865, 7.82, -1.955, 11.73, 1.955, 15.64, 5.865, -3.91, 9.775,
  ]);

  const Temperament(this.title, this.hint, this._fromC);

  final String title;
  final String hint;
  final List<double> _fromC;

  bool get isEqual => this == equal;

  /// How far [pitchClass] is from equal temperament, in cents, with the
  /// temperament laid from [start] (its "C") and A kept at the reference.
  double cents(int pitchClass, int start) {
    double raw(int pc) => _fromC[(pc - start + 12) % 12];
    return raw(pitchClass) - raw(9);
  }
}

/// PROTOTYPE hooks: the temperament the sound and the tuner use.
Temperament previewTemperament = Temperament.equal;
int previewStart = 0;
double previewCents(int midiOrPitchClass) =>
    previewTemperament.cents(midiOrPitchClass % 12, previewStart);
