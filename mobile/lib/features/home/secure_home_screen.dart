import 'package:flutter/material.dart';

import '../../core/models/declic_report.dart';
import '../../core/services/report_vault_controller.dart';
import '../cover/cover_access_controller.dart';
import '../../core/theme/declic_theme.dart';
import '../report/report_composer_screen.dart';
import '../settings/cover_security_settings_screen.dart';
import '../guidance/guidance_screen.dart';
import '../safety/safety_screen.dart';
import '../vault/vault_status_screen.dart';

class SecureHomeScreen extends StatelessWidget {
  const SecureHomeScreen({
    super.key,
    required this.controller,
    required this.onQuickExit,
    required this.accessController,
  });

  final ReportVaultController controller;
  final VoidCallback onQuickExit;
  final CoverAccessController accessController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(
                        'assets/logo/declic_logo.png',
                        width: 54,
                        height: 54,
                      ),
                    ),
                    const Spacer(),
                    IconButton.filledTonal(
                      tooltip: 'Code et récupération',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CoverSecuritySettingsScreen(
                              accessController: accessController,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.settings_outlined),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Sortie rapide',
                      onPressed: () {
                        Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst);
                        onQuickExit();
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  'Votre voix peut rester protégée.',
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const SizedBox(height: 12),
                Text(
                  'Choisissez seulement ce que vous voulez faire maintenant. Rien ne vous oblige à signaler immédiatement.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                _ConnectivityBanner(controller: controller),
                const SizedBox(height: 22),
                Material(
                  color: DeclicPalette.deepWater,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const GuidanceScreen(),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.tips_and_updates_outlined,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Conseils pour votre situation',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(color: Colors.white),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Danger, chantage, cyberharcèlement, témoin… que faire concrètement ?',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Colors.white.withValues(
                                          alpha: 0.85,
                                        ),
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Choisir un niveau',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                _EngagementPath(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'Parler',
                  description:
                      'Écrire librement dans un espace privé, sans envoyer.',
                  mode: EngagementMode.speak,
                  controller: controller,
                ),
                _EngagementPath(
                  icon: Icons.folder_copy_outlined,
                  title: 'Documenter',
                  description:
                      'Garder des preuves datées jusqu’au moment choisi.',
                  mode: EngagementMode.document,
                  controller: controller,
                ),
                _EngagementPath(
                  icon: Icons.campaign_outlined,
                  title: 'Signaler',
                  description:
                      'Transmettre au destinataire choisi ou rejoindre le coffre collectif.',
                  mode: EngagementMode.report,
                  controller: controller,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _QuietAction(
                        icon: Icons.lock_outline_rounded,
                        title: 'Coffre',
                        detail: '${controller.reports.length} élément(s)',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  VaultStatusScreen(controller: controller),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuietAction(
                        icon: Icons.shield_outlined,
                        title: 'Sécurité',
                        detail: 'limites et réflexes',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const SafetyScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ConnectivityBanner extends StatelessWidget {
  const _ConnectivityBanner({required this.controller});

  final ReportVaultController controller;

  @override
  Widget build(BuildContext context) {
    final offline = controller.isOffline;
    final syncing = controller.isSyncing;
    return Material(
      color: offline ? DeclicPalette.waveSoft : DeclicPalette.deepWater,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: syncing ? null : () => _changeConnectivity(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              if (syncing)
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: offline ? DeclicPalette.deepWater : Colors.white,
                  ),
                )
              else
                Icon(
                  offline
                      ? Icons.cloud_off_outlined
                      : Icons.cloud_done_outlined,
                  color: offline ? DeclicPalette.deepWater : Colors.white,
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      syncing
                          ? 'Chiffrement et synchronisation…'
                          : offline
                          ? 'Mode hors réseau. Le brouillon reste sur ce téléphone.'
                          : 'Connexion active. Les enveloppes sont chiffrées avant envoi.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: offline ? DeclicPalette.deepWater : Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (controller.lastSyncMessage != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        controller.lastSyncMessage!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: offline
                              ? DeclicPalette.deepWater.withValues(alpha: 0.78)
                              : Colors.white.withValues(alpha: 0.86),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: offline ? DeclicPalette.deepWater : Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _changeConnectivity(BuildContext context) async {
    if (!controller.isOffline) {
      controller.toggleConnectivity();
      return;
    }

    String? enrollmentCode;
    final hasPendingReports = controller.reports.any(
      (report) =>
          report.contributesToVault &&
          report.syncStatus == ReportSyncStatus.queued,
    );
    if (hasPendingReports && !controller.hasUsableAnonymousSession) {
      enrollmentCode = await showDialog<String>(
        context: context,
        builder: (_) => const _EnrollmentCodeDialog(),
      );
      if (enrollmentCode == null) {
        return;
      }
    }

    controller.toggleConnectivity();
    await controller.synchronize(enrollmentCode: enrollmentCode);
  }
}

class _EnrollmentCodeDialog extends StatefulWidget {
  const _EnrollmentCodeDialog();

  @override
  State<_EnrollmentCodeDialog> createState() => _EnrollmentCodeDialogState();
}

class _EnrollmentCodeDialogState extends State<_EnrollmentCodeDialog> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Code d’inscription anonyme'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Saisissez le code distribué hors ligne. Il ne contient ni votre nom ni votre numéro de téléphone.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _codeController,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'Code anonyme',
              hintText: 'DECLIC-XXXX-…',
            ),
            onSubmitted: _submit,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => _submit(_codeController.text),
          child: const Text('Continuer'),
        ),
      ],
    );
  }

  void _submit(String value) {
    final code = value.trim();
    if (code.isEmpty) {
      return;
    }

    Navigator.of(context).pop(code);
  }
}

class _EngagementPath extends StatelessWidget {
  const _EngagementPath({
    required this.icon,
    required this.title,
    required this.description,
    required this.mode,
    required this.controller,
  });

  final IconData icon;
  final String title;
  final String description;
  final EngagementMode mode;
  final ReportVaultController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ReportComposerScreen(
                  controller: controller,
                  initialMode: mode,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: DeclicPalette.waveSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: DeclicPalette.wave),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        description,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuietAction extends StatelessWidget {
  const _QuietAction({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DeclicPalette.mist,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: DeclicPalette.deepWater),
              const SizedBox(height: 16),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              Text(detail, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
