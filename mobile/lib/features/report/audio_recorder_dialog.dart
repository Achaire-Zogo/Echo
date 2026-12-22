import 'package:flutter/material.dart';
import 'package:record/record.dart';

class AudioRecorderDialog extends StatefulWidget {
  const AudioRecorderDialog({super.key, required this.outputPath});

  final String outputPath;

  @override
  State<AudioRecorderDialog> createState() => _AudioRecorderDialogState();
}

class _AudioRecorderDialogState extends State<AudioRecorderDialog> {
  late final AudioRecorder _recorder;
  bool _recording = false;
  bool _busy = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _recorder = AudioRecorder();
    _start();
  }

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enregistrement audio'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _recording ? Icons.mic_rounded : Icons.mic_off_outlined,
            size: 42,
            color: _recording ? Colors.red.shade700 : null,
          ),
          const SizedBox(height: 14),
          Text(
            _error ??
                (_recording
                    ? 'Enregistrement en cours. Touchez Arrêter quand vous avez terminé.'
                    : _busy
                    ? 'Préparation du microphone…'
                    : 'Enregistrement arrêté.'),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : _cancel,
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _recording ? _stop : null,
          child: const Text('Arrêter'),
        ),
      ],
    );
  }

  Future<void> _start() async {
    try {
      final allowed = await _recorder.hasPermission();
      if (!allowed) {
        setState(() {
          _busy = false;
          _error = 'Le microphone n’est pas autorisé.';
        });
        return;
      }

      await _recorder.start(const RecordConfig(), path: widget.outputPath);
      if (mounted) {
        setState(() {
          _recording = true;
          _busy = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Impossible de démarrer l’enregistrement.';
        });
      }
    }
  }

  Future<void> _stop() async {
    setState(() => _busy = true);
    final path = await _recorder.stop();
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(path);
  }

  Future<void> _cancel() async {
    if (_recording) {
      await _recorder.cancel();
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}
