import 'package:flutter/material.dart';

import 'core/services/report_vault_controller.dart';
import 'core/theme/echo_theme.dart';
import 'features/cover/cover_access_controller.dart';
import 'features/cover/cover_agenda_screen.dart';
import 'features/home/secure_home_screen.dart';

class EchoApp extends StatefulWidget {
  const EchoApp({super.key, this.vaultController, this.coverAccessController});

  final ReportVaultController? vaultController;
  final CoverAccessController? coverAccessController;

  @override
  State<EchoApp> createState() => _EchoAppState();
}

class _EchoAppState extends State<EchoApp> {
  late final ReportVaultController _vaultController;
  late final CoverAccessController _coverAccessController;
  late final bool _ownsVaultController;
  late final bool _ownsCoverAccessController;
  bool _secureSpaceVisible = false;

  @override
  void initState() {
    super.initState();
    _ownsVaultController = widget.vaultController == null;
    _vaultController = widget.vaultController ?? ReportVaultController();
    _ownsCoverAccessController = widget.coverAccessController == null;
    _coverAccessController =
        widget.coverAccessController ?? CoverAccessController();
    _coverAccessController.loadIfNeeded();
  }

  @override
  void dispose() {
    if (_ownsVaultController) {
      _vaultController.dispose();
    }
    if (_ownsCoverAccessController) {
      _coverAccessController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Agenda scolaire',
      debugShowCheckedModeBanner: false,
      theme: EchoTheme.secure(),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: _secureSpaceVisible
            ? SecureHomeScreen(
                key: const ValueKey('secure'),
                controller: _vaultController,
                onQuickExit: () => setState(() => _secureSpaceVisible = false),
              )
            : Theme(
                key: const ValueKey('cover'),
                data: EchoTheme.cover(),
                child: CoverAgendaScreen(
                  accessController: _coverAccessController,
                  onRevealSecureSpace: () =>
                      setState(() => _secureSpaceVisible = true),
                ),
              ),
      ),
    );
  }
}
