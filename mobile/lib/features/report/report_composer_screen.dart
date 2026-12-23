import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/media/media_attachment_service.dart';
import '../../core/models/declic_report.dart';
import '../../core/models/report_attachment.dart';
import '../../core/services/report_vault_controller.dart';
import '../../core/theme/declic_theme.dart';
import '../guidance/guidance_screen.dart';
import '../guidance/guidance_content.dart';
import 'audio_recorder_dialog.dart';

class ReportComposerScreen extends StatefulWidget {
  const ReportComposerScreen({
    super.key,
    required this.controller,
    required this.initialMode,
    this.mediaAttachmentService,
  });

  final ReportVaultController controller;
  final EngagementMode initialMode;
  final MediaAttachmentService? mediaAttachmentService;

  @override
  State<ReportComposerScreen> createState() => _ReportComposerScreenState();
}

class _ReportComposerScreenState extends State<ReportComposerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _targetController = TextEditingController();
  final _narrativeController = TextEditingController();
  late final MediaAttachmentService _mediaService =
      widget.mediaAttachmentService ?? MediaAttachmentService();
  late EngagementMode _mode = widget.initialMode;
  final List<ReportAttachment> _attachments = [];
  ReportUrgency _urgency = ReportUrgency.standard;
  String _recipient = 'Conseiller d’orientation';
  bool _attachmentBusy = false;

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
                color: DeclicPalette.waveSoft,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                'Le contenu reste local jusqu’à la synchronisation. Les fichiers ajoutés sont copiés dans l’espace privé de l’application et leur empreinte est jointe au témoignage chiffré.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: DeclicPalette.deepWater,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SegmentedButton<EngagementMode>(
              segments: const [
                ButtonSegment(
                  value: EngagementMode.speak,
                  label: Text('Parler'),
                ),
                ButtonSegment(
                  value: EngagementMode.document,
                  label: Text('Documenter'),
                ),
                ButtonSegment(
                  value: EngagementMode.report,
                  label: Text('Signaler'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (selection) =>
                  setState(() => _mode = selection.first),
            ),
            const SizedBox(height: 18),
            DropdownButtonFormField<String>(
              initialValue: _recipient,
              decoration: const InputDecoration(
                labelText: 'Destinataire choisi',
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Conseiller d’orientation',
                  child: Text('Conseiller d’orientation'),
                ),
                DropdownMenuItem(
                  value: 'ONG partenaire',
                  child: Text('ONG partenaire'),
                ),
                DropdownMenuItem(
                  value: 'Ligne ministérielle',
                  child: Text('Ligne ministérielle'),
                ),
              ],
              onChanged: (value) =>
                  setState(() => _recipient = value ?? _recipient),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _targetController,
              decoration: const InputDecoration(
                labelText: 'Personne ou situation concernée',
                hintText: 'Un alias suffit si vous ne voulez pas écrire le nom',
              ),
              validator: (value) {
                if (_mode == EngagementMode.report &&
                    (value == null || value.trim().isEmpty)) {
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
                DropdownMenuItem(
                  value: ReportUrgency.standard,
                  child: Text('Standard — examen normal'),
                ),
                DropdownMenuItem(
                  value: ReportUrgency.serious,
                  child: Text('Grave — examen prioritaire'),
                ),
                DropdownMenuItem(
                  value: ReportUrgency.immediate,
                  child: Text('Danger immédiat — canal d’urgence'),
                ),
              ],
              onChanged: (value) =>
                  setState(() => _urgency = value ?? ReportUrgency.standard),
            ),
            const SizedBox(height: 14),
            Material(
              color: DeclicPalette.waveSoft,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GuidanceScreen(
                        initialSituationId:
                            _urgency == ReportUrgency.immediate
                            ? 'immediate-danger'
                            : null,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.tips_and_updates_outlined,
                        color: DeclicPalette.deepWater,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              composerAdviceFor(
                                dangerImmediate:
                                    _urgency == ReportUrgency.immediate,
                                mode: _mode.name,
                              ),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: DeclicPalette.deepWater,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Voir tous les conseils pour votre situation',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: DeclicPalette.wave,
                                    fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.underline,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _AttachmentAction(
                    icon: Icons.mic_none_rounded,
                    label: 'Audio',
                    busy: _attachmentBusy,
                    onTap: () => _showAudioChoices(context),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AttachmentAction(
                    icon: Icons.videocam_outlined,
                    label: 'Vidéo',
                    busy: _attachmentBusy,
                    onTap: () => _showVideoChoices(context),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AttachmentAction(
                    icon: Icons.image_outlined,
                    label: 'Image',
                    busy: _attachmentBusy,
                    onTap: () => _showImageChoices(context),
                  ),
                ),
              ],
            ),
            if (_attachments.isNotEmpty) ...[
              const SizedBox(height: 14),
              ..._attachments.map(
                (attachment) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    child: ListTile(
                      dense: true,
                      leading: Icon(switch (attachment.type) {
                        AttachmentMediaType.audio => Icons.graphic_eq_rounded,
                        AttachmentMediaType.video => Icons.videocam_outlined,
                        AttachmentMediaType.image => Icons.image_outlined,
                      }, color: DeclicPalette.wave),
                      title: Text(
                        attachment.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${_formatBytes(attachment.sizeBytes)} · SHA-256 ${attachment.sha256.substring(0, 10)}…',
                      ),
                      trailing: IconButton(
                        tooltip: 'Retirer',
                        onPressed: () => _removeAttachment(attachment),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.lock_outline_rounded),
              label: Text(
                _mode == EngagementMode.report
                    ? 'Sceller dans le coffre'
                    : 'Conserver localement',
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 17),
                backgroundColor: DeclicPalette.deepWater,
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
      attachments: List.unmodifiable(_attachments),
    );

    Navigator.of(context).pop(report);
  }

  void _showImageChoices(BuildContext context) {
    _showMediaChoices(
      title: 'Ajouter une image',
      actions: [
        _MediaChoice(
          icon: Icons.photo_camera_outlined,
          label: 'Prendre une photo',
          onTap: () => _pickImage(ImageSource.camera),
        ),
        _MediaChoice(
          icon: Icons.photo_library_outlined,
          label: 'Choisir dans la galerie',
          onTap: () => _pickImage(ImageSource.gallery),
        ),
      ],
    );
  }

  void _showVideoChoices(BuildContext context) {
    _showMediaChoices(
      title: 'Ajouter une vidéo',
      actions: [
        _MediaChoice(
          icon: Icons.videocam_outlined,
          label: 'Filmer maintenant',
          onTap: () => _pickVideo(ImageSource.camera),
        ),
        _MediaChoice(
          icon: Icons.video_library_outlined,
          label: 'Choisir une vidéo',
          onTap: () => _pickVideo(ImageSource.gallery),
        ),
      ],
    );
  }

  void _showAudioChoices(BuildContext context) {
    _showMediaChoices(
      title: 'Ajouter un audio',
      actions: [
        _MediaChoice(
          icon: Icons.mic_none_rounded,
          label: 'Enregistrer maintenant',
          onTap: _recordAudio,
        ),
        _MediaChoice(
          icon: Icons.audio_file_outlined,
          label: 'Choisir un fichier audio',
          onTap: _pickAudio,
        ),
      ],
    );
  }

  void _showMediaChoices({
    required String title,
    required List<_MediaChoice> actions,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                ...actions.map(
                  (action) => ListTile(
                    leading: Icon(action.icon),
                    title: Text(action.label),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      action.onTap();
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) =>
      _importMedia(() => _mediaService.pickImage(source));

  Future<void> _pickVideo(ImageSource source) =>
      _importMedia(() => _mediaService.pickVideo(source));

  Future<void> _pickAudio() =>
      _importMedia(() => _mediaService.pickAudioFile());

  Future<void> _recordAudio() async {
    final outputPath = await _mediaService.temporaryAudioPath();
    if (!mounted) {
      return;
    }
    final recordedPath = await showDialog<String>(
      context: context,
      builder: (_) => AudioRecorderDialog(outputPath: outputPath),
    );
    if (recordedPath == null) {
      return;
    }

    await _importMedia(() => _mediaService.importRecordedAudio(recordedPath));
  }

  Future<void> _importMedia(
    Future<ReportAttachment?> Function() importAttachment,
  ) async {
    if (_attachmentBusy) {
      return;
    }

    setState(() => _attachmentBusy = true);
    try {
      final attachment = await importAttachment();
      if (attachment != null && mounted) {
        setState(() => _attachments.add(attachment));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Le fichier n’a pas pu être ajouté.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _attachmentBusy = false);
      }
    }
  }

  Future<void> _removeAttachment(ReportAttachment attachment) async {
    setState(
      () => _attachments.removeWhere((item) => item.id == attachment.id),
    );
    await _mediaService.deleteQuietly(attachment.path);
  }

  String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} Mo';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} Ko';
    }
    return '$bytes octets';
  }
}

class _MediaChoice {
  const _MediaChoice({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _AttachmentAction extends StatelessWidget {
  const _AttachmentAction({
    required this.icon,
    required this.label,
    required this.busy,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: busy ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: DeclicPalette.mist),
          ),
          child: Column(
            children: [
              Icon(icon, color: DeclicPalette.wave),
              const SizedBox(height: 5),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
