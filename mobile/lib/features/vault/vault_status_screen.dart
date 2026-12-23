import 'package:flutter/material.dart';

import '../../core/models/declic_report.dart';
import '../../core/services/report_vault_controller.dart';
import '../../core/theme/declic_theme.dart';

class VaultStatusScreen extends StatelessWidget {
  const VaultStatusScreen({super.key, required this.controller});

  final ReportVaultController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Coffre à témoignages')),
      body: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final reports = controller.reports;
          return ListView(
            padding: const EdgeInsets.all(22),
            children: [
              Text(
                'Une voix isolée peut rester verrouillée. Plusieurs voix indépendantes peuvent ouvrir un examen.',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 10),
              Text(
                'Le serveur ne doit voir que des enveloppes chiffrées et des empreintes de recoupement.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              if (reports.isEmpty)
                const _EmptyVault()
              else
                ...reports.map(
                  (report) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _ReportCard(report: report, controller: controller),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyVault extends StatelessWidget {
  const _EmptyVault();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: DeclicPalette.waveSoft,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          const Icon(Icons.lock_outline_rounded, size: 42, color: DeclicPalette.wave),
          const SizedBox(height: 14),
          Text(
            'Le coffre est vide',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Documentez un premier incident sans être obligé de le signaler.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.controller});

  final DeclicReport report;
  final ReportVaultController controller;

  @override
  Widget build(BuildContext context) {
    final voices = controller.collectiveSignalCount(report);
    final thresholdReached = controller.thresholdReached(report);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: thresholdReached ? DeclicPalette.wave : DeclicPalette.mist,
          width: thresholdReached ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  report.mode == EngagementMode.report
                      ? 'Signalement scellé'
                      : report.mode == EngagementMode.document
                          ? 'Document protégé'
                          : 'Expression privée',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Icon(
                thresholdReached ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                color: thresholdReached ? DeclicPalette.wave : DeclicPalette.ink,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            report.narrative,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          if (report.contributesToVault) ...[
            Row(
              children: List.generate(
                ReportVaultController.threshold,
                (index) => Expanded(
                  child: Container(
                    height: 8,
                    margin: EdgeInsets.only(right: index == 2 ? 0 : 6),
                    decoration: BoxDecoration(
                      color: index < voices ? DeclicPalette.wave : DeclicPalette.mist,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              thresholdReached
                  ? 'Seuil atteint — examen référent autorisé'
                  : '$voices/${ReportVaultController.threshold} voix indépendantes',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: thresholdReached ? DeclicPalette.wave : DeclicPalette.ink,
                  ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => controller.simulateIndependentVoices(report),
              icon: const Icon(Icons.groups_outlined),
              label: const Text('Simuler deux autres voix'),
            ),
          ] else
            Text(
              'Ne contribue pas au seuil collectif.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          const Divider(height: 30),
          _HashLine(label: 'Empreinte du contenu', value: report.contentCommitment),
          const SizedBox(height: 6),
          _HashLine(label: 'Recoupement', value: report.correlationFingerprint),
          const SizedBox(height: 6),
          Text(
            'État : ${report.syncStatus.name} · schéma prototype',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _HashLine extends StatelessWidget {
  const _HashLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 132,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(
          child: Text(
            '${value.substring(0, 18)}…',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                  color: DeclicPalette.wave,
                ),
          ),
        ),
      ],
    );
  }
}
