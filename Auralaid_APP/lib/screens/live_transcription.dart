import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../services/pi_bridge_service.dart';
import '../theme/bionic_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/bionic_scaffold.dart';

class LiveTranscription extends StatefulWidget {
  const LiveTranscription({super.key});
  @override
  State<LiveTranscription> createState() => _LiveTranscriptionState();
}

class _LiveTranscriptionState extends State<LiveTranscription> {
  bool _isStreamingFromPi = false;
  String _text = "Waiting for Pi translated transcription...";
  double fontSize = 24;
  StreamSubscription<String>? _translationSub;

  @override
  void initState() {
    super.initState();
    Future.microtask(_startPiStream);
  }

  void _startPiStream() {
    final bridge = context.read<PiBridgeService>();
    _translationSub?.cancel();
    _translationSub = bridge.translationStream.listen((translatedText) {
      if (!mounted) {
        return;
      }
      setState(() {
        _text = translatedText;
      });
    });
    setState(() {
      _isStreamingFromPi = bridge.isConnected;
      if (!bridge.isConnected) {
        _text = "Pi not connected. Connect Raspberry Pi server in Audio Sources.";
      }
    });
  }

  void _toggleStream() {
    if (!_isStreamingFromPi) {
      _startPiStream();
      return;
    }
    _translationSub?.cancel();
    setState(() {
      _isStreamingFromPi = false;
    });
  }

  @override
  void dispose() {
    _translationSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bridge = context.watch<PiBridgeService>();
    return BionicScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Transcription Mode", style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(icon: const Icon(LucideIcons.arrowLeft), onPressed: () => Navigator.pop(context)),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _isStreamingFromPi ? BionicTheme.safe.withOpacity(0.2) : Colors.white10,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _isStreamingFromPi ? BionicTheme.safe : Colors.transparent)
            ),
            child: Row(
              children: [
                Icon(LucideIcons.server, size: 14, color: _isStreamingFromPi ? BionicTheme.safe : Colors.white54),
                const SizedBox(width: 6),
                Text(
                  _isStreamingFromPi ? "PI LIVE" : "DISCONNECTED",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                    color: _isStreamingFromPi ? BionicTheme.safe : Colors.white54,
                  ),
                ),
              ],
            ),
          )
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: GlassCard(
              borderRadius: 32,
              padding: const EdgeInsets.all(30),
              child: SingleChildScrollView(
                reverse: true,
                child: Text(
                  _text,
                  style: TextStyle(
                    fontSize: fontSize,
                    color: Colors.white,
                    height: 1.6,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5
                  ),
                ).animate(key: ValueKey(_text.length)).fadeIn(duration: 100.ms),
              ),
            ),
          ),
          const SizedBox(height: 20),
          GlassCard(
            borderRadius: 50,
            child: Row(
              children: [
                const Icon(LucideIcons.type, color: BionicTheme.textDim, size: 20),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: BionicTheme.primary,
                      thumbColor: Colors.white,
                      overlayShape: SliderComponentShape.noOverlay,
                    ),
                    child: Slider(
                      value: fontSize,
                      min: 16, max: 48,
                      onChanged: (v) => setState(() => fontSize = v),
                    ),
                  ),
                ),
                FloatingActionButton.small(
                  backgroundColor: _isStreamingFromPi ? BionicTheme.danger : BionicTheme.primary,
                  onPressed: _toggleStream,
                  child: Icon(_isStreamingFromPi ? LucideIcons.pause : LucideIcons.play, color: Colors.white),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              bridge.isConnected
                  ? "Audio capture + transcription runs on Pi. This screen shows translated output."
                  : "Connect Raspberry Pi server to receive processed translation.",
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}