import 'package:flutter_test/flutter_test.dart';
import 'package:hushyor/core/l10n/l10n.dart';

void main() {
  tearDown(() => L10n.lang = AppLang.uzLatn);

  test('kirill yozuviga o‘giradi', () {
    expect(toCyrillic('Bugungi holat'), 'Бугунги ҳолат');
    expect(toCyrillic('O‘yinlar'), 'Ўйинлар');
    expect(toCyrillic('Qo‘ng‘iroq'), 'Қўнғироқ');
    expect(toCyrillic('Hushyor'), 'Ҳушёр');
    expect(toCyrillic('Ekran vaqti'), 'Экран вақти');
    expect(toCyrillic('Ma’lumot'), 'Маълумот');
    expect(toCyrillic('Yetarli yangi'), 'Етарли янги');
    expect(toCyrillic('Xiaomi’da: {0} daq'), 'Xiaomi’да: {0} дақ');
    expect(toCyrillic('Telegram’da'), 'Телеграмда');
  });

  test('yangi lotin alifbosiga o‘giradi', () {
    expect(toNewLatin('O‘zbekcha'), 'Ózbekça');
    expect(toNewLatin('Bog‘cha shahri'), 'Boǵça şahri');
    expect(toNewLatin('yangi'), 'yañi');
    expect(toNewLatin('Bugungi holat'), 'Bugungi holat');
    expect(toNewLatin('Eng ko‘p, limitning'), 'Eñ kóp, limitniñ');
    expect(toNewLatin('kodingiz'), 'kodiñiz');
  });

  test('ruscha lug‘at va o‘rinlar', () {
    L10n.lang = AppLang.ru;
    expect('Sozlamalar'.tr, 'Настройки');
    expect(trf('{0} s {1} daq', [3, 6]), '3 ч 6 мин');
    expect('Lug‘atda yo‘q matn'.tr, 'Lug‘atda yo‘q matn');
  });
}
