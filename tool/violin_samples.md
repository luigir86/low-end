# Violin recording (the tuner's tuning fork)

The files are in `assets/violin/` (`a4_left.flac`, `a4_right.flac`: the two
channels of one stereo sound, each mono 48 kHz 16-bit FLAC, about 1.1 MB in
all), read the first time the tuning fork is touched (`ViolinToneOutput`).

## Source

`Violin.arco.mf.sulA.A4B4.aiff` from the **Musical Instrument Samples** of
the University of Iowa Electronic Music Studios
(https://theremin.music.uiowa.edu/MISviolin.html): a violin bowed on the
open A string, mezzo forte, one long down-bow, recorded dry (44.1 kHz,
16-bit, mono). The site says the samples "may be downloaded and used for any
projects, without restrictions" (https://theremin.music.uiowa.edu/MIS.html);
they are credited in the About dialog and the licences page all the same.
Only the first note of the file (A4, 2.4 s to 8.0 s) is used.

Chosen by Luigi on 6 December 2026 by ear, after many trials (VSCO 2 CE's
solo violin was rejected: its vibrato makes the volume pulse). The demos are
in the project files, `audio-demo/la-violino/` (the one chosen is 28).

## How the file is made

`python3 tool/prepare_violin.py Violin.arco.mf.sulA.A4B4.aiff assets/violin`
(needs Python 3 with numpy, and ffmpeg; it is run once, not by the build):

1. The pitch is followed every 5 ms and the recording is resampled so that
   it stays at **440 Hz**, three passes: within about ±1 cent (the
   recording was 8 cents flat and wandered a few cents). Any other
   reference is then exact too, by play speed alone.
2. The violin's body is brought forward (+2.5 dB at 2.3 kHz, +2 dB at
   3.3 kHz, the "bridge hill") and the top softened (−4 dB above 9 kHz).
3. The swell of the bow is evened out, leaving about 2 dB of life.
4. The first bow stroke (0.45 s) is kept as recorded, then **long bows**: the
   steady part of the note down, the same turned round up, joined at each
   turn of the bow by a 0.15 s crossfade with a small breath (−2.5 dB).
5. A **hall** in stereo (2.3 s, early reflections a little different on each
   side, 40% wet), wrapped round the loop so that the end leads into the
   start without a seam; the violin is in the centre.
6. One file: the first bow stroke, then the 9.1 s loop starting at
   **0.6 s** (`ViolinToneOutput.loopStart`); SoLoud loops from there to the
   end. Levelled to the loudness of the synthetic tone it replaced, its
   peaks just below full scale.

If the file is made again, check `loopStart` against the frame the script
prints.
