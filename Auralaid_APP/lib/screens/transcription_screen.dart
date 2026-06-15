import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../services/transcription_service.dart';
import '../theme/bionic_theme.dart';
import 'live_transcription.dart';

/// High-contrast offline captions using local Whisper chunks.
class TranscriptionScreen extends StatefulWidget {
  const TranscriptionScreen({super.key});

  @override
  State<TranscriptionScreen> createState() => _TranscriptionScreenState();
}

class _TranscriptionScreenState extends State<TranscriptionScreen> {
  late final TranscriptionService _service;
  String _lang = 'en';
  bool _isHoldRecording = false;

  @override
  void initState() {
    super.initState();
    _service = TranscriptionService();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_service.initializeEngine());
    });
  }

  @override
  void dispose() {
    unawaited(_service.disposeAsync());
    super.dispose();
  }

  Future<void> _setLanguage(String code) async {
    if (_lang == code) {
      return;
    }
    setState(() => _lang = code);
  }

  Future<void> _onHoldStart() async {
    setState(() => _isHoldRecording = true);
    await _service.startListeningChunk();
  }

  Future<void> _onHoldEnd() async {
    if (!_isHoldRecording) {
      return;
    }
    setState(() => _isHoldRecording = false);
    await _service.stopAndTranscribe();
  }

  @override
  Widget build(BuildContext context) {
    final textDir =
        _lang == 'ur' ? TextDirection.rtl : TextDirection.ltr;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Offline captions',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const LiveTranscription(),
                ),
              );
            },
            icon: const Icon(LucideIcons.radio, color: BionicTheme.safe, size: 18),
            label: const Text(
              'Pi live',
              style: TextStyle(color: BionicTheme.safe),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: _LangToggle(
                      label: 'EN',
                      selected: _lang == 'en',
                      onTap: () => _setLanguage('en'),
                  ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _LangToggle(
                      label: 'UR',
                      selected: _lang == 'ur',
                      onTap: () => _setLanguage('ur'),
                    ),
                  ),
                ],
              ),
            ),
            if (!TranscriptionService.engineSupported)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Offline Whisper runs on Android/iOS in this build. '
                  'Use “Pi live” for Raspberry Pi streaming.',
                  style: TextStyle(color: BionicTheme.warn, fontSize: 14),
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: StreamBuilder<String>(
                  stream: _service.textStream,
                  initialData: '',
                  builder: (context, snapshot) {
                    final text = snapshot.data ?? '';
                    return Directionality(
                      textDirection: textDir,
                      child: SingleChildScrollView(
                        child: SelectableText(
                          text.isEmpty
                              ? 'Press and hold the mic button to capture a chunk.'
                              : text,
                          style: TextStyle(
                            color: text.isEmpty
                                ? Colors.white38
                                : BionicTheme.safe,
                            fontSize: 28,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: GestureDetector(
                onLongPressStart: (_) => unawaited(_onHoldStart()),
                onLongPressEnd: (_) => unawaited(_onHoldEnd()),
                onLongPressCancel: () => unawaited(_onHoldEnd()),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  decoration: BoxDecoration(
                    color: _isHoldRecording
                        ? BionicTheme.danger.withOpacity(0.25)
                        : BionicTheme.safe.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _isHoldRecording
                          ? BionicTheme.danger
                          : BionicTheme.safe.withOpacity(0.7),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isHoldRecording ? LucideIcons.micOff : LucideIcons.mic,
                        color: _isHoldRecording ? BionicTheme.danger : BionicTheme.safe,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _isHoldRecording
                            ? 'Recording... release to transcribe'
                            : 'Press and hold to speak',
                        style: TextStyle(
                          color: _isHoldRecording ? BionicTheme.danger : BionicTheme.safe,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                '100% on-device (Whisper). No cloud audio.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LangToggle extends StatelessWidget {
  const _LangToggle({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? BionicTheme.safe : const Color(0xFF1A1A1A),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.black : Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
