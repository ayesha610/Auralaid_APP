import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:record/record.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class SoundRadarService {
  late Interpreter _interpreter;
  List<String> _labels = [];

  final AudioRecorder _audioRecorder = AudioRecorder();
  StreamSubscription<Uint8List>? _audioStreamSubscription;

  final int _requiredSamples = 15600; // 0.975 seconds at 16kHz
  List<double> _audioBuffer = [];

  final StreamController<String> _recognitionStreamController =
      StreamController<String>.broadcast();
  Stream<String> get recognitionStream => _recognitionStreamController.stream;

  bool _isInitialized = false;

  Future<void> initializeEngine() async {
    if (_isInitialized) return;

    final labelData = await rootBundle.loadString('assets/models/yamnet_class_map.csv');
    _labels = labelData.split('\n').skip(1).map((line) {
      final parts = line.split(',');
      return parts.length > 2 ? parts[2].replaceAll('"', '').trim() : '';
    }).toList();

    _interpreter = await Interpreter.fromAsset('assets/models/yamnet.tflite');
    _isInitialized = true;
  }

  Future<void> startListening() async {
    if (!_isInitialized) await initializeEngine();

    if (await _audioRecorder.hasPermission()) {
      final stream = await _audioRecorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );

      _audioStreamSubscription = stream.listen((Uint8List data) {
        _processAudioBytes(data);
      });
    } else {
      _recognitionStreamController.add('Error: Permission Denied');
    }
  }

  void _processAudioBytes(Uint8List data) {
    final int16List = data.buffer.asInt16List();
    for (var i = 0; i < int16List.length; i++) {
      _audioBuffer.add(int16List[i] / 32768.0);
    }

    while (_audioBuffer.length >= _requiredSamples) {
      final chunk = _audioBuffer.sublist(0, _requiredSamples);
      _audioBuffer = _audioBuffer.sublist(_requiredSamples);
      _runInference(chunk);
    }
  }

  void _runInference(List<double> inputData) {
    final input = [inputData];
    final output = List.filled(1 * 521, 0.0).reshape([1, 521]);

    _interpreter.run(input, output);

    var maxScore = 0.0;
    var maxIndex = 0;
    for (var i = 0; i < output[0].length; i++) {
      if (output[0][i] > maxScore) {
        maxScore = output[0][i] as double;
        maxIndex = i;
      }
    }

    if (maxScore > 0.35) {
      final detectedSound = maxIndex < _labels.length ? _labels[maxIndex] : '';
      if (detectedSound.isNotEmpty &&
          detectedSound != 'Silence' &&
          detectedSound != 'Speech') {
        _recognitionStreamController.add(detectedSound);
      }
    }
  }

  Future<void> stopListening() async {
    await _audioStreamSubscription?.cancel();
    _audioStreamSubscription = null;
    await _audioRecorder.stop();
    _audioBuffer.clear();
  }

  void dispose() {
    stopListening();
    _recognitionStreamController.close();
    if (_isInitialized) {
      _interpreter.close();
    }
  }
}
