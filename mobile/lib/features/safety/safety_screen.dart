import 'package:flutter/material.dart';

import '../../core/theme/declic_theme.dart';

class SafetyScreen extends StatelessWidget {
  const SafetyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sécurité et limites')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Text(
            'Cette application réduit certains risques. Elle ne peut pas tous les supprimer.',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 18),
          const _SafetyBlock(
            icon: Icons.phone_android_rounded,
            title: 'Si quelqu’un contrôle le téléphone',
            body: 'Utilisez la sortie rapide, verrouillez l’écran et évitez de laisser des brouillons visibles. Le camouflage ne protège pas contre une analyse technique complète.',
          ),
          const _SafetyBlock(
            icon: Icons.graphic_eq_rounded,
            title: 'Voix, visages et décor',
            body: 'La voix modifiée et le floutage réduisent l’identification directe, mais le décor, l’uniforme ou le récit peuvent encore vous reconnaître.',
          ),
          const _SafetyBlock(
            icon: Icons.verified_outlined,
            title: 'Preuve d’intégrité',
            body: 'Une empreinte prouve qu’un fichier n’a pas changé après enregistrement. Elle ne prouve pas automatiquement que les faits sont vrais.',
          ),
          const _SafetyBlock(
            icon: Icons.emergency_outlined,
            title: 'Danger immédiat',
            body: 'Le coffre collectif ne doit pas retarder une urgence. Le canal de danger grave doit être expliqué et validé avec les responsables de protection de l’enfance.',
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: DeclicPalette.deepWater,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              'Vous gardez le contrôle : parler, documenter ou signaler sont trois choix séparés.',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _SafetyBlock extends StatelessWidget {
  const _SafetyBlock({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: DeclicPalette.waveSoft,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: DeclicPalette.wave),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 5),
                Text(body, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
