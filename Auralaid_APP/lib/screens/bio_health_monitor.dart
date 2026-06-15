import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../services/pi_bridge_service.dart';
import '../theme/bionic_theme.dart';
import '../widgets/glass_card.dart';

class BioHealthMonitor extends StatefulWidget {
  const BioHealthMonitor({super.key});

  @override
  State<BioHealthMonitor> createState() => _BioHealthMonitorState();
}

class _BioHealthMonitorState extends State<BioHealthMonitor> {
  // Real-time Data Streams
  List<FlSpot> ecgPoints = [];
  double xValue = 0;
  int bpm = 72;
  int spo2 = 98;
  double temp = 36.6;
  String emotion = "Neutral";
  String _hrLabel = '72';
  String _spo2Label = '98';
  String _tempLabel = '36.6';
  String? _piStatusMessage;
  
  Timer? _ecgTimer;
  StreamSubscription<PiVitals>? _piVitalsSub;

  // ECG Waveform Template (PQRST Complex simulation)
  final List<double> _heartbeatPattern = [
    0.0, 0.0, 0.1, 0.0, -0.1, // P wave
    0.8, -0.3, // QRS Complex (The big spike)
    0.0, 0.2, 0.0, 0.0, 0.0, // T wave and pause
    0.0, 0.0, 0.0, 0.0 
  ];
  int _patternIndex = 0;

  @override
  void initState() {
    super.initState();
    // Initialize empty graph
    for (int i = 0; i < 50; i++) {
      ecgPoints.add(FlSpot(i.toDouble(), 0));
    }
    xValue = 50;

    // Fast Timer for ECG Graph (Smooth Animation)
    _ecgTimer = Timer.periodic(const Duration(milliseconds: 40), (timer) {
      if (mounted) _updateGraph();
    });

    Future.microtask(() {
      if (!mounted) {
        return;
      }
      final bridge = context.read<PiBridgeService>();
      void apply(PiVitals vitals) {
        if (!mounted) {
          return;
        }
        setState(() {
          bpm = vitals.bpm;
          spo2 = vitals.spo2;
          temp = vitals.temperatureC;
          emotion = vitals.emotion;
          _piStatusMessage = vitals.piMessage;
          _hrLabel = vitals.shouldShowHr ? '${vitals.hrBpmRaw}' : '—';
          _spo2Label = vitals.shouldShowSpo2 ? '${vitals.spo2PctRaw}' : '—';
          _tempLabel = vitals.shouldShowTemp
              ? vitals.tempCRaw!.toStringAsFixed(1)
              : '—';
        });
      }

      final seed = bridge.latestVitals;
      if (seed != null) {
        apply(seed);
      }
      _piVitalsSub = bridge.vitalsStream.listen(apply);
    });
  }

  void _updateGraph() {
    setState(() {
      // 1. Get next value from heartbeat pattern
      double y = _heartbeatPattern[_patternIndex];
      
      // Add some random noise for realism
      y += (Random().nextDouble() - 0.5) * 0.05;

      // 2. Add to graph list
      ecgPoints.add(FlSpot(xValue, y));
      xValue++;

      // 3. Remove old points to keep chart moving
      if (ecgPoints.length > 50) {
        ecgPoints.removeAt(0);
      }

      // 4. Advance pattern index
      _patternIndex++;
      if (_patternIndex >= _heartbeatPattern.length) {
        _patternIndex = 0;
      }
    });
  }

  @override
  void dispose() {
    _ecgTimer?.cancel();
    _piVitalsSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bridge = context.watch<PiBridgeService>();
    final sourceLabel = bridge.isConnected
        ? 'PI SERVER LIVE DATA'
        : 'LIVE SENSOR (LOCAL SIMULATION)';

    return Scaffold(
      backgroundColor: Colors.black, // Medical Dark Mode
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text("Bio-Metrics", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Container(
            // FIXED: Changed EdgeInsets.right to EdgeInsets.only(right: ...)
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: BionicTheme.safe.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
            child: Row(
              children: [
                const Icon(LucideIcons.activity, size: 14, color: BionicTheme.safe),
                SizedBox(width: 6),
                Text(sourceLabel, style: TextStyle(color: BionicTheme.safe, fontSize: 10, fontWeight: FontWeight.bold)),
              ],
            ),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_piStatusMessage != null && _piStatusMessage!.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: BionicTheme.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: BionicTheme.primary.withOpacity(0.4)),
                ),
                child: Text(
                  'Pi bridge: $_piStatusMessage',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
              const SizedBox(height: 16),
            ],
            // 1. ECG GRAPH CARD
            GlassCard(
              height: 250,
              padding: const EdgeInsets.all(0),
              child: Stack(
                children: [
                  // Grid Background
                  Positioned.fill(
                    child: CustomPaint(painter: GridPainter()),
                  ),
                  // The Chart
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 20, 0, 0),
                    child: LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        minX: ecgPoints.first.x,
                        maxX: ecgPoints.last.x,
                        minY: -1,
                        maxY: 1.5,
                        lineBarsData: [
                          LineChartBarData(
                            spots: ecgPoints,
                            isCurved: true,
                            curveSmoothness: 0.1,
                            color: BionicTheme.danger, // Red for Heart
                            barWidth: 3,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true, 
                              color: BionicTheme.danger.withOpacity(0.1)
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Label
                  const Positioned(
                    top: 10, left: 16,
                    child: Text("ECG LEAD I", style: TextStyle(color: BionicTheme.danger, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                  )
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // 2. VITALS GRID
            Row(
              children: [
                // HEART RATE
                Expanded(child: _VitalCard(
                  title: "HEART RATE",
                  value: _hrLabel,
                  unit: "BPM",
                  icon: LucideIcons.heart,
                  color: BionicTheme.danger,
                )),
                const SizedBox(width: 16),
                // SPO2
                Expanded(child: _VitalCard(
                  title: "BLOOD OXYGEN",
                  value: _spo2Label,
                  unit: "%",
                  icon: LucideIcons.droplet,
                  color: Colors.cyanAccent,
                )),
              ],
            ),
            
            const SizedBox(height: 16),
            
            Row(
              children: [
                // TEMP
                Expanded(child: _VitalCard(
                  title: "SKIN TEMP",
                  value: _tempLabel,
                  unit: "°C",
                  icon: LucideIcons.thermometer,
                  color: BionicTheme.warn,
                )),
              ],
            ),

            const SizedBox(height: 24),
            const Text("EMOTION RECOGNITION (VOICE)", style: TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            
            // 3. EMOTION AI CARD
            GlassCard(
              child: Row(
                children: [
                  Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(
                      color: BionicTheme.primary.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: Border.all(color: BionicTheme.primary, width: 2)
                    ),
                    child: const Icon(LucideIcons.mic, color: Colors.white),
                  ),
                  const SizedBox(width: 20),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Detected State:", style: TextStyle(color: Colors.white54, fontSize: 12)),
                      Text(
                        emotion.toUpperCase(),
                        style: TextStyle(
                          color: emotion == "Stressed" ? BionicTheme.danger : Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Animated equalizer bars
                  Row(
                    children: List.generate(4, (i) => 
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        width: 4,
                        height: 30,
                        decoration: BoxDecoration(color: BionicTheme.primary, borderRadius: BorderRadius.circular(2)),
                      ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleY(
                        begin: 0.4, end: 1.0, duration: Duration(milliseconds: 300 + (i * 100))
                      )
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Sub-widget for Vitals
class _VitalCard extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final IconData icon;
  final Color color;
  final bool isAlert;

  const _VitalCard({
    required this.title, required this.value, required this.unit,
    required this.icon, required this.color, this.isAlert = false
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      height: 140,
      color: isAlert ? BionicTheme.danger.withOpacity(0.2) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 20),
              if (isAlert) 
                const Icon(LucideIcons.alertCircle, color: BionicTheme.danger, size: 16)
                  .animate(onPlay: (c) => c.repeat(reverse: true)).fade(),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(value, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(unit, style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.7))),
                  ),
                ],
              ),
              Text(title, style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.5), fontWeight: FontWeight.bold)),
            ],
          )
        ],
      ),
    );
  }
}

// Background Grid Painter for Medical Look
class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.05)..strokeWidth = 1;
    // Vertical lines
    for (double i = 0; i < size.width; i += 20) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    // Horizontal lines
    for (double i = 0; i < size.height; i += 20) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}