import 'package:flutter/material.dart';

import 'core/services/report_vault_controller.dart';
import 'core/theme/declic_theme.dart';
import 'features/cover/cover_access_controller.dart';
import 'features/cover/cover_agenda_screen.dart';
import 'features/home/secure_home_screen.dart';
import 'features/shared/animated_splash_screen.dart';

class DeclicApp extends StatefulWidget {
  const DeclicApp({
    super.key,
    this.vaultController,
    this.coverAccessController,
    this.showSplash = true,
  });

  final ReportVaultController? vaultController;
  final CoverAccessController? coverAccessController;
  final bool showSplash;

  @override
  State<DeclicApp> createState() => _DeclicAppState();
}

class _DeclicAppState extends State<DeclicApp> {
  late final ReportVaultController _vaultController;
  late final CoverAccessController _coverAccessController;
  late final bool _ownsVaultController;
  late final bool _ownsCoverAccessController;
  bool _secureSpaceVisible = false;
  late bool _splashVisible = widget.showSplash;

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
      theme: DeclicTheme.secure(),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: _splashVisible
            ? AnimatedSplashScreen(
                key: const ValueKey('splash'),
                onComplete: () => setState(() => _splashVisible = false),
              )
            : _secureSpaceVisible
            ? SecureHomeScreen(
                key: const ValueKey('secure'),
                controller: _vaultController,
                accessController: _coverAccessController,
                onQuickExit: () => setState(() => _secureSpaceVisible = false),
              )
            : Theme(
                key: const ValueKey('cover'),
                data: DeclicTheme.cover(),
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
