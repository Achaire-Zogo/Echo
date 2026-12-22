import 'package:flutter/material.dart';

import 'cover_access_controller.dart';

class PinRecoveryDialog extends StatefulWidget {
  const PinRecoveryDialog({super.key, required this.accessController});

  final CoverAccessController accessController;

  @override
  State<PinRecoveryDialog> createState() => _PinRecoveryDialogState();
}

class _PinRecoveryDialogState extends State<PinRecoveryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _resetCodeController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  bool _requesting = false;
  bool _resetting = false;
  bool _requestSent = false;
  String? _message;

  @override
  void dispose() {
    _resetCodeController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Réinitialiser le code'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Si une adresse de récupération a été enregistrée, un code à 6 chiffres y sera envoyé. Il expire après 10 minutes.',
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _requesting ? null : _requestCode,
                  icon: const Icon(Icons.mark_email_read_outlined),
                  label: Text(
                    _requesting
                        ? 'Envoi…'
                        : _requestSent
                        ? 'Renvoyer le code'
                        : 'Envoyer le code',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _resetCodeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Code reçu par e-mail',
                ),
                validator: (value) {
                  if (!RegExp(r'^\d{6}$').hasMatch(value ?? '')) {
                    return 'Saisissez le code à 6 chiffres.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _newPinController,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: 'Nouveau code PIN',
                ),
                validator: _validatePin,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmPinController,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: 'Confirmer le code',
                ),
                validator: (value) {
                  if (value != _newPinController.text) {
                    return 'Les deux codes ne correspondent pas.';
                  }
                  return _validatePin(value);
                },
              ),
              if (_message != null) ...[
                const SizedBox(height: 12),
                Text(
                  _message!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _resetting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _resetting ? null : _consumeReset,
          child: Text(_resetting ? 'Vérification…' : 'Réinitialiser'),
        ),
      ],
    );
  }

  String? _validatePin(String? value) {
    if (!RegExp(r'^[A-Za-z0-9]{4,12}$').hasMatch(value ?? '')) {
      return 'Utilisez 4 à 12 chiffres ou lettres, sans espace.';
    }
    return null;
  }

  Future<void> _requestCode() async {
    setState(() {
      _requesting = true;
      _message = null;
    });
    try {
      await widget.accessController.requestResetCode();
      if (mounted) {
        setState(() {
          _requestSent = true;
          _message = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _message = 'Impossible de demander le code pour le moment.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _requesting = false);
      }
    }
  }

  Future<void> _consumeReset() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _resetting = true;
      _message = null;
    });
    try {
      await widget.accessController.completeReset(
        resetCode: _resetCodeController.text,
        newAccessCode: _newPinController.text,
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _message = 'Code de réinitialisation invalide ou expiré.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _resetting = false);
      }
    }
  }
}
