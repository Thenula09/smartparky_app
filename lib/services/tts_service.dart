import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;
  TtsService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Configure TTS settings
      await _flutterTts.setLanguage("en-US");
      await _flutterTts.setSpeechRate(0.5); // Normal speed
      await _flutterTts.setVolume(1.0); // Maximum volume
      await _flutterTts.setPitch(1.0); // Normal pitch

      // iOS specific settings
      await _flutterTts.setSharedInstance(true);
      await _flutterTts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [
          IosTextToSpeechAudioCategoryOptions.allowBluetooth,
          IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
          IosTextToSpeechAudioCategoryOptions.mixWithOthers,
        ],
        IosTextToSpeechAudioMode.voicePrompt,
      );

      _isInitialized = true;
    } catch (e) {
      print('❌ Error initializing TTS: $e');
    }
  }

  Future<void> announceNewBooking(String ownerName,
      {String? vehicleType}) async {
    try {
      await initialize();

      // Stop any ongoing speech
      await _flutterTts.stop();

      // Create beautiful announcement based on vehicle type
      String message;
      if (vehicleType != null && vehicleType.isNotEmpty) {
        final vehicle = vehicleType.toLowerCase();

        if (vehicle.contains('car')) {
          message = "Hey! You have a new car booking!";
        } else if (vehicle.contains('bike')) {
          message = "Hey! You have a new bike booking!";
        } else if (vehicle.contains('three') ||
            vehicle.contains('wheel') ||
            vehicle.contains('tuk')) {
          message = "Hey! You have a new three-wheel booking!";
        } else if (vehicle.contains('lorry') || vehicle.contains('truck')) {
          message = "Hey! You have a new lorry booking!";
        } else if (vehicle.contains('bus') || vehicle.contains('van')) {
          message = "Hey! You have a new bus booking!";
        } else {
          message = "Hey! You have a new $vehicleType booking!";
        }
      } else {
        message = "Hey! You have a new parking booking!";
      }

      print('🔊 TTS: Speaking - "$message"');
      await _flutterTts.speak(message);
    } catch (e) {
      print('❌ Error in TTS announcement: $e');
    }
  }

  Future<void> announcePayment(String ownerName, double amount) async {
    try {
      await initialize();
      await _flutterTts.stop();

      final message = "Hi $ownerName, payment received for $amount rupees";
      print('🔊 TTS: Speaking - "$message"');
      await _flutterTts.speak(message);
    } catch (e) {
      print('❌ Error in TTS announcement: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      print('❌ Error stopping TTS: $e');
    }
  }

  void dispose() {
    _flutterTts.stop();
  }
}
