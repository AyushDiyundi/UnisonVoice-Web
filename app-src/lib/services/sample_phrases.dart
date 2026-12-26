/// The fixed German sample utterances every fake engine draws from. One
/// source of truth: the demo cloud, the offline ASR and the phrase matcher
/// all render these (changing demo content means changing this file only).
library;

/// Lower-case raw forms as the fake ASR "hears" them (index = frameCount % len).
const sampleRawPhrases = <String>[
  'zwei brötchen bitte',
  'ich brauche hilfe',
  'termin vereinbaren',
];

/// The polished phrase-matcher targets, title-cased. Order differs from the
/// raw list where the matcher's best match needs it; similarity scoring makes
/// the pairing work.
const sampleMatcherPhrases = <String>[
  'Ich brauche Hilfe',
  'Zwei Brötchen bitte',
  'Ich möchte einen Termin vereinbaren',
];
