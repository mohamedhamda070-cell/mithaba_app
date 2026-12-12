import 'package:flutter_test/flutter_test.dart';
import 'package:mithaba/core/prayer_calculator.dart';

void main() {
  test('حساب مواقيت القاهرة قريب من القيم المعروفة', () {
    final t = PrayerCalculator.compute(
      date: DateTime(2026, 12, 12),
      latitude: 30.0444,
      longitude: 31.2357,
      method: kCalcMethods.first,
    );
    // الفجر قبل الشروق، والمغرب بعد العصر، والعشاء بعد المغرب
    expect(t.at(Prayer.fajr).isBefore(t.at(Prayer.sunrise)), true);
    expect(t.at(Prayer.sunrise).isBefore(t.at(Prayer.dhuhr)), true);
    expect(t.at(Prayer.dhuhr).isBefore(t.at(Prayer.asr)), true);
    expect(t.at(Prayer.asr).isBefore(t.at(Prayer.maghrib)), true);
    expect(t.at(Prayer.maghrib).isBefore(t.at(Prayer.isha)), true);
    // الظهر في القاهرة شتاءً حوالي ١١:٤٥–١٢:٠٥
    expect(t.at(Prayer.dhuhr).hour, inInclusiveRange(11, 12));
  });

  test('اتجاه القبلة من القاهرة حوالي ١٣٦ درجة', () {
    final b = PrayerCalculator.qiblaBearing(30.0444, 31.2357);
    expect(b, closeTo(136, 4));
  });
}
