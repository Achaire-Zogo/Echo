import 'package:flutter/material.dart';

import '../../core/security/prototype_id_generator.dart';
import 'agenda_entry.dart';
import 'cover_access_controller.dart';

class CoverAgendaScreen extends StatefulWidget {
  const CoverAgendaScreen({
    super.key,
    required this.accessController,
    required this.onRevealSecureSpace,
  });

  final CoverAccessController accessController;
  final VoidCallback onRevealSecureSpace;

  @override
  State<CoverAgendaScreen> createState() => _CoverAgendaScreenState();
}

class _CoverAgendaScreenState extends State<CoverAgendaScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Agenda scolaire')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Ajouter',
        onPressed: _handleAddPressed,
        child: const Icon(Icons.add_rounded),
      ),
      body: AnimatedBuilder(
        animation: widget.accessController,
        builder: (context, _) {
          if (!widget.accessController.isLoaded) {
            return const Center(child: CircularProgressIndicator());
          }

          final entries = widget.accessController.entries;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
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
                    Text(
                      'Lundi 21 décembre',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${4 + entries.length} cours · 2 devoirs · 1 rappel',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              ...entries.map(
                (entry) => _SavedAgendaItem(
                  entry: entry,
                  onToggle: () =>
                      widget.accessController.toggleAgendaEntry(entry.id),
                  onDelete: () =>
                      widget.accessController.removeAgendaEntry(entry.id),
                ),
              ),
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
          );
        },
      ),
    );
  }

  Future<void> _handleAddPressed() async {
    await widget.accessController.loadIfNeeded();
    if (!mounted) {
      return;
    }

    if (!widget.accessController.isConfigured) {
      final configured = await showDialog<bool>(
        context: context,
        builder: (_) =>
            _AccessCodeSetupDialog(accessController: widget.accessController),
      );
      if (!mounted || configured != true) {
        return;
      }
    }

    final result = await Navigator.of(context).push<_AgendaComposerResult>(
      MaterialPageRoute(
        builder: (_) => AgendaEntryComposerScreen(
          accessController: widget.accessController,
        ),
      ),
    );

    if (!mounted || result == null) {
      return;
    }

    if (result.unlockSecureSpace) {
      widget.onRevealSecureSpace();
      return;
    }

    if (result.entry != null) {
      await widget.accessController.addAgendaEntry(result.entry!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Élément ajouté à l’agenda.')),
        );
      }
    }
  }
}

class AgendaEntryComposerScreen extends StatefulWidget {
  const AgendaEntryComposerScreen({super.key, required this.accessController});

  final CoverAccessController accessController;

  @override
  State<AgendaEntryComposerScreen> createState() =>
      _AgendaEntryComposerScreenState();
}

class _AgendaEntryComposerScreenState extends State<AgendaEntryComposerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _timeController = TextEditingController(text: '16:00');
  final _detailController = TextEditingController();
  String _kind = 'course';
  bool _checking = false;

  @override
  void dispose() {
    _titleController.dispose();
    _timeController.dispose();
    _detailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouvel élément')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _titleController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Titre',
                hintText: 'Ex. Révision de français',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Ajoutez un titre.';
                }
                if (value.trim().length > 80) {
                  return 'Le titre est trop long.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _timeController,
              decoration: const InputDecoration(
                labelText: 'Heure',
                hintText: '08:00',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.datetime,
              validator: (value) {
                if (!RegExp(
                  r'^([01]\d|2[0-3]):[0-5]\d$',
                ).hasMatch(value ?? '')) {
                  return 'Utilisez le format HH:mm.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _kind,
              decoration: const InputDecoration(
                labelText: 'Type',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'course', child: Text('Cours')),
                DropdownMenuItem(value: 'homework', child: Text('Devoir')),
                DropdownMenuItem(value: 'reminder', child: Text('Rappel')),
              ],
              onChanged: (value) => setState(() => _kind = value ?? 'course'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _detailController,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Détail',
                alignLabelWithHint: true,
                hintText: 'Pages, salle, consigne…',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _checking ? null : _submit,
              icon: _checking
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              label: const Text('Valider'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final title = _titleController.text.trim();
    if (widget.accessController.matchesConfiguredCode(title)) {
      setState(() => _checking = true);
      final result = await widget.accessController.verifyAccessCode(title);
      if (!mounted) {
        return;
      }
      setState(() => _checking = false);

      if (result == CoverAccessVerificationResult.verified) {
        Navigator.of(
          context,
        ).pop(const _AgendaComposerResult(unlockSecureSpace: true));
        return;
      }

      final message = result == CoverAccessVerificationResult.unavailable
          ? 'La vérification est momentanément indisponible.'
          : 'Le code n’a pas été reconnu.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      return;
    }

    Navigator.of(context).pop(
      _AgendaComposerResult(
        entry: AgendaEntry(
          id: createPrototypeUuid(),
          title: title,
          time: _timeController.text.trim(),
          detail: _detailController.text.trim(),
          kind: _kind,
          createdAt: DateTime.now().toUtc(),
        ),
      ),
    );
  }
}

class _AgendaComposerResult {
  const _AgendaComposerResult({this.entry, this.unlockSecureSpace = false});

  final AgendaEntry? entry;
  final bool unlockSecureSpace;
}

class _AccessCodeSetupDialog extends StatefulWidget {
  const _AccessCodeSetupDialog({required this.accessController});

  final CoverAccessController accessController;

  @override
  State<_AccessCodeSetupDialog> createState() => _AccessCodeSetupDialogState();
}

class _AccessCodeSetupDialogState extends State<_AccessCodeSetupDialog> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _confirmationController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Configurer votre code'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choisissez 4 à 12 chiffres ou lettres. Il servira aussi à vérifier discrètement l’accès à votre espace protégé.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _codeController,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Code'),
              validator: _validateCode,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmationController,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Confirmer le code'),
              validator: (value) {
                if (value != _codeController.text) {
                  return 'Les deux codes ne correspondent pas.';
                }
                return null;
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Vérification…' : 'Enregistrer'),
        ),
      ],
    );
  }

  String? _validateCode(String? value) {
    final code = value ?? '';
    if (!RegExp(r'^[A-Za-z0-9]{4,12}$').hasMatch(code)) {
      return 'Utilisez 4 à 12 chiffres ou lettres, sans espace.';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.accessController.registerAccessCode(_codeController.text);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error =
              'Impossible de vérifier le code avec le serveur. Vérifiez la connexion.';
          _saving = false;
        });
      }
    }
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

class _SavedAgendaItem extends StatelessWidget {
  const _SavedAgendaItem({
    required this.entry,
    required this.onToggle,
    required this.onDelete,
  });

  final AgendaEntry entry;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final kindLabel = switch (entry.kind) {
      'homework' => 'Devoir',
      'reminder' => 'Rappel',
      _ => 'Cours',
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: ValueKey(entry.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => onDelete(),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 18),
          decoration: BoxDecoration(
            color: Colors.red.shade100,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.delete_outline_rounded),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onToggle,
          child: _AgendaItemContent(
            time: entry.time,
            subject: entry.title,
            detail: entry.detail.isEmpty
                ? kindLabel
                : '$kindLabel · ${entry.detail}',
            completed: entry.completed,
          ),
        ),
      ),
    );
  }
}

class _AgendaItemContent extends StatelessWidget {
  const _AgendaItemContent({
    required this.time,
    required this.subject,
    required this.detail,
    this.completed = false,
  });

  final String time;
  final String subject;
  final String detail;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 56,
          child: Text(
            time,
            style: textTheme.titleSmall?.copyWith(
              color: Colors.indigo,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: completed ? const Color(0xFFEFF2F7) : Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subject,
                  style: textTheme.titleMedium?.copyWith(
                    decoration: completed ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 4),
                Text(detail, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
