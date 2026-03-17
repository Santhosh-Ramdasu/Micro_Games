import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AudioManager {
  final AudioPlayer _player = AudioPlayer();

  Future<void> playMergeSound() async {
    try {
      if (_player.state == PlayerState.playing) {
        await _player.stop(); // Stop previous sound for snappy feel
      }
      await _player.play(AssetSource('audio/merge.mp3'));
    } catch (e) {
      debugPrint("Audio Error: $e");
    }
  }

  void dispose() {
    _player.dispose();
  }
}
