import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:http/http.dart' as http;

/// Live vitals from Pi BLE TX (`…def2`) or legacy JSON / HR service.
class PiVitals {
  const PiVitals({
    required this.bpm,
    required this.spo2,
    required this.temperatureC,
    required this.emotion,
    required this.condition,
    required this.timestamp,
    this.pulsePresent = false,
    this.hrBpmRaw,
    this.spo2PctRaw,
    this.tempCRaw,
    this.piMessage,
    this.tsPi,
    this.sourceLabel,
  });

  /// Legacy flat fields (0 when absent). Prefer [shouldShowHr] / [shouldShowSpo2] / [shouldShowTemp].
  final int bpm;
  final int spo2;
  final double temperatureC;
  final String emotion;
  final String condition;
  final DateTime timestamp;

  /// ESP / Pi: finger on oximeter path.
  final bool pulsePresent;
  final int? hrBpmRaw;
  final int? spo2PctRaw;
  final double? tempCRaw;
  final String? piMessage;
  final String? tsPi;
  final String? sourceLabel;

  bool get shouldShowHr => pulsePresent && hrBpmRaw != null;
  bool get shouldShowSpo2 => pulsePresent && spo2PctRaw != null;
  bool get shouldShowTemp => tempCRaw != null;

  static bool? _parseBool(dynamic v) {
    if (v == null) {
      return null;
    }
    if (v is bool) {
      return v;
    }
    if (v is num) {
      return v != 0;
    }
    final s = v.toString().toLowerCase();
    if (s == 'true' || s == '1') {
      return true;
    }
    if (s == 'false' || s == '0') {
      return false;
    }
    return null;
  }

  static int? _parseIntNullable(dynamic v) {
    if (v == null) {
      return null;
    }
    if (v is int) {
      return v;
    }
    if (v is num) {
      return v.toInt();
    }
    final s = v.toString().trim();
    if (s.isEmpty) {
      return null;
    }
    return int.tryParse(s);
  }

  static double? _parseDoubleNullable(dynamic v) {
    if (v == null) {
      return null;
    }
    if (v is double) {
      return v;
    }
    if (v is num) {
      return v.toDouble();
    }
    final s = v.toString().trim();
    if (s.isEmpty) {
      return null;
    }
    return double.tryParse(s);
  }

  static DateTime? _parseTsPi(dynamic v) {
    if (v == null) {
      return null;
    }
    final s = v.toString();
    if (s.isEmpty) {
      return null;
    }
    return DateTime.tryParse(s);
  }

  /// BLE JSON from Pi may use mixed-case keys; normalize top-level names only.
  static Map<String, dynamic> _normalizedKeys(Map<String, dynamic> json) {
    return {for (final e in json.entries) e.key.toLowerCase(): e.value};
  }

  static String? _nonEmptyMessage(dynamic v) {
    final s = v?.toString().trim();
    if (s == null || s.isEmpty) {
      return null;
    }
    return s;
  }

  factory PiVitals.fromJson(Map<String, dynamic> json) {
    final m = _normalizedKeys(json);
    final message = _nonEmptyMessage(m['message']) ?? _nonEmptyMessage(m['msg']);
    final typeStr = m['type']?.toString().toLowerCase() ?? '';
    final hasSensorShape = m.containsKey('pulse_present') ||
        m.containsKey('hr_bpm') ||
        m.containsKey('spo2_pct') ||
        m.containsKey('temp_c') ||
        m.containsKey('heart_rate') ||
        m.containsKey('spo2') ||
        m.containsKey('skin_temp') ||
        typeStr == 'vitals_esp';

    if (message != null && !hasSensorShape) {
      return PiVitals(
        bpm: 0,
        spo2: 0,
        temperatureC: 0,
        emotion: '—',
        condition: 'Waiting',
        timestamp: DateTime.now(),
        piMessage: message,
        sourceLabel: m['source']?.toString(),
      );
    }

    final pulsePresent = _parseBool(m['pulse_present']) ?? false;
    final hrBpm = _parseIntNullable(m['hr_bpm']) ??
        _parseIntNullable(m['heart_rate']);
    final spo2Pct = _parseIntNullable(m['spo2_pct']) ??
        _parseIntNullable(m['spo2']);
    final tempC = _parseDoubleNullable(m['temp_c']) ??
        _parseDoubleNullable(m['temperature_c']) ??
        _parseDoubleNullable(m['skin_temp']);

    final legacyHr = _parseIntNullable(m['heart_rate']);
    final legacySpo2 = _parseIntNullable(m['spo2']);
    final legacySkin = _parseDoubleNullable(m['skin_temp']);

    int bpm = 0;
    if (pulsePresent && hrBpm != null) {
      bpm = hrBpm;
    } else if (legacyHr != null) {
      bpm = legacyHr;
    }

    int spo2v = 0;
    if (pulsePresent && spo2Pct != null) {
      spo2v = spo2Pct;
    } else if (legacySpo2 != null) {
      spo2v = legacySpo2;
    }

    double temp = 0;
    if (tempC != null) {
      temp = tempC;
    } else if (legacySkin != null) {
      temp = legacySkin;
    }

    final emotion = (m['emotion'] ?? 'Unknown').toString();
    var condition = (m['condition'] ?? 'Stable').toString();
    if (m.containsKey('pulse_present') && !pulsePresent) {
      condition = 'No finger';
    }

    return PiVitals(
      bpm: bpm,
      spo2: spo2v,
      temperatureC: temp,
      emotion: emotion,
      condition: condition,
      timestamp: _parseTsPi(m['ts_pi']) ?? DateTime.now(),
      pulsePresent: pulsePresent,
      hrBpmRaw: hrBpm,
      spo2PctRaw: spo2Pct,
      tempCRaw: tempC,
      tsPi: m['ts_pi']?.toString(),
      piMessage: message,
      sourceLabel: m['source']?.toString() ?? m['type']?.toString(),
    );
  }
}

class PiBridgeService extends ChangeNotifier {
  PiBridgeService._();
  static final PiBridgeService instance = PiBridgeService._();

  /// `pi_ble_receiver` primary service (ESP UART → JSON notify on TX).
  final Guid piPrimaryServiceUuid =
      Guid('12345678-1234-5678-1234-56789abcdef0');
  final Guid piRxCharacteristicUuid =
      Guid('12345678-1234-5678-1234-56789abcdef1');
  final Guid piTxCharacteristicUuid =
      Guid('12345678-1234-5678-1234-56789abcdef2');

  /// Standard Heart Rate service (optional; not used by Pi ESP path).
  final Guid vitalsNotifyServiceUuid =
      Guid('0000181D-0000-1000-8000-00805F9B34FB');
  final Guid vitalsNotifyCharUuid =
      Guid('00002A37-0000-1000-8000-00805F9B34FB');

  final Guid qwenServiceUuid = Guid('6E400001-B5A3-F393-E0A9-E50E24DCCA9E');
  final Guid qwenRequestCharUuid =
      Guid('6E400002-B5A3-F393-E0A9-E50E24DCCA9E');
  final Guid qwenResponseCharUuid =
      Guid('6E400003-B5A3-F393-E0A9-E50E24DCCA9E');

  // Optional HTTP fallback for Qwen on Pi.
  String piHttpBaseUrl = 'http://192.168.1.50:8000';

  BluetoothDevice? _device;
  String? _deviceName;
  bool _isConnected = false;
  String _status = 'Pi server not connected';
  PiVitals? _latestVitals;

  BluetoothCharacteristic? _vitalsNotifyChar;
  BluetoothCharacteristic? _qwenRequestChar;
  BluetoothCharacteristic? _qwenResponseChar;
  BluetoothCharacteristic? _piRxChar;
  BluetoothCharacteristic? _piTxChar;

  StreamSubscription<BluetoothConnectionState>? _connectionSub;
  StreamSubscription<List<int>>? _vitalsSub;
  StreamSubscription<List<int>>? _piTxVitalsSub;
  StreamSubscription<List<int>>? _qwenResponseSub;

  Completer<String>? _qwenPendingResponse;
  final StreamController<PiVitals> _vitalsController =
      StreamController<PiVitals>.broadcast();
  /// Reserved for future Pi transcript channel; `pi_ble_receiver` does not push this on …def1.
  final StreamController<String> _translationController =
      StreamController<String>.broadcast();

  bool get isConnected => _isConnected;
  String get status => _status;
  PiVitals? get latestVitals => _latestVitals;
  String get deviceName => _deviceName ?? 'Raspberry Pi';
  Stream<PiVitals> get vitalsStream => _vitalsController.stream;
  Stream<String> get translationStream => _translationController.stream;
  BluetoothDevice? get device => _device;

  /// Optional RX (`…def1`) when Pi runs with `AURALAID_BLE_ACCEPT_APP_WRITES=1`.
  BluetoothCharacteristic? get piRxCharacteristic => _piRxChar;

  /// True when BLE is up and RX (`…def1`) was discovered (writes may still be ignored by Pi until env is set).
  bool get canWritePhoneVitalsToPi => _isConnected && _piRxChar != null;

  /// App → Pi: write UTF-8 JSON to RX characteristic `12345678-1234-5678-1234-56789abcdef1`.
  ///
  /// The Pi must be started with **`AURALAID_BLE_ACCEPT_APP_WRITES=1`** or writes are ignored.
  /// Payload is JSON-encoded; if the encoded body exceeds **512 bytes** it is truncated on the client
  /// to match the Pi’s ATT-friendly limit (align with your server if you raise it).
  ///
  /// [withoutResponse]: use `true` only if the GATT property is write-without-response only on your build.
  Future<bool> writePhoneVitalsToPiRx(
    Map<String, dynamic> payload, {
    bool withoutResponse = false,
  }) async {
    final c = _piRxChar;
    if (!_isConnected || c == null || payload.isEmpty) {
      return false;
    }
    try {
      var bytes = utf8.encode(jsonEncode(payload));
      const maxBytes = 512;
      if (bytes.length > maxBytes) {
        bytes = bytes.sublist(0, maxBytes);
      }
      await c.write(bytes, withoutResponse: withoutResponse);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Same as [writePhoneVitalsToPiRx] using the legacy field names the Pi stack already documents.
  Future<bool> writeLegacyPhoneVitalsToPiRx({
    required int heartRate,
    required int spo2,
    double? skinTemp,
    double? temperatureC,
    String? emotion,
    String? condition,
    bool withoutResponse = false,
  }) {
    final map = <String, dynamic>{
      'heart_rate': heartRate,
      'spo2': spo2,
    };
    final t = temperatureC ?? skinTemp;
    if (t != null) {
      map['skin_temp'] = t;
    }
    if (emotion != null) {
      map['emotion'] = emotion;
    }
    if (condition != null) {
      map['condition'] = condition;
    }
    return writePhoneVitalsToPiRx(map, withoutResponse: withoutResponse);
  }

  void _applyVitals(PiVitals parsed) {
    _latestVitals = parsed;
    _vitalsController.add(parsed);
    notifyListeners();
  }

  Future<void> connectToPi(BluetoothDevice device, {String? name}) async {
    _device = device;
    _deviceName = name ?? device.platformName;
    _status = 'Connecting to $_deviceName...';
    notifyListeners();

    await _connectionSub?.cancel();
    _connectionSub = device.connectionState.listen((state) {
      final connected = state == BluetoothConnectionState.connected;
      _isConnected = connected;
      _status = connected
          ? 'Connected to ${_deviceName ?? "Raspberry Pi"}'
          : 'Disconnected from ${_deviceName ?? "Raspberry Pi"}';
      notifyListeners();
    });

    await device.connect(timeout: const Duration(seconds: 12));

    try {
      await device.requestMtu(512);
    } catch (_) {
      // iOS / web / unsupported — Pi may still work at default ATT MTU.
    }

    await _discoverPiServices(device);

    _isConnected = true;
    _status = 'Pi server ready';
    notifyListeners();
  }

  Future<void> _discoverPiServices(BluetoothDevice device) async {
    final services = await device.discoverServices();
    _vitalsNotifyChar = null;
    _qwenRequestChar = null;
    _qwenResponseChar = null;
    _piRxChar = null;
    _piTxChar = null;

    for (final service in services) {
      for (final c in service.characteristics) {
        if (service.uuid == piPrimaryServiceUuid) {
          if (c.uuid == piTxCharacteristicUuid) {
            _piTxChar = c;
          } else if (c.uuid == piRxCharacteristicUuid) {
            _piRxChar = c;
          }
        }
        if (service.uuid == vitalsNotifyServiceUuid &&
            c.uuid == vitalsNotifyCharUuid) {
          _vitalsNotifyChar = c;
        }
        if (service.uuid == qwenServiceUuid && c.uuid == qwenRequestCharUuid) {
          _qwenRequestChar = c;
        }
        if (service.uuid == qwenServiceUuid && c.uuid == qwenResponseCharUuid) {
          _qwenResponseChar = c;
        }
      }
    }

    await _startPiTxVitalsNotifications();
    await _startVitalsNotifications();
    await _startQwenNotifications();
  }

  /// Pi → app: TX (`…def2`) read + notify, UTF-8 JSON (immediate notify after CCCD write).
  Future<void> _startPiTxVitalsNotifications() async {
    final char = _piTxChar;
    if (char == null) {
      return;
    }
    await _piTxVitalsSub?.cancel();
    await char.setNotifyValue(true);
    _piTxVitalsSub = char.lastValueStream.listen((bytes) {
      if (bytes.isEmpty) {
        return;
      }
      final parsed = _parseVitalsPayload(bytes);
      if (parsed == null) {
        return;
      }
      _applyVitals(parsed);
    });
  }

  Future<void> _startVitalsNotifications() async {
    final char = _vitalsNotifyChar;
    if (char == null) {
      return;
    }
    await _vitalsSub?.cancel();
    await char.setNotifyValue(true);
    _vitalsSub = char.lastValueStream.listen((bytes) {
      if (bytes.isEmpty) {
        return;
      }
      final parsed = _parseVitalsPayload(bytes);
      if (parsed == null) {
        return;
      }
      _applyVitals(parsed);
    });
  }

  Future<void> _startQwenNotifications() async {
    final char = _qwenResponseChar;
    if (char == null) {
      return;
    }
    await _qwenResponseSub?.cancel();
    await char.setNotifyValue(true);
    _qwenResponseSub = char.lastValueStream.listen((bytes) {
      if (bytes.isEmpty || _qwenPendingResponse == null) {
        return;
      }
      final text = utf8.decode(bytes, allowMalformed: true).trim();
      if (!_qwenPendingResponse!.isCompleted) {
        _qwenPendingResponse!.complete(text);
      }
      _qwenPendingResponse = null;
    });
  }

  PiVitals? _parseVitalsPayload(List<int> bytes) {
    final text = utf8.decode(bytes, allowMalformed: true).trim();
    if (text.isEmpty) {
      return null;
    }

    try {
      final data = jsonDecode(text);
      if (data is Map<String, dynamic>) {
        return PiVitals.fromJson(data);
      }
      if (data is Map) {
        return PiVitals.fromJson(Map<String, dynamic>.from(data));
      }
    } catch (_) {
      final p = text.split(',');
      if (p.length >= 5) {
        return PiVitals(
          bpm: int.tryParse(p[0].trim()) ?? 0,
          spo2: int.tryParse(p[1].trim()) ?? 0,
          temperatureC: double.tryParse(p[2].trim()) ?? 0,
          emotion: p[3].trim(),
          condition: p[4].trim(),
          timestamp: DateTime.now(),
        );
      }
    }
    return null;
  }

  String _ingestRawVitals(String raw) {
    if (raw.trim().isEmpty) {
      return 'Pi read succeeded, but payload was empty';
    }
    try {
      final data = jsonDecode(raw);
      if (data is Map) {
        final parsed = PiVitals.fromJson(Map<String, dynamic>.from(data));
        _applyVitals(parsed);
        final hr = parsed.shouldShowHr ? '${parsed.hrBpmRaw}' : '—';
        final ox = parsed.shouldShowSpo2 ? '${parsed.spo2PctRaw}' : '—';
        return 'Pi read ok: HR $hr BPM, SpO₂ $ox%';
      }
    } catch (_) {}
    return 'Pi read ok: $raw';
  }

  /// One-shot read of TX (same bytes as last notify; max 512 B on Pi).
  Future<String> readPiRandomVitalsOnce() async {
    final char = _piTxChar;
    if (!_isConnected || char == null) {
      return 'Pi TX characteristic (…def2) not available';
    }
    try {
      final bytes = await char.read();
      final raw = utf8.decode(bytes, allowMalformed: true).trim();
      return _ingestRawVitals(raw);
    } catch (e) {
      return 'Pi read failed: $e';
    }
  }

  Future<bool> syncProfile({
    required String name,
    required String phone,
    required String guardianPhone,
    required String gender,
    required DateTime dob,
  }) async {
    final payload = {
      'name': name,
      'phone': phone,
      'guardian_phone': guardianPhone,
      'gender': gender,
      'dob': '${dob.year}-${dob.month.toString().padLeft(2, '0')}-${dob.day.toString().padLeft(2, '0')}',
    };

    try {
      final response = await http.post(
        Uri.parse('$piHttpBaseUrl/profile/sync'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<List<String>> fetchSafeRoutes({
    required String start,
    required String end,
  }) async {
    if (start.trim().isEmpty || end.trim().isEmpty) {
      return const [];
    }
    try {
      final response = await http.post(
        Uri.parse('$piHttpBaseUrl/routes/safe'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'start': start, 'end': end}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map && data['routes'] is List) {
          final routes = (data['routes'] as List)
              .map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList();
          return routes;
        }
      }
    } catch (_) {}
    return const [];
  }

  Future<String> askQwen(String question) async {
    if (question.trim().isEmpty) {
      return 'Empty query.';
    }

    final tx = _qwenRequestChar;
    if (_isConnected && tx != null && _qwenResponseChar != null) {
      try {
        _qwenPendingResponse = Completer<String>();
        await tx.write(utf8.encode(question), withoutResponse: false);
        return await _qwenPendingResponse!.future
            .timeout(const Duration(seconds: 20));
      } catch (_) {
        _qwenPendingResponse = null;
      }
    }

    try {
      final uri = Uri.parse('$piHttpBaseUrl/ask');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'question': question}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map && data['answer'] != null) {
          return data['answer'].toString();
        }
      }
      return 'Pi Qwen server returned ${response.statusCode}.';
    } catch (_) {
      return 'Unable to reach Pi Qwen server.';
    }
  }

  Future<void> disconnect() async {
    await _vitalsSub?.cancel();
    await _piTxVitalsSub?.cancel();
    await _qwenResponseSub?.cancel();
    await _connectionSub?.cancel();
    _vitalsSub = null;
    _piTxVitalsSub = null;
    _qwenResponseSub = null;
    _connectionSub = null;

    final d = _device;
    _device = null;
    _vitalsNotifyChar = null;
    _qwenRequestChar = null;
    _qwenResponseChar = null;
    _piRxChar = null;
    _piTxChar = null;
    _isConnected = false;
    _status = 'Pi server disconnected';
    notifyListeners();

    if (d != null) {
      try {
        await d.disconnect();
      } catch (_) {}
    }
  }
}
