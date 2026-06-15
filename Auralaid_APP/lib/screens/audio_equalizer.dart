import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme/bionic_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/bionic_scaffold.dart';

class AudioEqualizer extends StatefulWidget {
  const AudioEqualizer({super.key});

  @override
  State<AudioEqualizer> createState() => _AudioEqualizerState();
}

class _AudioEqualizerState extends State<AudioEqualizer> {
  // Frequency Levels (-10dB to +10dB)
  double _low = 2.0;
  double _mid = 5.0;
  double _high = 1.0;
  
  String _currentPreset = "Speech Focus";

  void _applyPreset(String name, double l, double m, double h) {
    setState(() {
      _currentPreset = name;
      _low = l; _mid = m; _high = h;
    });
  }

  @override
  Widget build(BuildContext context) {
    return BionicScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Bionic EQ", style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(icon: const Icon(LucideIcons.arrowLeft), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // VISUALIZER
            GlassCard(
              height: 150,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(10, (index) {
                  return Container(
                    width: 15,
                    decoration: BoxDecoration(
                      color: BionicTheme.primary,
                      borderRadius: BorderRadius.circular(10),
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [BionicTheme.primary.withOpacity(0.3), BionicTheme.safe]
                      )
                    ),
                  ).animate(onPlay: (c) => c.repeat(reverse: true))
                   .scaleY(begin: 0.2, end: 1.0, duration: Duration(milliseconds: 300 + (index * 100)));
                }),
              ),
            ),
            const SizedBox(height: 30),

            // PRESETS
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _PresetChip("Speech Focus", LucideIcons.mic, _currentPreset == "Speech Focus", () => _applyPreset("Speech Focus", -2, 6, 2)),
                  _PresetChip("Restaurant", LucideIcons.utensils, _currentPreset == "Restaurant", () => _applyPreset("Restaurant", -5, 4, -2)),
                  _PresetChip("Music", LucideIcons.music, _currentPreset == "Music", () => _applyPreset("Music", 4, 2, 5)),
                  _PresetChip("Outdoor", LucideIcons.trees, _currentPreset == "Outdoor", () => _applyPreset("Outdoor", -2, 0, -5)),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // SLIDERS
            _EQSlider("Low Freq (60Hz)", _low, (v) => setState(() => _low = v)),
            _EQSlider("Mid Freq (1kHz)", _mid, (v) => setState(() => _mid = v)),
            _EQSlider("High Freq (8kHz)", _high, (v) => setState(() => _high = v)),
            
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: BionicTheme.primary,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 32),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))
              ),
              onPressed: () {
                 ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Audio Profile Uploaded to Device")));
              },
              icon: const Icon(LucideIcons.uploadCloud),
              label: const Text("SYNC TO DEVICE"),
            )
          ],
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  const _PresetChip(this.label, this.icon, this.isSelected, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? BionicTheme.primary : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? BionicTheme.primary : Colors.white10)
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: isSelected ? Colors.white : Colors.white54),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.white54, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class _EQSlider extends StatelessWidget {
  final String label;
  final double value;
  final Function(double) onChanged;
  const _EQSlider(this.label, this.value, this.onChanged);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            Text("${value > 0 ? '+' : ''}${value.toStringAsFixed(1)} dB", style: const TextStyle(color: BionicTheme.safe, fontWeight: FontWeight.bold)),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: BionicTheme.safe,
            inactiveTrackColor: Colors.white10,
            thumbColor: Colors.white,
          ),
          child: Slider(
            value: value,
            min: -10, max: 10,
            onChanged: onChanged,
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}