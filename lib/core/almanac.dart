import 'dart:math' as math;

import 'package:vnlunar/vnlunar.dart' as vn;

import 'lunar.dart';

/// Traditional Vietnamese almanac ("xem ngày") for one solar day: can chi of
/// the day, month and year, tiết khí, hoàng đạo / hắc đạo, 12 trực, giờ
/// hoàng đạo and how the day suits a person's birth year.
///
/// Rules follow the common lịch vạn niên conventions. Different almanacs
/// disagree on details, so the app presents this as tham khảo.

const can = [
  'Giáp',
  'Ất',
  'Bính',
  'Đinh',
  'Mậu',
  'Kỷ',
  'Canh',
  'Tân',
  'Nhâm',
  'Quý',
];
const chi = [
  'Tý',
  'Sửu',
  'Dần',
  'Mão',
  'Thìn',
  'Tỵ',
  'Ngọ',
  'Mùi',
  'Thân',
  'Dậu',
  'Tuất',
  'Hợi',
];
const conGiap = [
  'Chuột',
  'Trâu',
  'Hổ',
  'Mèo',
  'Rồng',
  'Rắn',
  'Ngựa',
  'Dê',
  'Khỉ',
  'Gà',
  'Chó',
  'Lợn',
];

/// Starting at 0° solar longitude (Xuân phân), every 15°.
const tietKhiNames = [
  'Xuân phân',
  'Thanh minh',
  'Cốc vũ',
  'Lập hạ',
  'Tiểu mãn',
  'Mang chủng',
  'Hạ chí',
  'Tiểu thử',
  'Đại thử',
  'Lập thu',
  'Xử thử',
  'Bạch lộ',
  'Thu phân',
  'Hàn lộ',
  'Sương giáng',
  'Lập đông',
  'Tiểu tuyết',
  'Đại tuyết',
  'Đông chí',
  'Tiểu hàn',
  'Đại hàn',
  'Lập xuân',
  'Vũ thủy',
  'Kinh trập',
];

class Star {
  final String name;
  final bool good;
  const Star(this.name, this.good);
}

/// The 12 gods of the hoàng đạo cycle, from Thanh Long.
const twelveGods = [
  Star('Thanh Long', true),
  Star('Minh Đường', true),
  Star('Thiên Hình', false),
  Star('Chu Tước', false),
  Star('Kim Quỹ', true),
  Star('Kim Đường', true),
  Star('Bạch Hổ', false),
  Star('Ngọc Đường', true),
  Star('Thiên Lao', false),
  Star('Huyền Vũ', false),
  Star('Tư Mệnh', true),
  Star('Câu Trần', false),
];

enum Rating {
  good('Tốt'),
  fair('Bình thường'),
  bad('Xấu');

  final String label;
  const Rating(this.label);
}

class Truc {
  final String name;
  final Rating rating;
  final String good, avoid;
  const Truc(this.name, this.rating, this.good, this.avoid);
}

const twelveTruc = [
  Truc(
    'Kiến',
    Rating.fair,
    'xuất hành, khai trương, nhậm chức',
    'động thổ, đào giếng',
  ),
  Truc(
    'Trừ',
    Rating.good,
    'chữa bệnh, dọn dẹp, cúng giải hạn',
    'cưới hỏi, đi xa',
  ),
  Truc(
    'Mãn',
    Rating.good,
    'cầu tài, cúng tế, mở cửa hàng',
    'kiện tụng, nhậm chức',
  ),
  Truc(
    'Bình',
    Rating.fair,
    'sửa nhà, thăm hỏi, việc thường ngày',
    'đào đất, khai trương lớn',
  ),
  Truc(
    'Định',
    Rating.good,
    'cưới hỏi, ký kết, nhập học, may mặc',
    'kiện tụng, đi xa',
  ),
  Truc(
    'Chấp',
    Rating.fair,
    'tu sửa, trồng cây, thuê người',
    'chuyển nhà, xuất tiền, đi xa',
  ),
  Truc(
    'Phá',
    Rating.bad,
    'phá dỡ nhà cũ, chữa bệnh',
    'cưới hỏi, khai trương, ký kết',
  ),
  Truc(
    'Nguy',
    Rating.bad,
    'cúng bái, việc nhỏ trong nhà',
    'leo cao, đi sông nước, việc lớn',
  ),
  Truc(
    'Thành',
    Rating.good,
    'cưới hỏi, khai trương, nhập trạch, ký kết',
    'kiện tụng',
  ),
  Truc(
    'Thu',
    Rating.fair,
    'thu tiền, nhập kho, cấy gặt',
    'ma chay, khai trương, đi xa',
  ),
  Truc(
    'Khai',
    Rating.good,
    'khai trương, cưới hỏi, làm nhà, nhập học',
    'an táng, chặt cây',
  ),
  Truc(
    'Bế',
    Rating.bad,
    'đắp đê, lấp hố, sửa tường',
    'việc lớn, chữa mắt, khai trương',
  ),
];

class CanChi {
  final int canIndex, chiIndex;
  const CanChi(this.canIndex, this.chiIndex);
  String get name => '${can[canIndex]} ${chi[chiIndex]}';
  @override
  String toString() => name;
}

class GoodHour {
  final int chiIndex;
  final CanChi canChi;
  final Star god;
  const GoodHour(this.chiIndex, this.canChi, this.god);

  /// "23h–1h" for Tý, "1h–3h" for Sửu, …
  String get range {
    final start = (chiIndex * 2 + 23) % 24;
    return '${start}h–${(start + 2) % 24}h';
  }
}

/// How the day relates to the user's birth year.
class AgeMatch {
  final int birthYear;
  final Rating rating;
  final String text;
  const AgeMatch(this.birthYear, this.rating, this.text);
}

class DayAlmanac {
  final DateTime day;
  final LunarDate lunar;
  final CanChi dayCC, monthCC, yearCC;
  final String tietKhi;
  final Star god;
  final Truc truc;
  final List<GoodHour> goodHours;

  /// Con giáp clashing with the day (lục xung).
  final int clashChi;

  DayAlmanac._(
    this.day,
    this.lunar,
    this.dayCC,
    this.monthCC,
    this.yearCC,
    this.tietKhi,
    this.god,
    this.truc,
    this.goodHours,
    this.clashChi,
  );

  bool get hoangDao => god.good;

  /// Overall verdict combining hoàng đạo and trực.
  Rating get rating {
    if (god.good && truc.rating != Rating.bad) return Rating.good;
    if (!god.good && truc.rating == Rating.bad) return Rating.bad;
    return Rating.fair;
  }

  factory DayAlmanac.of(DateTime d) {
    final jd = vn.jdFromDate(d.day, d.month, d.year);
    final lunar = LunarDate.fromSolar(d);
    final dayCC = CanChi((jd + 9) % 10, (jd + 1) % 12);
    final monthCC = CanChi(
      (lunar.year * 12 + lunar.month + 3) % 10,
      (lunar.month + 1) % 12,
    );
    final yearCC = CanChi((lunar.year + 6) % 10, (lunar.year + 8) % 12);

    // Sun longitude at local midnight, in degrees.
    final sun = vn.sunLongitude(jd - 0.5 - 7 / 24) * 180 / math.pi;
    final tietKhi = tietKhiNames[(sun / 15).floor() % 24];

    // Trực follows the solar-term month: the day whose chi equals the month's
    // chi (Dần from Lập xuân) is Kiến.
    final termMonthChi = (((sun - 315 + 360) % 360) ~/ 30 + 2) % 12;
    final truc = twelveTruc[(dayCC.chiIndex - termMonthChi + 12) % 12];

    // Hoàng đạo: Thanh Long starts at Tý in months 1 and 7, Dần in 2 and 8, …
    final dayStart = ((lunar.month - 1) % 6) * 2;
    final god = twelveGods[(dayCC.chiIndex - dayStart + 12) % 12];

    // Giờ hoàng đạo: the same cycle over the 12 two-hour periods.
    final hourStart = ((dayCC.chiIndex % 6) * 2 + 8) % 12;
    final hours = <GoodHour>[
      for (var h = 0; h < 12; h++)
        if (twelveGods[(h - hourStart + 12) % 12].good)
          GoodHour(
            h,
            CanChi((dayCC.canIndex * 2 + h) % 10, h),
            twelveGods[(h - hourStart + 12) % 12],
          ),
    ];

    return DayAlmanac._(
      d,
      lunar,
      dayCC,
      monthCC,
      yearCC,
      tietKhi,
      god,
      truc,
      hours,
      (dayCC.chiIndex + 6) % 12,
    );
  }

  /// The day seen from the age of someone born in solar year [birthYear].
  /// Uses the lunar-year chi, which is right for anyone born after Tết.
  AgeMatch forBirthYear(int birthYear) {
    final b = (birthYear + 8) % 12;
    final d = dayCC.chiIndex;
    final age = 'tuổi ${chi[b]} (${conGiap[b].toLowerCase()})';
    final (Rating r, String why) = switch (0) {
      _ when b == d => (
        Rating.fair,
        'Ngày ${chi[d]} trùng $age. Ngày bình ổn, làm việc quen thuộc thì thuận.',
      ),
      _ when (b - d + 12) % 12 == 6 => (
        Rating.bad,
        'Ngày ${chi[d]} xung với $age. Nên giữ sức khỏe, tránh việc lớn và đi xa.',
      ),
      _ when b % 4 == d % 4 => (
        Rating.good,
        'Ngày ${chi[d]} tam hợp với $age. Ngày thuận lợi để gặp gỡ, làm việc quan trọng.',
      ),
      _ when (b + d) % 12 == 1 => (
        Rating.good,
        'Ngày ${chi[d]} lục hợp với $age. Ngày êm ấm, hợp sum họp gia đình.',
      ),
      _ when (b + d) % 12 == 7 => (
        Rating.bad,
        'Ngày ${chi[d]} hại với $age. Nên nhẹ nhàng, tránh tranh cãi.',
      ),
      _ => (
        Rating.fair,
        'Ngày ${chi[d]} không xung không hợp với $age. Mọi việc bình thường.',
      ),
    };
    return AgeMatch(birthYear, r, why);
  }
}
