import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vibration/vibration.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart'; 
import 'package:noise_meter/noise_meter.dart'; 
import 'package:permission_handler/permission_handler.dart'; 
import 'package:provider/provider.dart';
import '../app_route_observer.dart';
import '../models/user_profile.dart';
import '../services/pi_bridge_service.dart';
import '../services/profile_storage_service.dart';
import '../theme/bionic_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/bionic_scaffold.dart'; 
// MODULE IMPORTS
import 'transcription_screen.dart';
import 'bio_health_monitor.dart';
import 'ai_knowledge_assistant.dart';
import 'settings_care.dart';
import 'safe_navigation_map.dart'; 
import 'bluetooth_pairing.dart';
import 'profile_screen.dart'; 
import 'sound_smart_alerts.dart';
import 'audio_equalizer.dart';    

class CommandCenter extends StatefulWidget {
  const CommandCenter({super.key});
  @override
  State<CommandCenter> createState() => _CommandCenterState();
}

class _CommandCenterState extends State<CommandCenter> with RouteAware {
  // NOISE METER VARIABLES
  bool _isRecording = false;
  StreamSubscription<NoiseReading>? _noiseSubscription;
  late NoiseMeter _noiseMeter;
  
  // SMOOTHING VARIABLES
  double _smoothDb = 40.0; // The internal float value for math
  int noiseLevel = 40;     // The display integer

  // USER DATA (defaults match [UserProfile.defaults]; overlay from disk in init)
  String userName = UserProfile.defaults.displayName;
  String userPhone = UserProfile.defaults.phone;
  String guardianPhone = UserProfile.defaults.guardianPhone;
  Color avatarColor = UserProfile.defaults.avatarColor;
  
  // SENSOR DATA
  StreamSubscription? _accelerometerSubscription;
  bool _guardianModeActive = true; 
  bool _isFallDetected = false;

  @override
  void initState() {
    super.initState();
    _noiseMeter = NoiseMeter();
    _initSensors();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_reloadProfileFromDisk());
    });
  }

  Future<void> _reloadProfileFromDisk() async {
    final p = await ProfileStorageService.instance.load();
    if (!mounted || p == null) {
      return;
    }
    setState(() {
      userName = p.displayName;
      userPhone = p.phone;
      guardianPhone = p.guardianPhone;
      avatarColor = p.avatarColor;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      appRouteObserver.unsubscribe(this);
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPushNext() {
    _stopNoiseMeter();
  }

  @override
  void didPopNext() {
    _resumeNoiseMeterIfAllowed();
  }

  Future<void> _resumeNoiseMeterIfAllowed() async {
    if (!mounted) return;
    if (await Permission.microphone.isGranted) {
      _startNoiseMeter();
    }
  }

  Future<void> _initSensors() async {
    // 1. Start Noise Meter (Microphone)
    if (await Permission.microphone.request().isGranted) {
      _startNoiseMeter();
    }

    // 2. Start Fall Detection (Accelerometer)
    _accelerometerSubscription = accelerometerEvents.listen((AccelerometerEvent event) {
      if (!_guardianModeActive || _isFallDetected) return;
      double gForce = sqrt(event.x * event.x + event.y * event.y + event.z * event.z) / 9.8;
      if (gForce > 3.5) _handleFallDetected();
    });
  }

  void _startNoiseMeter() {
    if (_noiseSubscription != null) {
      return;
    }
    try {
      _noiseSubscription = _noiseMeter.noise.listen(
        (NoiseReading noiseReading) {
          if (!mounted) return;
          
          // --- SMOOTHING ALGORITHM (Low Pass Filter) ---
          // Instead of jumping instantly, we take 90% of the old value + 10% of new value.
          // This makes the needle 'glide' instead of 'flicker'.
          double rawValue = noiseReading.meanDecibel;
          
          setState(() {
            _smoothDb = (_smoothDb * 0.90) + (rawValue * 0.10);
            noiseLevel = _smoothDb.toInt().clamp(30, 120);
          });
        },
        onError: (Object error) {
          _stopNoiseMeter();
        },
      );
      setState(() => _isRecording = true);
    } catch (err) {
      // Handle error
    }
  }

  void _stopNoiseMeter() {
    _noiseSubscription?.cancel();
    _noiseSubscription = null;
    if (mounted) {
      setState(() => _isRecording = false);
    }
  }

  void _handleFallDetected() {
    setState(() => _isFallDetected = true);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        int countdown = 5;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future.delayed(const Duration(seconds: 1), () {
              if (mounted && countdown > 0) {
                setDialogState(() => countdown--);
              } else if (countdown == 0 && mounted) {
                Navigator.pop(context); 
                _triggerEmergency(isAuto: true); 
              }
            });
            return AlertDialog(
              backgroundColor: const Color(0xFF0B0F19),
              shape: RoundedRectangleBorder(side: const BorderSide(color: BionicTheme.danger, width: 2), borderRadius: BorderRadius.circular(24)),
              title: const Row(children: [Icon(LucideIcons.alertOctagon, color: BionicTheme.danger, size: 28), SizedBox(width: 12), Text("IMPACT DETECTED", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))]),
              content: Column(mainAxisSize: MainAxisSize.min, children: [const Text("Hard fall detected. Calling Guardian in:", style: TextStyle(color: Colors.white70)), const SizedBox(height: 20), Text("$countdown", style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: BionicTheme.danger))]),
              actions: [SizedBox(width: double.infinity, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: BionicTheme.primary), onPressed: () { setState(() => _isFallDetected = false); Navigator.pop(ctx); }, child: const Text("I AM OKAY - CANCEL", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))))],
            );
          },
        );
      },
    );
  }

  void _triggerEmergency({bool isAuto = false}) async {
    setState(() => _isFallDetected = false);
    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(pattern: [0, 200, 100, 200, 100, 200, 300, 600, 300, 600, 300, 600, 300, 200, 100, 200, 100, 200]);
    }
    String locationStr = "Unknown Location";
    try {
      Position p = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      locationStr = "${p.latitude.toStringAsFixed(4)}, ${p.longitude.toStringAsFixed(4)}";
    } catch (e) { locationStr = "GPS Signal Lost"; }

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0B0F19),
        shape: RoundedRectangleBorder(side: const BorderSide(color: BionicTheme.danger, width: 1), borderRadius: BorderRadius.circular(24)),
        title: Row(children: [Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: BionicTheme.danger.withOpacity(0.2), shape: BoxShape.circle), child: const Icon(LucideIcons.radio, color: BionicTheme.danger, size: 20)), const SizedBox(width: 12), Text(isAuto ? "FALL ALERT SENT" : "EMERGENCY SENT", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [_buildAlertRow("TO GUARDIAN", guardianPhone), const SizedBox(height: 12), _buildAlertRow("LOCATION", locationStr), const SizedBox(height: 12), _buildAlertRow("REASON", isAuto ? "Impact Detected (3.5G)" : "Manual SOS Button")]),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("OK", style: TextStyle(color: BionicTheme.danger, fontWeight: FontWeight.bold)))],
      ),
    );
  }

  Widget _buildAlertRow(String label, String value) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label, style: const TextStyle(color: BionicTheme.textDim, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)), Text(value, style: const TextStyle(color: BionicTheme.safe, fontSize: 12, fontWeight: FontWeight.bold))]);
  }

  Future<void> _openProfile() async {
    final initial = await ProfileStorageService.instance.load();
    if (!mounted) {
      return;
    }
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(initial: initial),
      ),
    );
    if (!mounted) {
      return;
    }
    await _reloadProfileFromDisk();
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    _stopNoiseMeter();
    _accelerometerSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final piBridge = context.watch<PiBridgeService>();
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white;
    final dimColor = BionicTheme.dimText(context);
    return BionicScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("SYSTEM ONLINE", style: TextStyle(color: BionicTheme.primary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 2)),
                    const SizedBox(height: 4),
                    Text("Hello, $userName", style: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w800, color: textColor)),
                  ],
                ),
                Row(
                  children: [
                    GestureDetector(onTap: _openProfile, child: GlassCard(borderRadius: 50, padding: const EdgeInsets.all(12), color: avatarColor.withOpacity(0.2), child: Icon(LucideIcons.user, size: 20, color: avatarColor))),
                    const SizedBox(width: 8),
                    _IconBtn(LucideIcons.bluetooth, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BluetoothPairing()))),
                    const SizedBox(width: 8),
                    _IconBtn(LucideIcons.settings, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsAndCare()))),
                  ],
                )
              ],
            ),
            const SizedBox(height: 30),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: piBridge.isConnected
                    ? BionicTheme.safe.withOpacity(0.12)
                    : BionicTheme.warn.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: piBridge.isConnected
                      ? BionicTheme.safe.withOpacity(0.3)
                      : BionicTheme.warn.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    piBridge.isConnected ? LucideIcons.server : LucideIcons.bluetooth,
                    size: 16,
                    color: piBridge.isConnected ? BionicTheme.safe : BionicTheme.warn,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      piBridge.isConnected
                          ? 'Pi server connected: ${piBridge.deviceName}'
                          : 'Pi server not connected. Open Bluetooth and connect Raspberry Pi 4.',
                      style: TextStyle(
                        color: piBridge.isConnected ? BionicTheme.safe : BionicTheme.warn,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // MAIN LIVE METER (Connected to Mic)
            Center(
              child: SizedBox(
                height: 220,
                width: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: BionicTheme.primary.withOpacity(0.2), blurRadius: 40, spreadRadius: 10)])),
                    // SonicShieldPainter is now fed the SMOOTHED noiseLevel
                    CustomPaint(size: const Size(220, 220), painter: SonicShieldPainter(level: noiseLevel)),
                    Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      // Animate the text transition slightly for extra smoothness
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (Widget child, Animation<double> animation) {
                           return FadeTransition(opacity: animation, child: child);
                        },
                        child: Text(
                          "$noiseLevel", 
                          key: ValueKey<int>(noiseLevel),
                          style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w900, color: Colors.white)
                        ),
                      ),
                      Text("dB (LIVE)", style: TextStyle(color: dimColor, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2))
                    ])
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),

            // SOS BUTTON
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onLongPress: () => _triggerEmergency(isAuto: false),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(gradient: LinearGradient(colors: [BionicTheme.danger.withOpacity(0.8), const Color(0xFF8B0000)]), borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: BionicTheme.danger.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 4))], border: Border.all(color: Colors.white.withOpacity(0.2))),
                  child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(LucideIcons.alertTriangle, color: Colors.white), SizedBox(width: 12), Text("HOLD FOR SOS", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 2))]),
                ),
              ),
            ),
            const SizedBox(height: 30),

            // GRID MENU
            Text("MODULES", style: TextStyle(color: dimColor, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.4,
              children: [
                _ModuleCard("Transcription", LucideIcons.messageSquare, BionicTheme.primary, () => const TranscriptionScreen()),
                _ModuleCard("AI Assistant", LucideIcons.brain, BionicTheme.safe, () => const AIKnowledgeAssistant()),
                _ModuleCard("Navigation", LucideIcons.map, Colors.white, () => const SafeNavigationMap()),
                _ModuleCard("Bio-Vitals", LucideIcons.activity, BionicTheme.danger, () => const BioHealthMonitor()),
                _ModuleCard("Sound Radar", LucideIcons.ear, Colors.purpleAccent, () => const SoundSmartAlerts()),
                _ModuleCard("Bionic EQ", LucideIcons.sliders, Colors.orangeAccent, () => const AudioEqualizer()),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _IconBtn(this.icon, this.onTap);
  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white;
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        borderRadius: 50,
        padding: const EdgeInsets.all(12),
        child: Icon(icon, size: 20, color: textColor),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Widget Function() page;
  const _ModuleCard(this.title, this.icon, this.color, this.page);
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page())),
      child: GlassCard(
        borderRadius: 24,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle), child: Icon(icon, color: color, size: 28)),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
        ]),
      ),
    ).animate().fadeIn().slideY(begin: 0.1, end: 0);
  }
}

class SonicShieldPainter extends CustomPainter {
  final int level;
  SonicShieldPainter({required this.level});
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.45;
    final bgPaint = Paint()..color = Colors.white.withOpacity(0.05)..style = PaintingStyle.stroke..strokeWidth = 15..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), 3.14 * 0.7, 3.14 * 1.6, false, bgPaint);
    final activePaint = Paint()..shader = const LinearGradient(colors: [BionicTheme.primary, BionicTheme.safe]).createShader(Rect.fromCircle(center: center, radius: radius))..style = PaintingStyle.stroke..strokeWidth = 15..strokeCap = StrokeCap.round;
    double percent = (level / 120.0).clamp(0.0, 1.0);
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), 3.14 * 0.7, (3.14 * 1.6) * percent, false, activePaint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}