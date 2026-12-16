/// Steckbrief für Profile ohne App (und freiwillig für das eigene Profil).
///
/// Die Schlüssel ("frage:antwort") sind im Backend festgelegt
/// (`app.is_trait_key`). Vorschläge entstehen aus den Wünschen von Leuten
/// mit denselben Antworten.
class TraitQuestion {
  const TraitQuestion(this.id, this.answers, {this.maxAnswers = 1});

  final String id;
  final List<String> answers;
  final int maxAnswers;

  String key(String answer) => '$id:$answer';
}

const traitQuestions = [
  TraitQuestion('age', ['18_29', '30_49', '50_64', '65_plus']),
  TraitQuestion('leisure', ['cozy', 'active', 'travel', 'creative']),
  TraitQuestion('style', ['practical', 'classic', 'modern', 'quirky']),
  TraitQuestion('social', ['quiet', 'outgoing']),
  TraitQuestion('gift', ['experience', 'useful', 'personal', 'treat']),
  TraitQuestion('topic', [
    'cooking',
    'garden',
    'tech',
    'books',
    'sport',
    'beauty',
    'music',
    'home',
  ], maxAnswers: 3),
];

/// Ab so vielen Antworten gibt es Vorschläge (wie im Backend).
const minTraits = 3;
