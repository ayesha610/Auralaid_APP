import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme_controller.dart';
import '../theme/bionic_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/bionic_scaffold.dart'; // Professional Wrapper

class SettingsAndCare extends StatefulWidget {
  const SettingsAndCare({super.key});

  @override
  State<SettingsAndCare> createState() => _SettingsAndCareState();
}

class _SettingsAndCareState extends State<SettingsAndCare> {
  bool emergencyMode = false;
  bool hapticFeedback = true;
  bool autoShareLocation = true;

  @override
  Widget build(BuildContext context) {
    final themeController = context.watch<AppThemeController>();
    final isDark = themeController.isDark;
    final dim = BionicTheme.dimText(context);
    final bodyText = Theme.of(context).textTheme.bodyMedium?.color ?? Colors.white;

    return BionicScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("System Configuration", style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft), 
          onPressed: () => Navigator.pop(context)
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("APPEARANCE", style: TextStyle(color: dim, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2)),
            const SizedBox(height: 16),
            GlassCard(
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  isDark ? "Dark Mode" : "Light Mode",
                  style: TextStyle(color: bodyText, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  "Professional adaptive theme for all modules",
                  style: TextStyle(color: dim, fontSize: 12),
                ),
                secondary: Icon(
                  isDark ? LucideIcons.moon : LucideIcons.sun,
                  color: isDark ? BionicTheme.safe : BionicTheme.warn,
                ),
                value: isDark,
                activeColor: BionicTheme.primary,
                onChanged: (val) => context.read<AppThemeController>().toggleTheme(val),
              ),
            ),

            const SizedBox(height: 30),
            Text("EMERGENCY PROTOCOLS", style: TextStyle(color: dim, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2)),
            const SizedBox(height: 16),
            
            // Emergency Mode Toggle
            GlassCard(
              color: emergencyMode ? BionicTheme.danger.withOpacity(0.1) : null,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text("Guardian Mode", style: TextStyle(color: emergencyMode ? BionicTheme.danger : bodyText, fontWeight: FontWeight.bold)),
                subtitle: Text("Auto-alert contacts on fall detection", style: TextStyle(color: dim, fontSize: 12)),
                secondary: Icon(LucideIcons.shieldAlert, color: emergencyMode ? BionicTheme.danger : bodyText),
                value: emergencyMode,
                activeColor: BionicTheme.danger,
                onChanged: (val) => setState(() => emergencyMode = val),
              ),
            ),
            
            const SizedBox(height: 30),
            Text("DEVICE FEEDBACK", style: TextStyle(color: dim, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2)),
            const SizedBox(height: 16),

            // Haptics
            GlassCard(
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text("Haptic Feedback", style: TextStyle(fontWeight: FontWeight.w600)),
                    secondary: const Icon(LucideIcons.vibrate, color: BionicTheme.primary),
                    value: hapticFeedback,
                    activeColor: BionicTheme.primary,
                    onChanged: (val) => setState(() => hapticFeedback = val),
                  ),
                  Divider(color: dim.withOpacity(0.2)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text("Live Location Share", style: TextStyle(fontWeight: FontWeight.w600)),
                    secondary: const Icon(LucideIcons.mapPin, color: BionicTheme.safe),
                    value: autoShareLocation,
                    activeColor: BionicTheme.safe,
                    onChanged: (val) => setState(() => autoShareLocation = val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),
            GlassCard(
              child: ListTile(
                leading: Icon(LucideIcons.info, color: dim),
                title: const Text("System Version", style: TextStyle(fontWeight: FontWeight.bold)),
                trailing: Text("v3.0.1 (Stable)", style: TextStyle(color: dim)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}