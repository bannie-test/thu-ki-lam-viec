import 'package:audioplayers/audioplayers.dart';

/// An alarm tone. Bundled tones exist as a Flutter asset (`sounds/<id>.wav`,
/// for the preview in Settings) and as an Android raw resource
/// (`res/raw/<id>.wav`, for the notification itself). Phone tones point at
/// the sound chosen in the phone's own settings (on Xiaomi: the Clock app's
/// alarm, the ringtone or the notification sound), through [uri].
class AlarmSound {
  final String id, name, description;
  final String? uri;
  const AlarmSound(this.id, this.name, this.description, {this.uri});
  String get asset => 'sounds/$id.wav';

  /// True for the phone's own sounds; they can only be heard as a real
  /// notification, not in the in-app preview.
  bool get fromPhone => uri != null;
}

const alarmSounds = [
  AlarmSound('chuong_gio', 'Chuông gió', 'Leng keng trong trẻo, nhẹ nhàng'),
  AlarmSound('dan_tranh', 'Đàn tranh', 'Giai điệu ngũ cung quen thuộc'),
  AlarmSound(
    'chuong_ngan',
    'Chuông ngân',
    'Hai tiếng chuông ngân, dễ nghe nhất',
  ),
  AlarmSound(
    'may_bao_thuc',
    'Chuông báo thức của máy',
    'Giống đồng hồ báo thức trên điện thoại (Xiaomi, Samsung…)',
    uri: 'content://settings/system/alarm_alert',
  ),
  AlarmSound(
    'may_nhac_chuong',
    'Nhạc chuông của máy',
    'Giống khi có cuộc gọi đến',
    uri: 'content://settings/system/ringtone',
  ),
  AlarmSound(
    'may_thong_bao',
    'Âm thông báo của máy',
    'Giống tiếng tin nhắn, thông báo',
    uri: 'content://settings/system/notification_sound',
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
    if (sound.fromPhone) return; // heard through a test notification instead
    final p = _player ??= AudioPlayer()..audioCache = AudioCache(prefix: '');
    await p.stop();
    await p.play(AssetSource(sound.asset));
  }

  @override
  Future<void> stop() async => _player?.stop();
}
