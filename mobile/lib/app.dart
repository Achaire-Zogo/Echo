import 'package:flutter/material.dart';

import 'core/services/report_vault_controller.dart';
import 'core/theme/echo_theme.dart';
import 'features/cover/cover_agenda_screen.dart';
import 'features/home/secure_home_screen.dart';

class EchoApp extends StatefulWidget {
  const EchoApp({super.key});

  @override
  State<EchoApp> createState() => _EchoAppState();
}

class _EchoAppState extends State<EchoApp> {
  final _vaultController = ReportVaultController();
  bool _secureSpaceVisible = false;

  @override
  void dispose() {
    _vaultController.dispose();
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
                  onRevealSecureSpace: () => setState(() => _secureSpaceVisible = true),
                ),
              ),
      ),
    );
  }
}
