import '../models/learning_models.dart';

/// Jeu de démonstration fictif, non officiel et à adapter aux règles locales.
const categories = <LearningCategory>[
  LearningCategory(
    id: 'panneaux',
    title: 'Panneaux',
    subtitle: 'Lire la route',
    icon: 'signpost',
    colorValue: 0xFF38A878,
  ),
  LearningCategory(
    id: 'priorites',
    title: 'Priorités',
    subtitle: 'Savoir qui passe',
    icon: 'alt_route',
    colorValue: 0xFF4B83E6,
  ),
  LearningCategory(
    id: 'circulation',
    title: 'Circulation',
    subtitle: 'Partager la chaussée',
    icon: 'traffic',
    colorValue: 0xFFF2A53B,
  ),
  LearningCategory(
    id: 'vitesse',
    title: 'Vitesse',
    subtitle: 'Adapter son allure',
    icon: 'speed',
    colorValue: 0xFFEF7061,
  ),
  LearningCategory(
    id: 'stationnement',
    title: 'Arrêt & stationnement',
    subtitle: 'Se garer avec soin',
    icon: 'local_parking',
    colorValue: 0xFF8B72D9,
  ),
  LearningCategory(
    id: 'intersections',
    title: 'Intersections',
    subtitle: 'Observer avant d’agir',
    icon: 'intersections',
    colorValue: 0xFF37A9B7,
  ),
  LearningCategory(
    id: 'securite',
    title: 'Sécurité',
    subtitle: 'Protéger chacun',
    icon: 'health_and_safety',
    colorValue: 0xFFE9769A,
  ),
  LearningCategory(
    id: 'conducteur',
    title: 'Conducteur',
    subtitle: 'Rester concentré',
    icon: 'steering',
    colorValue: 0xFF657A91,
  ),
];

const _topics = <String, List<String>>{
  'panneaux': [
    'Que signifie un panneau triangulaire bordé de rouge ?',
    'Que vous indique un panneau rond à bord rouge ?',
    'À quoi sert généralement un panneau rond bleu ?',
    'Comment reconnaître un panneau de priorité ?',
    'Que faut-il faire devant un panneau STOP ?',
    'Que signifie un panneau de limitation de vitesse ?',
    'Pourquoi les panneaux temporaires sont-ils importants ?',
    'Que vous apprend un panneau de direction ?',
    'Que signifie un panneau de fin d’interdiction ?',
    'Quel est le bon réflexe face à un panneau inconnu ?',
  ],
  'priorites': [
    'À une intersection sans signalisation, quel réflexe adopter ?',
    'Que faire lorsqu’un agent règle la circulation ?',
    'À l’approche d’un véhicule prioritaire en intervention, comment réagir ?',
    'À un STOP, quand peut-on repartir ?',
    'En présence d’un cédez-le-passage, que faut-il faire ?',
    'Avant de s’engager sur une voie prioritaire, que vérifier ?',
    'Pourquoi faut-il ralentir à l’approche d’un passage piéton ?',
    'Un autre véhicule est déjà engagé dans le carrefour : que faire ?',
    'Comment aborder une intersection avec visibilité réduite ?',
    'Un panneau règle la priorité : quelle règle suivre ?',
  ],
  'circulation': [
    'Avant de changer de voie, quelle vérification faire ?',
    'Comment garder une distance de sécurité suffisante ?',
    'Quand utiliser les clignotants ?',
    'Quelle conduite adopter dans un trafic dense ?',
    'Avant de dépasser, que faut-il s’assurer ?',
    'Comment partager la route avec un cycliste ?',
    'Que faire si la chaussée est encombrée ?',
    'Pourquoi regarder loin devant en circulant ?',
    'À l’approche d’un véhicule lent, comment rester prudent ?',
    'Comment faciliter une insertion sans danger ?',
  ],
  'vitesse': [
    'Comment choisir une vitesse adaptée à la pluie ?',
    'La visibilité diminue : que faire de son allure ?',
    'À quoi sert une limitation de vitesse affichée ?',
    'Pourquoi la distance d’arrêt augmente-t-elle avec la vitesse ?',
    'Comment aborder un virage que l’on connaît mal ?',
    'En zone fréquentée, quel principe guider votre allure ?',
    'La circulation ralentit devant vous : comment réagir ?',
    'Pourquoi éviter les accélérations brusques ?',
    'Une chaussée glissante impose quel comportement ?',
    'Quand faut-il ralentir même sous la limite affichée ?',
  ],
  'stationnement': [
    'Avant de quitter un stationnement, que faut-il observer ?',
    'Quelle différence entre arrêt bref et stationnement ?',
    'Pourquoi éviter de se garer près d’un passage piéton ?',
    'Comment signaler une manœuvre de stationnement ?',
    'Que vérifier avant d’ouvrir sa portière côté circulation ?',
    'Où vaut-il mieux éviter de s’immobiliser ?',
    'Après avoir garé le véhicule, quelles précautions prendre ?',
    'Comment se garer sans gêner les autres usagers ?',
    'Que faire si la place disponible est trop étroite ?',
    'Pourquoi contrôler les angles morts avant une manœuvre ?',
  ],
  'intersections': [
    'Quel est le premier réflexe avant de franchir un carrefour ?',
    'Comment tourner à gauche en restant prévisible ?',
    'Un feu passe à l’orange : quelle décision dépend du contexte ?',
    'Pourquoi vérifier les angles morts dans un carrefour ?',
    'Comment s’engager lorsque le carrefour risque d’être bloqué ?',
    'À l’approche d’un rond-point, que faut-il observer ?',
    'Comment traverser une intersection à faible visibilité ?',
    'Quand contrôler une nouvelle fois avant de tourner ?',
    'Pourquoi annoncer sa direction suffisamment tôt ?',
    'Que faire si un piéton traverse pendant votre manœuvre ?',
  ],
  'securite': [
    'Pourquoi attacher sa ceinture même pour un court trajet ?',
    'Que faire si vous ressentez une forte fatigue ?',
    'Comment réagir lorsqu’un enfant se trouve près de la chaussée ?',
    'Pourquoi garder une distance plus grande sous la pluie ?',
    'En cas de panne, quelle est la priorité ?',
    'Quel comportement adopter près d’un véhicule arrêté ?',
    'Pourquoi vérifier les équipements avant de partir ?',
    'Comment protéger les passagers les plus fragiles ?',
    'Que faire en cas de visibilité réduite la nuit ?',
    'Pourquoi anticiper les erreurs possibles des autres usagers ?',
  ],
  'conducteur': [
    'Un message arrive sur votre téléphone : que faire ?',
    'Comment l’alcool affecte-t-il la conduite ?',
    'Pourquoi éviter de conduire sous l’effet de médicaments sédatifs ?',
    'Comment préserver son attention sur un long trajet ?',
    'Vous êtes énervé : comment retrouver une conduite sûre ?',
    'Pourquoi régler son siège et ses rétroviseurs avant de démarrer ?',
    'Que faire si vous ne connaissez pas votre itinéraire ?',
    'Comment réagir sans agressivité face à une erreur d’autrui ?',
    'Pourquoi faire une pause régulière lors d’un long voyage ?',
    'Avant de prendre le volant, quel état vérifier chez soi ?',
  ],
};

const _explanations = <String, String>{
  'panneaux':
      'Les panneaux donnent des indications à anticiper. Repérez leur forme, leur couleur et leur emplacement, puis adaptez votre conduite.',
  'priorites':
      'La priorité se prépare en observant la signalisation, les autres véhicules et les usagers vulnérables. Engagez-vous seulement si la situation est sûre.',
  'circulation':
      'Une conduite prévisible repose sur l’observation, le clignotant et une marge suffisante autour du véhicule.',
  'vitesse':
      'La vitesse doit rester adaptée à la route, à la visibilité, au trafic et à l’adhérence, même lorsque la limite permet davantage.',
  'stationnement':
      'Une manœuvre sûre se fait lentement, après observation de l’environnement et sans gêner ni masquer les autres usagers.',
  'intersections':
      'À une intersection, ralentissez, cherchez les indices de priorité et vérifiez les deux côtés avant de poursuivre.',
  'securite':
      'La sécurité passe par l’anticipation, la protection des personnes et une conduite adaptée aux conditions du moment.',
  'conducteur':
      'Le conducteur doit rester disponible et concentré. Reportez toute distraction et faites une pause dès que nécessaire.',
};

const _answers = <String, List<String>>{
  'panneaux': [
    'Lire la forme et le symbole, puis adapter mon allure',
    'M’arrêter devant chaque panneau, sans exception',
    'Suivre le véhicule devant moi sans observer',
  ],
  'priorites': [
    'Ralentir, vérifier la priorité et céder si nécessaire',
    'M’engager le premier pour libérer le carrefour',
    'Me fier uniquement au véhicule derrière moi',
  ],
  'circulation': [
    'Contrôler autour de moi et signaler ma manœuvre',
    'Changer de direction brusquement',
    'Me rapprocher du véhicule voisin',
  ],
  'vitesse': [
    'Réduire l’allure selon l’adhérence et la visibilité',
    'Garder la même vitesse si la limite le permet',
    'Freiner tardivement au milieu du virage',
  ],
  'stationnement': [
    'Observer, signaler puis manœuvrer lentement',
    'Reculer rapidement sans contrôle',
    'Ouvrir la portière vers la circulation sans regarder',
  ],
  'intersections': [
    'Ralentir, observer les usagers et suivre les indications',
    'M’engager pour évaluer la priorité au milieu du carrefour',
    'Accélérer avant d’arriver à l’intersection',
  ],
  'securite': [
    'Prévenir le risque et protéger les personnes',
    'Détourner mon attention de la route',
    'Continuer même si je suis trop fatigué',
  ],
  'conducteur': [
    'Rester concentré et reporter toute distraction',
    'Répondre rapidement puis regarder la route',
    'Consulter mon téléphone en roulant',
  ],
};

const _trueFalse = <String, (String, bool)>{
  'panneaux': ('un triangle bordé de rouge annonce souvent un danger.', true),
  'priorites': ('à un STOP, un simple ralentissement suffit toujours.', false),
  'circulation': (
    'il est prudent de contrôler avant de changer de voie.',
    true,
  ),
  'vitesse': ('la pluie peut nécessiter de réduire son allure.', true),
  'stationnement': (
    'une portière peut être ouverte côté circulation sans contrôle.',
    false,
  ),
  'intersections': (
    'il faut observer avant de s’engager dans un carrefour.',
    true,
  ),
  'securite': ('la ceinture est utile même lors d’un trajet court.', true),
  'conducteur': (
    'une notification sur le téléphone peut détourner l’attention.',
    true,
  ),
};

List<String> _rotatedAnswers(String categoryId, int index) {
  final source = _answers[categoryId]!;
  final shift = index % source.length;
  return [...source.skip(shift), ...source.take(shift)];
}

const _panelSignKinds = <RoadSignKind>[
  RoadSignKind.dangerCurve,
  RoadSignKind.slipperyRoad,
  RoadSignKind.noEntry,
  RoadSignKind.speedLimit,
  RoadSignKind.straightAhead,
  RoadSignKind.cycleTrack,
  RoadSignKind.parking,
  RoadSignKind.pedestrianCrossing,
  RoadSignKind.stop,
  RoadSignKind.yield,
];

String _panelMeaning(RoadSignKind kind) => switch (kind) {
  RoadSignKind.dangerCurve => 'Virage dangereux',
  RoadSignKind.slipperyRoad => 'Chaussée glissante',
  RoadSignKind.noEntry => 'Sens interdit',
  RoadSignKind.speedLimit => 'Vitesse limitée à 50 km/h',
  RoadSignKind.straightAhead => 'Direction tout droit obligatoire',
  RoadSignKind.cycleTrack => 'Piste réservée aux cyclistes',
  RoadSignKind.parking => 'Zone de stationnement',
  RoadSignKind.pedestrianCrossing => 'Passage piéton à proximité',
  RoadSignKind.stop => 'Arrêt complet obligatoire',
  RoadSignKind.yield => 'Cédez le passage',
};

List<String> _panelQuestionAnswers(int index) {
  final correctKind = _panelSignKinds[index];
  final correctMeaning = _panelMeaning(correctKind);
  final distractors = [
    _panelMeaning(_panelSignKinds[(index + 1) % _panelSignKinds.length]),
    _panelMeaning(_panelSignKinds[(index + 2) % _panelSignKinds.length]),
  ];
  final correctPosition = index % 3;
  final answers = [...distractors];
  answers.insert(correctPosition, correctMeaning);
  return answers;
}

final lessons = List<Lesson>.unmodifiable([
  for (final category in categories)
    for (var index = 0; index < 5; index++)
      Lesson(
        id: '${category.id}-${index + 1}',
        categoryId: category.id,
        title: '${category.title} · étape ${index + 1}',
        description:
            '${category.subtitle} — notions ${index * 2 + 1} et ${index * 2 + 2}',
        difficulty: index < 2
            ? 'Facile'
            : (index < 4 ? 'Intermédiaire' : 'Avancé'),
        questionCount: 10,
        order: index + 1,
      ),
]);

final questions = List<QuizQuestion>.unmodifiable([
  for (final category in categories)
    for (var index = 0; index < 10; index++)
      QuizQuestion(
        id: '${category.id}-q${index + 1}',
        categoryId: category.id,
        prompt: category.id == 'panneaux'
            ? 'Que signifie ce panneau ?'
            : index % 4 == 1
            ? 'Vrai ou faux : ${_trueFalse[category.id]!.$1}'
            : _topics[category.id]![index],
        answers: category.id == 'panneaux'
            ? _panelQuestionAnswers(index)
            : index % 4 == 1
            ? const ['Vrai', 'Faux']
            : _rotatedAnswers(category.id, index),
        correctAnswer: category.id == 'panneaux'
            ? index % 3
            : index % 4 == 1
            ? (_trueFalse[category.id]!.$2 ? 0 : 1)
            : (3 - (index % 3)) % 3,
        explanation: _explanations[category.id]!,
        difficulty: index < 3 ? 1 : (index < 7 ? 2 : 3),
        type: category.id == 'panneaux'
            ? QuizQuestionType.signIdentification
            : index % 4 == 1
            ? QuizQuestionType.trueFalse
            : (index % 4 == 3
                  ? QuizQuestionType.situation
                  : QuizQuestionType.multipleChoice),
        signKind: category.id == 'panneaux' ? _panelSignKinds[index] : null,
      ),
]);

const roadSigns = <RoadSign>[
  RoadSign(
    name: 'Virage dangereux',
    meaning: 'Annonce un virage qui demande une allure adaptée.',
    explanation:
        'Ralentissez avant le virage et gardez une trajectoire régulière.',
    category: 'Danger',
    kind: RoadSignKind.dangerCurve,
    colorValue: 0xFFEA5A55,
  ),
  RoadSign(
    name: 'Chaussée glissante',
    meaning: 'Signale un risque de perte d’adhérence.',
    explanation: 'Évitez les freinages et changements de direction brusques.',
    category: 'Danger',
    kind: RoadSignKind.slipperyRoad,
    colorValue: 0xFFEA5A55,
  ),
  RoadSign(
    name: 'Sens interdit',
    meaning: 'L’accès à cette voie est interdit depuis cette direction.',
    explanation: 'N’entrez pas dans la voie, même si elle semble libre.',
    category: 'Interdiction',
    kind: RoadSignKind.noEntry,
    colorValue: 0xFFD94848,
  ),
  RoadSign(
    name: 'Vitesse limitée',
    meaning: 'Indique une vitesse maximale autorisée sur la zone concernée.',
    explanation: 'Adaptez toujours votre allure aux conditions réelles.',
    category: 'Interdiction',
    kind: RoadSignKind.speedLimit,
    colorValue: 0xFFD94848,
  ),
  RoadSign(
    name: 'Direction obligatoire',
    meaning: 'Impose de suivre la direction indiquée.',
    explanation: 'Anticipez votre trajectoire avant d’arriver au panneau.',
    category: 'Obligation',
    kind: RoadSignKind.straightAhead,
    colorValue: 0xFF4388DB,
  ),
  RoadSign(
    name: 'Piste cyclable',
    meaning: 'Indique un aménagement réservé ou destiné aux cycles.',
    explanation:
        'Respectez l’espace réservé et vérifiez les cyclistes avant de tourner.',
    category: 'Obligation',
    kind: RoadSignKind.cycleTrack,
    colorValue: 0xFF4388DB,
  ),
  RoadSign(
    name: 'Stationnement',
    meaning: 'Indique une zone où le stationnement est prévu.',
    explanation:
        'Vérifiez les conditions affichées et les éventuelles restrictions.',
    category: 'Indication',
    kind: RoadSignKind.parking,
    colorValue: 0xFF4388DB,
  ),
  RoadSign(
    name: 'Passage piéton',
    meaning: 'Annonce un lieu de traversée des piétons.',
    explanation: 'Ralentissez et soyez prêt à laisser traverser.',
    category: 'Indication',
    kind: RoadSignKind.pedestrianCrossing,
    colorValue: 0xFF4388DB,
  ),
  RoadSign(
    name: 'STOP',
    meaning: 'Impose un arrêt complet avant de poursuivre.',
    explanation:
        'Repartez uniquement lorsque la visibilité et la situation le permettent.',
    category: 'Priorité',
    kind: RoadSignKind.stop,
    colorValue: 0xFFD94848,
  ),
  RoadSign(
    name: 'Cédez-le-passage',
    meaning: 'Impose de laisser passer les usagers prioritaires.',
    explanation:
        'Ralentissez et arrêtez-vous si nécessaire pour laisser la voie libre.',
    category: 'Priorité',
    kind: RoadSignKind.yield,
    colorValue: 0xFFEA5A55,
  ),
];
