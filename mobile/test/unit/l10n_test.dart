import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/l10n/ru.dart';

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

  test('ilovadagi har bir matnning ruschasi bor', () {
    // Yonma-yon satrlar ('a ' 'b'.tr) bitta kalit bo'ladi.
    const literal = r"'(?:[^'\\\n]|\\.)*'";
    final used = RegExp(
      '((?:$literal\\s*)+)\\.tr\\b|trf\\(\\s*((?:$literal\\s*)+)',
    );
    L10n.lang = AppLang.ru;
    final missing = <String>{};
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      for (final m in used.allMatches(f.readAsStringSync())) {
        final key = RegExp(literal)
            .allMatches(m[1] ?? m[2]!)
            .map((l) => l[0]!.substring(1, l[0]!.length - 1))
            .join()
            .replaceAll(r'\n', '\n');
        if (key.contains(r'$') || !key.contains(RegExp('[A-Za-z]{2}'))) {
          continue;
        }
        if (!ruStrings.containsKey(key)) missing.add(key);
      }
    }
    expect(missing, isEmpty);
  });
}
