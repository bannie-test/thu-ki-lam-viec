import 'package:audioplayers/audioplayers.dart';

/// A gentle alarm tone. The same file is bundled as a Flutter asset
/// (`sounds/<id>.wav`, for the preview in Settings) and as an Android raw
/// resource (`res/raw/<id>.wav`, for the notification itself).
class AlarmSound {
  final String id, name, description;
  const AlarmSound(this.id, this.name, this.description);
  String get asset => 'sounds/$id.wav';
}

const alarmSounds = [
  AlarmSound('chuong_gio', 'Chuông gió', 'Leng keng trong trẻo, nhẹ nhàng'),
  AlarmSound('dan_tranh', 'Đàn tranh', 'Giai điệu ngũ cung quen thuộc'),
  AlarmSound(
    'chuong_ngan',
    'Chuông ngân',
    'Hai tiếng chuông ngân, dễ nghe nhất',
  ),
];

AlarmSound alarmSoundById(String? id) =>
    alarmSounds.firstWhere((s) => s.id == id, orElse: () => alarmSounds.first);

/// Plays a short preview of an alarm sound.
abstract class SoundPreview {
  Future<void> play(AlarmSound sound);
  Future<void> stop();
}

class NoSoundPreview implements SoundPreview {
  AlarmSound? playing;
  @override
  Future<void> play(AlarmSound sound) async => playing = sound;
  @override
  Future<void> stop() async => playing = null;
}

class PhoneSoundPreview implements SoundPreview {
  AudioPlayer? _player;

  @override
  Future<void> play(AlarmSound sound) async {
    final p = _player ??= AudioPlayer()..audioCache = AudioCache(prefix: '');
    await p.stop();
    await p.play(AssetSource(sound.asset));
  }

  @override
  Future<void> stop() async => _player?.stop();
}
