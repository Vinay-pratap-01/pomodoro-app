import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';
import 'preferences_service.dart';

class AudioService {
  static final AudioService instance = AudioService._init();
  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _sfxPlayer = AudioPlayer();
  double _currentVolume = 0.5;
  bool _wasPlayingBeforeInterruption = false;

  AudioService._init();

  Future<void> init() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());

      session.interruptionEventStream.listen((event) {
        if (event.begin) {
          switch (event.type) {
            case AudioInterruptionType.duck:
            case AudioInterruptionType.pause:
            case AudioInterruptionType.unknown:
              _wasPlayingBeforeInterruption = _player.playing;
              _player.pause();
              break;
          }
        } else {
          switch (event.type) {
            case AudioInterruptionType.duck:
            case AudioInterruptionType.pause:
            case AudioInterruptionType.unknown:
              if (_wasPlayingBeforeInterruption) {
                _player.play();
              }
              break;
          }
        }
      });

      String lastTrack = PreferencesService.instance.getString('selected_audio_track') ?? 'assets/audio/white_noise.ogg';
      
      await _player.setAsset(lastTrack);
      await _player.setLoopMode(LoopMode.one);
      await _player.setVolume(_currentVolume);
    } catch (e) {
      print('AudioService init error: $e');
    }
  }

  Future<void> setAsset(String assetPath) async {
    try {
      await PreferencesService.instance.setString('selected_audio_track', assetPath);
      await _player.setAsset(assetPath);
    } catch (e) {
      print('AudioService setAsset error: $e');
    }
  }

  double get volume => _currentVolume;

  Future<void> setVolume(double volume) async {
    _currentVolume = volume;
    await _player.setVolume(volume);
  }

  Future<void> play() async {
    try {
      await _player.play();
    } catch (e) {
      print('AudioService play error: $e');
    }
  }

  Future<void> pause() async {
    await _player.pause();
  }

  Future<void> playAlert(String assetPath) async {
    try {
      await _sfxPlayer.setAsset(assetPath);
      await _sfxPlayer.play();
    } catch (e) {
      print('AudioService playAlert error: $e');
    }
  }

  void dispose() {
    _player.dispose();
    _sfxPlayer.dispose();
  }
}
