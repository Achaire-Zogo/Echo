import 'package:flutter/material.dart';

class CoverAgendaScreen extends StatelessWidget {
  const CoverAgendaScreen({super.key, required this.onRevealSecureSpace});

  final VoidCallback onRevealSecureSpace;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onLongPress: onRevealSecureSpace,
          child: const Text('Agenda scolaire'),
        ),
        actions: [
          IconButton(
            tooltip: 'Ouvrir discrètement',
            onPressed: onRevealSecureSpace,
            icon: const Icon(Icons.lock_open_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Lundi 21 décembre', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  '4 cours · 2 devoirs · 1 rappel',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const _AgendaItem(
            time: '08:00',
            subject: 'Mathématiques',
            detail: 'Exercices 4 à 8 — chapitre 6',
          ),
          const _AgendaItem(
            time: '10:00',
            subject: 'Histoire',
            detail: 'Réviser la carte de l’Afrique centrale',
          ),
          const _AgendaItem(
            time: '13:00',
            subject: 'Physique',
            detail: 'Contrôle court mercredi',
          ),
          const _AgendaItem(
            time: '15:00',
            subject: 'Français',
            detail: 'Lecture : chapitre 3',
          ),
        ],
      ),
    );
  }
}

class _AgendaItem extends StatelessWidget {
  const _AgendaItem({
    required this.time,
    required this.subject,
    required this.detail,
  });

  final String time;
  final String subject;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Text(
              time,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.indigo,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(subject, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(detail, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
