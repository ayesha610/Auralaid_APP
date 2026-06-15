import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../services/sound_radar_service.dart';
import '../theme/bionic_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/bionic_scaffold.dart';

class SoundSmartAlerts extends StatefulWidget {
  const SoundSmartAlerts({super.key});

  @override
  State<SoundSmartAlerts> createState() => _SoundSmartAlertsState();
}

class _SoundSmartAlertsState extends State<SoundSmartAlerts> {
  final SoundRadarService _soundRadar = SoundRadarService();
  StreamSubscription<String>? _recognitionSub;
  String _status = 'Initializing YAMNet engine...';
  final List<Map<String, dynamic>> _detectedEvents = [];

  @override
  void initState() {
    super.initState();
    _initializeAndStart();
  }

  Future<void> _initializeAndStart() async {
    try {
      await _soundRadar.initializeEngine();
      if (mounted) {
        setState(() => _status = 'Listening (16kHz mono PCM)...');
      }
      await _soundRadar.startListening();
      _recognitionSub = _soundRadar.recognitionStream.listen(_onRecognition);
    } catch (e) {
      if (mounted) setState(() => _status = 'Engine start error: $e');
    }
  }

  void _onRecognition(String detected) {
    if (!mounted || detected.isEmpty) return;
    if (detected.startsWith('Error:')) {
      setState(() => _status = detected);
      return;
    }

    final alert = _mapAlert(detected);
    setState(() {
      _status = 'Detected: $detected';
      _detectedEvents.insert(0, {
        'label': detected,
        'icon': alert['icon'],
        'color': alert['color'],
        'tag': alert['tag'],
        'time': TimeOfDay.now().format(context),
      });
      if (_detectedEvents.length > 10) {
        _detectedEvents.removeLast();
      }
    });
  }

  Map<String, dynamic> _mapAlert(String label) {
    final lower = label.toLowerCase();
    if (lower.contains('siren') || lower.contains('emergency vehicle')) {
      return {
        'icon': LucideIcons.alertTriangle,
        'color': BionicTheme.danger,
        'tag': 'CRITICAL',
      };
    }
    if (lower.contains('doorbell') || lower.contains('bell')) {
      return {
        'icon': LucideIcons.bell,
        'color': BionicTheme.safe,
        'tag': 'SAFE',
      };
    }
    if (lower.contains('vehicle horn') || lower.contains('car horn') || lower.contains('horn')) {
      return {
        'icon': LucideIcons.car,
        'color': BionicTheme.warn,
        'tag': 'WARNING',
      };
    }
    return {
      'icon': LucideIcons.ear,
      'color': BionicTheme.primary,
      'tag': 'EVENT',
    };
  }

  @override
  void dispose() {
    _recognitionSub?.cancel();
    _soundRadar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BionicScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Sound Event Radar',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: StreamBuilder<String>(
          stream: _soundRadar.recognitionStream,
          builder: (context, snapshot) {
            final liveDetected = snapshot.data;
            final activeAlert = _detectedEvents.isNotEmpty
                ? _detectedEvents.first
                : (liveDetected != null && liveDetected.isNotEmpty && !liveDetected.startsWith('Error:')
                    ? {
                        'label': liveDetected,
                        ..._mapAlert(liveDetected),
                      }
                    : null);
            final activeColor = (activeAlert?['color'] as Color?) ?? BionicTheme.primary;
            final activeIcon = (activeAlert?['icon'] as IconData?) ?? LucideIcons.ear;
            final activeLabel = (activeAlert?['label'] as String?) ?? 'Awaiting classified events...';
            final activeTag = (activeAlert?['tag'] as String?) ?? 'LISTENING';

            return Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: activeColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: activeColor.withOpacity(0.55)),
                  ),
                  child: Row(
                    children: [
                      Icon(activeIcon, color: activeColor, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeTag,
                              style: TextStyle(
                                color: activeColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              activeLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 300.ms),
                const SizedBox(height: 14),
                Text(
                  _status,
                  style: const TextStyle(
                    color: BionicTheme.safe,
                    letterSpacing: 1.0,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _detectedEvents.isEmpty
                      ? Center(
                          child: Text(
                            'Listening offline with YAMNet.\n'
                            'Alerts appear here when a class is recognized.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: BionicTheme.dimText(context),
                              height: 1.35,
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _detectedEvents.length,
                          itemBuilder: (context, index) {
                            final event = _detectedEvents[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: GlassCard(
                                color: (event['color'] as Color).withOpacity(0.1),
                                child: ListTile(
                                  leading: Icon(
                                    event['icon'] as IconData,
                                    color: event['color'] as Color,
                                  ),
                                  title: Text(
                                    event['label'] as String,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Time: ${event['time']}',
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 11,
                                    ),
                                  ),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: (event['color'] as Color).withOpacity(0.25),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      event['tag'] as String,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
