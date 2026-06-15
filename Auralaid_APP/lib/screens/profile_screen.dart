import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../services/pi_bridge_service.dart';
import '../services/profile_storage_service.dart';
import '../theme/bionic_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/bionic_scaffold.dart';

/// Edit profile; persists a full [UserProfile] to on-device storage, then optionally syncs to Pi.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.initial,
  });

  /// Last saved profile from disk, or `null` to use [UserProfile.defaults] for the form only.
  final UserProfile? initial;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late String _name;
  late TextEditingController _phoneController;
  late TextEditingController _guardianController;

  late String _gender;
  late DateTime _dob;

  int _avatarIndex = 0;
  DateTime? _lastSavedOnDevice;

  UserProfile get _base => widget.initial ?? UserProfile.defaults;

  @override
  void initState() {
    super.initState();
    final b = _base;
    _name = b.displayName;
    _phoneController = TextEditingController(text: b.phone);
    _guardianController = TextEditingController(text: b.guardianPhone);
    _gender = b.gender;
    _dob = b.dateOfBirth;
    _avatarIndex = b.avatarIndex.clamp(0, UserProfile.avatarPalette.length - 1);
    if (b.updatedAt.millisecondsSinceEpoch > 0) {
      _lastSavedOnDevice = b.updatedAt.toLocal();
    }
  }

  String _formatSaved(DateTime d) {
    final l = d.toLocal();
    return '${l.day}/${l.month}/${l.year} '
        '${l.hour.toString().padLeft(2, '0')}:'
        '${l.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _saveAndExit() async {
    final bridge = context.read<PiBridgeService>();
    final profile = UserProfile(
      displayName: _name.trim().isEmpty ? UserProfile.defaults.displayName : _name.trim(),
      phone: _phoneController.text.trim(),
      guardianPhone: _guardianController.text.trim(),
      gender: _gender,
      dateOfBirth: _dob,
      avatarIndex: _avatarIndex,
      updatedAt: DateTime.now(),
    );

    try {
      await ProfileStorageService.instance.save(profile);
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save profile on this device: $e'),
          backgroundColor: BionicTheme.danger,
        ),
      );
      return;
    }

    if (mounted) {
      setState(() => _lastSavedOnDevice = DateTime.now());
    }

    final synced = await bridge.syncProfile(
      name: profile.displayName,
      phone: profile.phone,
      guardianPhone: profile.guardianPhone,
      gender: profile.gender,
      dob: profile.dateOfBirth,
    );

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          synced
              ? 'Profile saved on this phone and synced to Raspberry Pi.'
              : 'Profile saved on this phone. Pi sync skipped or unavailable.',
        ),
        backgroundColor: synced ? BionicTheme.safe : BionicTheme.warn,
      ),
    );

    Navigator.pop(context, true);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _guardianController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = UserProfile.avatarPalette;
    final accent = palette[_avatarIndex.clamp(0, palette.length - 1)];

    return BionicScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Edit Profile', style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: () => _saveAndExit(),
            child: const Text(
              'SAVE',
              style: TextStyle(color: BionicTheme.safe, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_lastSavedOnDevice != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Last saved on device: ${_formatSaved(_lastSavedOnDevice!)}',
                  style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
            Center(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _avatarIndex = (_avatarIndex + 1) % palette.length;
                  });
                },
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withOpacity(0.2),
                        border: Border.all(color: accent, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withOpacity(0.3),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Icon(LucideIcons.user, size: 50, color: accent),
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(LucideIcons.refreshCw, size: 16, color: Colors.black),
                    ),
                  ],
                ),
              ),
            ).animate().scale(),
            const SizedBox(height: 16),
            Text(
              'Tap avatar to change color',
              style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'All fields are saved on this phone (app documents). Pi sync is optional.',
              style: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 11),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'PERSONAL IDENTITY',
                style: TextStyle(
                  color: BionicTheme.textDim,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              child: Column(
                children: [
                  _buildTextField('Display Name', _name, (val) => _name = val, LucideIcons.userCircle),
                  const Divider(color: Colors.white10),
                  _buildDropdown(
                    'Gender',
                    const ['Male', 'Female', 'Non-Binary', 'Other'],
                    _gender,
                    (val) => setState(() => _gender = val!),
                  ),
                  const Divider(color: Colors.white10),
                  _buildDatePicker('Date of Birth', _dob, (date) => setState(() => _dob = date)),
                ],
              ),
            ),
            const SizedBox(height: 32),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'EMERGENCY PROTOCOLS',
                style: TextStyle(
                  color: BionicTheme.danger,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              color: BionicTheme.danger.withOpacity(0.05),
              child: Column(
                children: [
                  _buildPhoneField('My Contact', _phoneController, LucideIcons.smartphone),
                  const Divider(color: Colors.white10),
                  _buildPhoneField(
                    'Guardian Contact',
                    _guardianController,
                    LucideIcons.shieldAlert,
                    isGuardian: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, String initial, void Function(String) onChanged, IconData icon) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Colors.white54),
      title: TextFormField(
        initialValue: initial,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
          border: InputBorder.none,
        ),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildPhoneField(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool isGuardian = false,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: isGuardian ? BionicTheme.danger : Colors.white54),
      title: TextFormField(
        controller: controller,
        style: TextStyle(
          color: isGuardian ? BionicTheme.danger : Colors.white,
          fontWeight: isGuardian ? FontWeight.bold : FontWeight.normal,
        ),
        keyboardType: TextInputType.phone,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: isGuardian ? BionicTheme.danger.withOpacity(0.7) : Colors.white.withOpacity(0.5),
          ),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    List<String> items,
    String current,
    void Function(String?) onChanged,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(LucideIcons.users, color: Colors.white54),
      title: DropdownButtonFormField<String>(
        value: current,
        dropdownColor: const Color(0xFF1A1F2E),
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
          border: InputBorder.none,
        ),
        items: items
            .map(
              (value) => DropdownMenuItem<String>(
                value: value,
                child: Text(value),
              ),
            )
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildDatePicker(String label, DateTime current, void Function(DateTime) onSelect) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(LucideIcons.calendar, color: Colors.white54),
      title: Text(label, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
      subtitle: Text(
        '${current.day}/${current.month}/${current.year}',
        style: const TextStyle(color: Colors.white, fontSize: 16),
      ),
      trailing: const Icon(LucideIcons.chevronRight, color: Colors.white24),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: current,
          firstDate: DateTime(1900),
          lastDate: DateTime.now(),
          builder: (context, child) {
            return Theme(
              data: ThemeData.dark().copyWith(
                colorScheme: const ColorScheme.dark(
                  primary: BionicTheme.primary,
                  onPrimary: Colors.white,
                  surface: BionicTheme.card,
                  onSurface: Colors.white,
                ),
              ),
              child: child!,
            );
          },
        );
        if (picked != null) {
          onSelect(picked);
        }
      },
    );
  }
}
