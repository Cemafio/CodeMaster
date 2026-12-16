import '../models/learning_models.dart';

/// Thèmes disponibles pour classer les leçons créées dans l’espace admin.
const categories = <LearningCategory>[
  // LearningCategory(
  //   id: 'panneaux',
  //   title: 'Panneaux',
  //   subtitle: 'Lire la route',
  //   icon: 'signpost',
  //   colorValue: 0xFF38A878,
  // ),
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
