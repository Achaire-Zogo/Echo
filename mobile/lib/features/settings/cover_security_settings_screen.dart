import 'package:flutter/material.dart';

import '../../core/theme/declic_theme.dart';
import '../cover/cover_access_controller.dart';

class CoverSecuritySettingsScreen extends StatefulWidget {
  const CoverSecuritySettingsScreen({
    super.key,
    required this.accessController,
  });

  final CoverAccessController accessController;

  @override
  State<CoverSecuritySettingsScreen> createState() =>
      _CoverSecuritySettingsScreenState();
}

class _CoverSecuritySettingsScreenState
    extends State<CoverSecuritySettingsScreen> {
  final _pinFormKey = GlobalKey<FormState>();
  final _emailFormKey = GlobalKey<FormState>();
  final _currentPinController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  final _emailController = TextEditingController();
  final _emailPinController = TextEditingController();
  bool _savingPin = false;
  bool _savingEmail = false;

  @override
  void dispose() {
    _currentPinController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    _emailController.dispose();
    _emailPinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Code et récupération')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: DeclicPalette.waveSoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Le code protège le camouflage. L’adresse de récupération est facultative : elle peut aider à retrouver l’accès, mais elle crée aussi une information permettant potentiellement de vous contacter. Ne la renseignez que si vous comprenez ce compromis.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: DeclicPalette.deepWater,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Changer le code PIN',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Form(
            key: _pinFormKey,
            child: Column(
              children: [
                _pinField(
                  controller: _currentPinController,
                  label: 'Code actuel',
                ),
                const SizedBox(height: 12),
                _pinField(controller: _newPinController, label: 'Nouveau code'),
                const SizedBox(height: 12),
                _pinField(
                  controller: _confirmPinController,
                  label: 'Confirmer le nouveau code',
                  validator: (value) {
                    if (value != _newPinController.text) {
                      return 'Les deux nouveaux codes ne correspondent pas.';
                    }
                    return _validatePin(value);
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _savingPin ? null : _changePin,
                    icon: const Icon(Icons.password_rounded),
                    label: Text(
                      _savingPin ? 'Vérification…' : 'Changer le code',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Adresse de récupération',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              AnimatedBuilder(
                animation: widget.accessController,
                builder: (context, _) {
                  final configured =
                      widget.accessController.recoveryEmailConfigured;
                  return Icon(
                    configured
                        ? Icons.check_circle_outline
                        : Icons.info_outline,
                    color: configured ? DeclicPalette.wave : DeclicPalette.signal,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Form(
            key: _emailFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _pinField(
                  controller: _emailPinController,
                  label: 'Code actuel',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(
                    labelText: 'Adresse e-mail',
                    hintText: 'exemple@domaine.org',
                  ),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) {
                      return 'Saisissez une adresse ou laissez la récupération désactivée.';
                    }
                    if (!RegExp(
                      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                    ).hasMatch(email)) {
                      return 'Adresse e-mail invalide.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'Le backend la conserve chiffrée au repos dans ce prototype. Elle sert uniquement à recevoir un code de réinitialisation.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: _savingEmail ? null : _saveRecoveryEmail,
                    icon: const Icon(Icons.alternate_email_rounded),
                    label: Text(
                      _savingEmail
                          ? 'Enregistrement…'
                          : 'Enregistrer l’adresse',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pinField({
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: true,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(labelText: label),
      validator: validator ?? _validatePin,
    );
  }

  String? _validatePin(String? value) {
    if (!RegExp(r'^[A-Za-z0-9]{4,12}$').hasMatch(value ?? '')) {
      return 'Utilisez 4 à 12 chiffres ou lettres, sans espace.';
    }
    return null;
  }

  Future<void> _changePin() async {
    if (!_pinFormKey.currentState!.validate()) {
      return;
    }
    setState(() => _savingPin = true);
    try {
      await widget.accessController.changeAccessCode(
        currentAccessCode: _currentPinController.text,
        newAccessCode: _newPinController.text,
      );
      if (!mounted) {
        return;
      }
      _currentPinController.clear();
      _newPinController.clear();
      _confirmPinController.clear();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Le code a été changé.')));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de changer le code.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _savingPin = false);
      }
    }
  }

  Future<void> _saveRecoveryEmail() async {
    if (!_emailFormKey.currentState!.validate()) {
      return;
    }
    setState(() => _savingEmail = true);
    try {
      await widget.accessController.updateRecoveryEmail(
        _emailController.text,
        currentAccessCode: _emailPinController.text,
      );
      if (!mounted) {
        return;
      }
      _emailPinController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Adresse de récupération enregistrée.')),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('L’adresse n’a pas pu être enregistrée.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _savingEmail = false);
      }
    }
  }
}
