import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:whisper_ggml_plus/whisper_ggml_plus.dart';

/// Offline chunk-based Whisper transcription (on-device).
class TranscriptionService {
  final AudioRecorder _audioRecorder = AudioRecorder();
  final WhisperController _whisperController = WhisperController();
  final WhisperModel _model = WhisperModel.tiny;

  final StreamController<String> _textStreamController =
      StreamController<String>.broadcast();
  Stream<String> get textStream => _textStreamController.stream;

  bool _isListening = false;
  String? _tempAudioPath;
  String _latestText = '';
  bool _isEngineReady = false;

  static bool get engineSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Copy ggml-tiny model file to writable storage and initialize Whisper.
  Future<void> initializeEngine() async {
    if (!engineSupported) {
      _textStreamController.add(
        'Offline Whisper is available on Android/iOS in this build.',
      );
      return;
    }
    if (_isEngineReady) {
      return;
    }

    try {
      // whisper_ggml_plus expects model in its managed model path.
      final targetModelPath = await _whisperController.getPath(_model);
      final modelFile = File(targetModelPath);
      if (!await modelFile.exists()) {
        final byteData = await rootBundle.load('assets/models/ggml-tiny.bin');
        await modelFile.parent.create(recursive: true);
        await modelFile.writeAsBytes(
          byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          ),
          flush: true,
        );
      }
      _isEngineReady = true;
    } catch (e) {
      _textStreamController.add('Failed to initialize Whisper model: $e');
    }
  }

  /// Starts recording audio chunk. Call on press/hold start.
  Future<void> startListeningChunk() async {
    if (_isListening) {
      return;
    }
    await initializeEngine();
    if (!_isEngineReady) {
      return;
    }

    if (!await _audioRecorder.hasPermission()) {
      _textStreamController.add('Microphone permission denied.');
      return;
    }
    final dir = await getApplicationDocumentsDirectory();
    _tempAudioPath = '${dir.path}/chunk.wav';
    await _audioRecorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: _tempAudioPath!,
    );
    _isListening = true;
    _textStreamController.add('Listening...');
  }

  /// Stops chunk recording and runs local Whisper transcription.
  Future<void> stopAndTranscribe() async {
    if (!_isListening || _tempAudioPath == null || !_isEngineReady) {
      return;
    }

    await _audioRecorder.stop();
    _isListening = false;
    try {
      final result = await _whisperController.transcribe(
        model: _model,
        audioPath: _tempAudioPath!,
        lang: 'auto',
      );
      final clean = result?.transcription.text.trim() ?? '';
      if (clean.isNotEmpty) {
        _latestText = _latestText.isEmpty ? clean : '$_latestText $clean';
        _textStreamController.add(_latestText);
      }
    } catch (e) {
      _textStreamController.add('Whisper transcription failed: $e');
    }
  }

  void clearTranscript() {
    _latestText = '';
    _textStreamController.add('');
  }

  /// Releases recorder and stream. Call from [State.dispose].
  Future<void> disposeAsync() async {
    if (_isListening) {
      await _audioRecorder.stop();
      _isListening = false;
    }
    await _audioRecorder.dispose();
    await _textStreamController.close();
  }
}
