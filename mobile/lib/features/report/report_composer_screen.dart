import 'package:flutter/material.dart';

import '../../core/models/echo_report.dart';
import '../../core/services/report_vault_controller.dart';
import '../../core/theme/echo_theme.dart';

class ReportComposerScreen extends StatefulWidget {
  const ReportComposerScreen({
    super.key,
    required this.controller,
    required this.initialMode,
  });

  final ReportVaultController controller;
  final EngagementMode initialMode;

  @override
  State<ReportComposerScreen> createState() => _ReportComposerScreenState();
}

class _ReportComposerScreenState extends State<ReportComposerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _targetController = TextEditingController();
  final _narrativeController = TextEditingController();
  late EngagementMode _mode = widget.initialMode;
  ReportUrgency _urgency = ReportUrgency.standard;
  String _recipient = 'Référent scolaire';

  @override
  void dispose() {
    _targetController.dispose();
    _narrativeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (_mode) {
      EngagementMode.speak => 'Parler librement',
      EngagementMode.document => 'Documenter un incident',
      EngagementMode.report => 'Préparer un signalement',
    };

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: EchoPalette.waveSoft,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                'Le contenu reste local jusqu’à la synchronisation. Ce prototype montre le flux ; le chiffrement réel devra être validé avant un pilote.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: EchoPalette.deepWater,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            const SizedBox(height: 20),
            SegmentedButton<EngagementMode>(
              segments: const [
                ButtonSegment(value: EngagementMode.speak, label: Text('Parler')),
                ButtonSegment(value: EngagementMode.document, label: Text('Documenter')),
                ButtonSegment(value: EngagementMode.report, label: Text('Signaler')),
              ],
              selected: {_mode},
              onSelectionChanged: (selection) => setState(() => _mode = selection.first),
            ),
            const SizedBox(height: 18),
            DropdownButtonFormField<String>(
              initialValue: _recipient,
              decoration: const InputDecoration(labelText: 'Destinataire choisi'),
              items: const [
                DropdownMenuItem(value: 'Référent scolaire', child: Text('Référent scolaire')),
                DropdownMenuItem(value: 'ONG partenaire', child: Text('ONG partenaire')),
                DropdownMenuItem(value: 'Ligne ministérielle', child: Text('Ligne ministérielle')),
              ],
              onChanged: (value) => setState(() => _recipient = value ?? _recipient),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _targetController,
              decoration: const InputDecoration(
                labelText: 'Personne ou situation concernée',
                hintText: 'Un alias suffit si vous ne voulez pas écrire le nom',
              ),
              validator: (value) {
                if (_mode == EngagementMode.report && (value == null || value.trim().isEmpty)) {
                  return 'Indiquez au moins un alias pour le recoupement.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _narrativeController,
              minLines: 7,
              maxLines: 12,
              decoration: const InputDecoration(
                labelText: 'Votre récit',
                alignLabelWithHint: true,
                hintText: 'Écrivez ce qui s’est passé, à votre rythme.',
              ),
              validator: (value) {
                if (value == null || value.trim().length < 12) {
                  return 'Ajoutez quelques mots pour conserver ce témoignage.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<ReportUrgency>(
              initialValue: _urgency,
              decoration: const InputDecoration(labelText: 'Niveau déclaré'),
              items: const [
                DropdownMenuItem(value: ReportUrgency.standard, child: Text('Standard — examen normal')),
                DropdownMenuItem(value: ReportUrgency.serious, child: Text('Grave — examen prioritaire')),
                DropdownMenuItem(value: ReportUrgency.immediate, child: Text('Danger immédiat — canal d’urgence')),
              ],
              onChanged: (value) => setState(() => _urgency = value ?? ReportUrgency.standard),
            ),
            const SizedBox(height: 18),
            Row(
              children: const [
                Expanded(child: _AttachmentHint(icon: Icons.mic_none_rounded, label: 'Audio')),
                SizedBox(width: 8),
                Expanded(child: _AttachmentHint(icon: Icons.videocam_outlined, label: 'Vidéo')),
                SizedBox(width: 8),
                Expanded(child: _AttachmentHint(icon: Icons.image_outlined, label: 'Image')),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.lock_outline_rounded),
              label: Text(_mode == EngagementMode.report
                  ? 'Sceller dans le coffre'
                  : 'Conserver localement'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 17),
                backgroundColor: EchoPalette.deepWater,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Aucun nom de victime n’est nécessaire. Vous pouvez supprimer ce brouillon avant tout envoi.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final report = widget.controller.createReport(
      mode: _mode,
      urgency: _urgency,
      targetAlias: _targetController.text,
      recipient: _recipient,
      narrative: _narrativeController.text,
    );

    Navigator.of(context).pop(report);
  }
}

class _AttachmentHint extends StatelessWidget {
  const _AttachmentHint({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EchoPalette.mist),
      ),
      child: Column(
        children: [
          Icon(icon, color: EchoPalette.wave),
          const SizedBox(height: 5),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
