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

/// English meanings of the German samples, shown beside them when the demo
/// runs in English (the spoken sentences stay German — the product is for
/// German speech).
const sampleMeanings = <String, String>{
  'zwei brötchen bitte': 'two bread rolls, please',
  'Ich brauche Hilfe.': 'I need help.',
  'Zwei Brötchen, bitte.': 'Two bread rolls, please.',
  'Zwei Brötchen?': 'Two bread rolls?',
  'Ich brauche hilfe': 'I need help',
  'termin vereinbaren': 'make an appointment',
  'Ich möchte einen Termin vereinbaren.': 'I would like to make an appointment.',
  'Termin vereinbaren?': 'Make an appointment?',
  'Brauche Hilfe.': 'Need help.',
};
