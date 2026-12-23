import 'package:flutter/material.dart';

/// Conseils adaptés à la situation de la victime ou du témoin.
/// Le ton reste simple, chaleureux et jamais culpabilisant.
class AdviceSituation {
  const AdviceSituation({
    required this.id,
    required this.icon,
    required this.title,
    required this.summary,
    required this.tips,
  });

  final String id;
  final IconData icon;
  final String title;
  final String summary;
  final List<String> tips;
}

const guidanceSituations = <AdviceSituation>[
  AdviceSituation(
    id: 'immediate-danger',
    icon: Icons.emergency_outlined,
    title: 'Je suis en danger maintenant',
    summary: 'Violence, menace proche, peur pour ce soir.',
    tips: [
      'Éloignez-vous de la personne et rejoignez un endroit fréquenté : salle des professeurs, infirmerie, boutique, voisinage.',
      'Prévenez tout de suite un adulte de confiance, même par un simple message : « viens me chercher ».',
      'Numéros d’urgence au Cameroun : police 117, pompiers 118, SAMU 119. Appelez si vous pouvez le faire sans vous mettre en danger.',
      'Oubliez le téléphone et les preuves pour l’instant : votre sécurité passe avant tout. Vous pourrez documenter plus tard.',
      'Si le danger vient de la maison, cherchez refuge chez un proche, un voisin de confiance ou un responsable de l’établissement.',
    ],
  ),
  AdviceSituation(
    id: 'adult-blackmail',
    icon: Icons.no_accounts_outlined,
    title: 'Un adulte me fait du chantage',
    summary: 'Notes, examen ou faveurs exigées par quelqu’un qui a de l’autorité.',
    tips: [
      'Ce n’est pas votre faute. Jamais. Abuser de son autorité est la faute de l’adulte, pas de l’élève.',
      'Ne cédez pas « pour protéger votre avenir » : céder ne protège rien, cela donne davantage de pouvoir au chantage.',
      'Évitez de vous retrouver seule avec cette personne. Si une retenue est imposée, restez visible, porte ouverte, ou faites-vous accompagner.',
      'Conservez tout : messages, notes, dates, lieux, témoins. Même un petit détail peut confirmer votre parole plus tard.',
      'Une menace sur les notes ou l’examen est interdite : aucun enseignant n’a ce droit. Signaler protège justement vos résultats.',
      'Parlez-en rapidement : chaque voix qui se joint à la vôtre rend la protection plus forte — pour vous et pour les autres.',
    ],
  ),
  AdviceSituation(
    id: 'cyberbullying',
    icon: Icons.phonelink_erase_outlined,
    title: 'Je subis du cyberharcèlement',
    summary: 'Messages, groupes, rumeurs ou images partagées en ligne.',
    tips: [
      'Ne répondez pas aux provocations : toute réponse alimente le harcèlement.',
      'Ne supprimez rien tout de suite : capturez d’abord les messages, avec les dates et les noms de comptes visibles.',
      'Bloquez et signalez les comptes seulement après avoir conservé les preuves.',
      'Quittez ou mettez en silencieux les groupes hostiles : vous ne perdez rien d’important.',
      'Ne partagez jamais d’image intime, même sous la pression. Et si c’est déjà arrivé, ce n’est pas votre faute : parlez-en, la loi vous protège.',
      'Méfiez-vous des regards sur votre écran : utilisez l’agenda de couverture et la sortie rapide.',
    ],
  ),
  AdviceSituation(
    id: 'school-bullying',
    icon: Icons.groups_outlined,
    title: 'Moqueries et exclusion à l’école',
    summary: 'Humiliations répétées, isolement, brimades.',
    tips: [
      'Notez chaque incident avec la date, le lieu et les témoins : c’est la répétition qui caractérise le harcèlement.',
      'Restez avec des camarades de confiance aux moments à risque : récréations, sortie des cours, trajet.',
      'Ne changez pas qui vous êtes pour leur plaire : le problème vient d’eux, pas de vous.',
      'Ne répondez pas par la violence : elle retournerait la situation contre vous.',
      'Parlez-en tôt : le harcèlement s’arrête rarement tout seul, et se taire ne le fait pas cesser.',
    ],
  ),
  AdviceSituation(
    id: 'witness',
    icon: Icons.visibility_outlined,
    title: 'Je suis témoin',
    summary: 'Je vois quelqu’un d’autre subir du harcèlement.',
    tips: [
      'Votre voix compte autant que la sienne : un signalement de témoin est une voix indépendante dans le coffre collectif.',
      'Ne relayez jamais les moqueries, même par un rire ou un partage : le silence des témoins protège le harceleur.',
      'Soutenez discrètement la victime : « je t’ai vue, ce n’est pas normal, tu n’es pas seule ».',
      'Ne confrontez pas le harceleur seul : cela peut aggraver la situation pour vous deux.',
      'Documentez ce que vous voyez avec des dates et des faits, sans interprétation.',
    ],
  ),
  AdviceSituation(
    id: 'watched-phone',
    icon: Icons.screen_search_desktop_outlined,
    title: 'Mon téléphone est contrôlé',
    summary: 'Quelqu’un inspecte ou surveille votre téléphone.',
    tips: [
      'L’application ressemble à un simple agenda : utilisez-la vraiment comme un agenda pour qu’elle reste crédible.',
      'Votre espace sécurisé n’apparaît nulle part : il n’existe que si vous saisissez votre code.',
      'Documentez de préférence quand vous êtes seule et en sécurité. En cas d’approche, la sortie rapide ramène à l’agenda.',
      'Ne parlez de l’application à personne, même à des amis proches : le secret la protège.',
      'Les notifications de l’application restent volontairement neutres, mais vérifiez vos autres applications : galerie, messages, historique.',
    ],
  ),
];

const guidanceAfterReport = <String>[
  'Rien ne vous identifie : ni nom, ni numéro — seulement une empreinte technique.',
  'Un dossier s’ouvre quand plusieurs voix indépendantes se rejoignent, ou immédiatement en cas de danger grave.',
  'Le conseiller d’orientation lit votre témoignage dans son navigateur et fait avancer le dossier.',
  'Continuez à documenter après le signalement : chaque nouvel élément renforce le dossier.',
  'Vous pouvez revenir à tout moment : le coffre garde vos éléments sur ce téléphone.',
];

/// Conseil court affiché dans le formulaire, selon le mode choisi.
String composerAdviceFor({required bool dangerImmediate, required String mode}) {
  if (dangerImmediate) {
    return 'Danger immédiat : votre sécurité d’abord. Si vous le pouvez, éloignez-vous et appelez le 117 (police) ou le 119 (SAMU) avant même de compléter ce signalement.';
  }
  return switch (mode) {
    'speak' =>
      'Écrire librement aide déjà : personne ne lira ce texte tant que vous ne choisirez pas de le transformer en signalement.',
    'document' =>
      'Notez dates, lieux et témoins précisément : ce sont ces détails qui rendent votre parole difficile à contester.',
    _ =>
      'Un alias suffit pour la personne concernée. Plus votre récit est daté et précis, plus le recoupement avec d’autres voix sera fiable.',
  };
}
