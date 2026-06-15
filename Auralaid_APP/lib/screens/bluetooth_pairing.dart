import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/pi_bridge_service.dart';
import '../theme/bionic_theme.dart';
import '../widgets/glass_card.dart';
import 'command_center.dart';

class BluetoothPairing extends StatefulWidget {
  const BluetoothPairing({super.key});
  @override
  State<BluetoothPairing> createState() => _BluetoothPairingState();
}

class _BluetoothPairingState extends State<BluetoothPairing> {
  static const Duration _scanDuration = Duration(seconds: 8);
  static const int _maxConnectAttempts = 3;
  /// Optional one-shot TX read after connect (notifications are primary).
  static const bool _piReadMode = true;
  // TODO: replace with production UUIDs from your peripheral firmware.
  static const String _vitalsServiceUuid =
      '12345678-1234-5678-1234-56789abcdef0';
  static const String _piReadCharacteristicUuid =
      '12345678-1234-5678-1234-56789abcdef2';
  // Show only Raspberry Pi-like devices during scan.
  static const bool _piOnlyScan = true;
  bool _isScanning = false;
  bool _isConnecting = false;
  String _status = 'Preparing BLE...';
  String? _connectingDeviceId;
  String? _lastPiReadResult;

  final Map<String, BluetoothDevice> _deviceRegistry = {};
  final List<_UiBleDevice> _devices = [];

  StreamSubscription<BluetoothAdapterState>? _adapterStateSub;
  StreamSubscription<List<ScanResult>>? _scanResultSub;

  bool _isLikelyRealDevice({
    required String advName,
    required String platformName,
    required int rssi,
  }) {
    final hasName = advName.trim().isNotEmpty || platformName.trim().isNotEmpty;
    // Ignore weak/noisy hits that commonly appear as ghost scan rows.
    final strongEnough = rssi > -92;
    return hasName && strongEnough;
  }

  @override
  void initState() {
    super.initState();
    _setupBle();
  }

  Future<void> _setupBle() async {
    _adapterStateSub = FlutterBluePlus.adapterState.listen((state) {
      if (!mounted) {
        return;
      }
      if (state == BluetoothAdapterState.on) {
        _startScan();
      } else {
        setState(() {
          _isScanning = false;
          _status = 'Enable Bluetooth to scan for Raspberry Pi 4';
        });
      }
    });

    _scanResultSub = FlutterBluePlus.scanResults.listen((results) {
      bool changed = false;
      for (final result in results) {
        final id = result.device.remoteId.str;
        final advName = result.advertisementData.advName.trim();
        final platformName = result.device.platformName.trim();
        if (!_isLikelyRealDevice(
          advName: advName,
          platformName: platformName,
          rssi: result.rssi,
        )) {
          continue;
        }

        final resolvedName = advName.isNotEmpty
            ? advName
            : platformName;
        if (_piOnlyScan && !_looksLikePi(resolvedName)) {
          continue;
        }

        _deviceRegistry[id] = result.device;

        final index = _devices.indexWhere((d) => d.id == id);
        final next = _UiBleDevice(
          id: id,
          name: resolvedName,
          rssi: result.rssi,
          isPi: _looksLikePi(resolvedName),
        );
        if (index >= 0) {
          _devices[index] = next;
        } else {
          _devices.add(next);
        }
        changed = true;
      }

      if (!mounted || !changed) {
        return;
      }

      _devices.sort((a, b) {
        if (a.isPi != b.isPi) {
          return a.isPi ? -1 : 1;
        }
        return b.rssi.compareTo(a.rssi);
      });

      setState(() {
        _status = _isScanning
            ? 'Scanning... ${_devices.length} device(s) found'
            : 'Scan complete';
      });
    });

    final permissionsOkay = await _requestBlePermissions();
    if (!permissionsOkay && mounted) {
      setState(() {
        _status = 'Bluetooth permissions denied';
      });
      return;
    }
    await _startScan();
  }

  Future<bool> _requestBlePermissions() async {
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
      Permission.locationWhenInUse,
    ].request();

    final scanGranted = statuses[Permission.bluetoothScan]?.isGranted ?? true;
    final connectGranted =
        statuses[Permission.bluetoothConnect]?.isGranted ?? true;
    final locationGrantedLegacy =
        statuses[Permission.location]?.isGranted ?? true;
    final locationGranted =
        statuses[Permission.locationWhenInUse]?.isGranted ?? true;

    final okay = scanGranted &&
        connectGranted &&
        (locationGranted || locationGrantedLegacy);

    if (!okay && mounted) {
      setState(() {
        _status = 'Bluetooth permissions denied. Allow Nearby devices + Location.';
      });
    }

    return okay;
  }

  Future<bool> _verifyScanPrerequisites() async {
    final adapterState = await FlutterBluePlus.adapterState.first;
    if (adapterState != BluetoothAdapterState.on) {
      if (mounted) {
        setState(() {
          _status = 'Bluetooth is OFF. Please enable Bluetooth.';
        });
      }
      return false;
    }

    final locationEnabled = await Geolocator.isLocationServiceEnabled();
    if (!locationEnabled) {
      if (mounted) {
        setState(() {
          _status =
              'Location service is OFF. Enable Location service for BLE scan.';
        });
      }
      return false;
    }

    return true;
  }

  Future<void> _startScan() async {
    if (_isConnecting) {
      return;
    }

    final permissionsOkay = await _requestBlePermissions();
    if (!permissionsOkay) {
      return;
    }

    final canScan = await _verifyScanPrerequisites();
    if (!canScan) {
      return;
    }

    if (await FlutterBluePlus.isScanning.first) {
      await FlutterBluePlus.stopScan();
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _isScanning = true;
      _status = 'Scanning for BLE devices...';
      _devices.clear();
      _deviceRegistry.clear();
      _lastPiReadResult = null;
    });

    try {
      await FlutterBluePlus.startScan(timeout: _scanDuration);
      if (!mounted) {
        return;
      }
      setState(() {
        _status = _devices.isEmpty
            ? 'No stable BLE devices found. Keep Pi advertising and retry.'
            : 'Scan complete. Select device to connect.';
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _status = 'Scan failed. Check Bluetooth/Location and retry. ($e)';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
    }
  }

  bool _looksLikePi(String name) {
    final n = name.toLowerCase();
    return n.contains('auralaid') ||
        n.contains('raspberry') ||
        n.contains('pi 4') ||
        n.contains('pi');
  }

  /// Continue without Pi: stop scan, clear any partial BLE state, open Command Center.
  Future<void> _skipToHome() async {
    if (_isConnecting) {
      return;
    }
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
    try {
      await PiBridgeService.instance.disconnect();
    } catch (_) {}
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Continuing without Pi. Connect anytime from the Bluetooth icon.',
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: BionicTheme.card,
        duration: const Duration(seconds: 3),
      ),
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const CommandCenter()),
    );
  }

  Future<void> _connect(_UiBleDevice target) async {
    final device = _deviceRegistry[target.id];
    if (device == null || _isConnecting) {
      return;
    }

    setState(() {
      _isConnecting = true;
      _connectingDeviceId = target.id;
      _status = 'Connecting to ${target.name}...';
    });

    Object? lastError;
    for (int attempt = 1; attempt <= _maxConnectAttempts; attempt++) {
      try {
        await PiBridgeService.instance.connectToPi(device, name: target.name);
        final services = await device.discoverServices();
        final sendResult = await _sendTestVitals(device, services);
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Connected to ${target.name}. $sendResult'),
            backgroundColor: BionicTheme.safe,
          ),
        );
        setState(() {
          _lastPiReadResult = sendResult;
        });
        if (_piReadMode) {
          final firstRead = await PiBridgeService.instance.readPiRandomVitalsOnce();
          if (mounted) {
            setState(() {
              _lastPiReadResult = firstRead;
            });
          }
        }
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const CommandCenter()),
        );
        return;
      } catch (e) {
        lastError = e;
        try {
          await PiBridgeService.instance.disconnect();
        } catch (_) {}
        await Future.delayed(const Duration(milliseconds: 600));
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _status = 'Connection failed after $_maxConnectAttempts attempts';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Failed to connect: $lastError'),
        backgroundColor: Colors.redAccent,
      ),
    );
    setState(() {
      _isConnecting = false;
      _connectingDeviceId = null;
    });
  }

  Future<String> _sendTestVitals(
    BluetoothDevice device,
    List<BluetoothService> services,
  ) async {
    final serviceMatch = services.any((s) => s.uuid.str.toLowerCase() ==
        _vitalsServiceUuid.toLowerCase());
    final readCharMatch = services.any((s) => s.characteristics.any((c) =>
        c.uuid.str.toLowerCase() == _piReadCharacteristicUuid.toLowerCase()));
    if (!serviceMatch || !readCharMatch) {
      return 'Connected, but Pi read UUIDs not found';
    }
    return 'Pi read UUIDs matched. Polling starts in background.';
  }

  @override
  void dispose() {
    _adapterStateSub?.cancel();
    _scanResultSub?.cancel();
    unawaited(FlutterBluePlus.stopScan());
    super.dispose();
  }

  IconData _iconFor(_UiBleDevice device) {
    if (device.isPi) {
      return LucideIcons.cpu;
    }
    return LucideIcons.bluetooth;
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white;
    final dimColor = BionicTheme.dimText(context);

    return Scaffold(
      backgroundColor: BionicTheme.adaptiveBackground(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text("Audio Sources"),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft), 
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _isConnecting ? null : _skipToHome,
            child: Text(
              'Skip',
              style: TextStyle(
                color: _isConnecting
                    ? dimColor.withOpacity(0.4)
                    : BionicTheme.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(LucideIcons.refreshCw),
            onPressed: _isConnecting ? null : _startScan,
            tooltip: 'Scan again',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            
            // PROFESSIONAL RADAR ANIMATION
            Center(
              child: SizedBox(
                height: 180,
                width: 180,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Pulsing Circles
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: BionicTheme.primary.withOpacity(0.5), width: 1),
                      ),
                    ).animate(onPlay: (c) => c.repeat(period: 2000.ms))
                     .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.4, 1.4))
                     .fadeOut(delay: 500.ms),
                    
                    // FIXED: Moved delay to .animate() parameter
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: BionicTheme.safe.withOpacity(0.3), width: 1),
                      ),
                    ).animate(delay: 500.ms, onPlay: (c) => c.repeat(period: 2000.ms))
                     .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.4, 1.4))
                     .fadeOut(delay: 1000.ms),

                    // Central Icon
                    GlassCard(
                      borderRadius: 50,
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Icon(
                          LucideIcons.bluetooth,
                          size: 40,
                          color: textColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),
            Text(
              _status,
              style: TextStyle(color: dimColor, letterSpacing: 1.2),
              textAlign: TextAlign.center,
            ),
            if (_lastPiReadResult != null) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _lastPiReadResult!,
                  style: TextStyle(
                    color: _lastPiReadResult!.toLowerCase().contains('ok')
                        ? BionicTheme.safe
                        : BionicTheme.warn,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            const SizedBox(height: 20),

            // DEVICE LIST
            Expanded(
              child: _devices.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _isScanning
                                ? 'Searching for nearby BLE devices...'
                                : 'No devices yet. Tap refresh.',
                            style: TextStyle(color: dimColor),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _isConnecting ? null : _startScan,
                                icon: const Icon(LucideIcons.refreshCw, size: 18),
                                label: const Text('Rescan'),
                              ),
                              OutlinedButton.icon(
                                onPressed: openAppSettings,
                                icon: const Icon(LucideIcons.settings, size: 18),
                                label: const Text('Settings'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'No Pi available?',
                            style: TextStyle(
                              color: dimColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _isConnecting ? null : _skipToHome,
                            child: const Text(
                              'Continue without pairing',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                                decorationThickness: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: _devices.length,
                      itemBuilder: (context, index) {
                        final dev = _devices[index];
                        final connectingNow = _connectingDeviceId == dev.id;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: GlassCard(
                            child: ListTile(
                              leading: Icon(_iconFor(dev), color: Colors.white),
                              title: Text(
                                dev.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                              subtitle: Text(
                                'ID: ${dev.id} • RSSI ${dev.rssi}',
                                style: TextStyle(
                                  color: dimColor,
                                  fontSize: 10,
                                ),
                              ),
                              trailing: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: BionicTheme.primary,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: (_isConnecting || _isScanning)
                                    ? null
                                    : () => _connect(dev),
                                child: Text(connectingNow ? 'Connecting' : 'Connect'),
                              ),
                            ),
                          ).animate().fadeIn().slideX(),
                        );
                      },
                    ),
            ),
            if (!_isConnecting)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: OutlinedButton(
                  onPressed: _skipToHome,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    foregroundColor: dimColor,
                    side: BorderSide(color: dimColor.withOpacity(0.35)),
                  ),
                  child: const Text(
                    'Skip — open main menu without Pi',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _UiBleDevice {
  const _UiBleDevice({
    required this.id,
    required this.name,
    required this.rssi,
    required this.isPi,
  });

  final String id;
  final String name;
  final int rssi;
  final bool isPi;
}