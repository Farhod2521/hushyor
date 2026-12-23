// Ilova tillari: o'zbekcha (lotin), o'zbekcha (kirill), o'zbekcha (yangi
// lotin alifbosi) va ruscha.
//
// Manba matnlar o'zbek lotin yozuvida yoziladi va kalit sifatida ishlatiladi:
// kirill va yangi lotin avtomatik o'giriladi, ruscha [ruStrings] lug'atidan
// olinadi (topilmasa — lotincha qoladi).
import 'package:hushyor/core/l10n/ru.dart';

enum AppLang {
  uzLatn('uz', 'O‘zbekcha', 'Lotin yozuvi'),
  uzCyrl('uz', 'Ўзбекча', 'Кирилл ёзуви'),
  uzNew('uz', 'Ózbekça', 'Yañi lotin alifbosi'),
  ru('ru', 'Русский', 'Русский язык');

  const AppLang(this.code, this.title, this.subtitle);

  /// Material/Cupertino lokalizatsiyasi uchun til kodi.
  final String code;

  /// Tanlov ro'yxatida o'z yozuvida ko'rinadigan nom.
  final String title;
  final String subtitle;
}

abstract final class L10n {
  static AppLang lang = AppLang.uzLatn;

  static final Map<AppLang, Map<String, String>> _cache = {};

  /// Manba matnni joriy tilga o'giradi.
  static String t(String s) {
    switch (lang) {
      case AppLang.uzLatn:
        return s;
      case AppLang.ru:
        return ruStrings[s] ?? s;
      case AppLang.uzCyrl:
      case AppLang.uzNew:
        final cache = _cache.putIfAbsent(lang, () => {});
        return cache.putIfAbsent(
          s,
          () => lang == AppLang.uzCyrl ? toCyrillic(s) : toNewLatin(s),
        );
    }
  }
}

extension Tr on String {
  /// Joriy tildagi matn.
  String get tr => L10n.t(this);
}

/// `{0}`, `{1}`... o'rinlariga qiymatlar qo'yilgan tarjima.
/// Qiymatlar (ism, ilova nomi, raqam) o'girilmaydi.
String trf(String template, List<Object?> args) {
  var s = L10n.t(template);
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i]}');
  }
  return s;
}

// --- Yozuvni o'girish -----------------------------------------------------

const _apostrophes = {'‘', '’', 'ʻ', 'ʼ', "'", '`'};

/// Lotincha qoladigan nomlar (brendlar, qisqartmalar).
const _keepLatin = {
  'Xiaomi',
  'Chrome',
  'Google',
  'Instagram',
  'YouTube',
  'SMS',
  'SDK',
  'PIN',
  'Wi',
  'Fi',
  'Play',
  'Protect',
};

const _vowels = 'aeiouAEIOUаеиоуэюяёўАЕИОУЭЮЯЁЎ';

bool _isLetter(String c) =>
    RegExp('[A-Za-zА-Яа-яЁёЎўҚқҒғҲҳ]').hasMatch(c) || _apostrophes.contains(c);

/// Matnni so'z va boshqa belgilarga bo'lib, faqat so'zlarni o'giradi;
/// `{0}` kabi o'rinlar va brend nomlari tegilmaydi.
String _mapWords(String s, String Function(String word) f) {
  final out = StringBuffer();
  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c == '{') {
      final j = s.indexOf('}', i);
      if (j > i) {
        out.write(s.substring(i, j + 1));
        i = j + 1;
        continue;
      }
    }
    if (RegExp('[A-Za-z]').hasMatch(c)) {
      var j = i;
      while (j < s.length && _isLetter(s[j])) {
        j++;
      }
      // So'z oxiridagi tutuq belgisi so'zga tegishli emas.
      var word = s.substring(i, j);
      var tail = '';
      while (word.isNotEmpty && _apostrophes.contains(word[word.length - 1])) {
        tail = word[word.length - 1] + tail;
        word = word.substring(0, word.length - 1);
      }
      out
        ..write(_convertWord(word, f))
        ..write(tail);
      i = j;
      continue;
    }
    out.write(c);
    i++;
  }
  return out.toString();
}

String _convertWord(String word, String Function(String) f) {
  // "Telegram’da", "Xiaomi’da": brend + qo'shimcha.
  for (final a in _apostrophes) {
    final k = word.indexOf(a);
    if (k > 0) {
      final head = word.substring(0, k);
      if (_keepLatin.contains(head)) {
        return '$head’${f(word.substring(k + 1))}';
      }
    }
  }
  if (_keepLatin.contains(word)) return word;
  return f(word);
}

bool _isUpper(String c) => c != c.toLowerCase();

String _case(String src, String lower, {bool wholeUpper = false}) {
  if (!_isUpper(src[0])) return lower;
  if (lower.length == 1 || wholeUpper) return lower.toUpperCase();
  return lower[0].toUpperCase() + lower.substring(1);
}

const _cyr = {
  'a': 'а',
  'b': 'б',
  'd': 'д',
  'e': 'е',
  'f': 'ф',
  'g': 'г',
  'h': 'ҳ',
  'i': 'и',
  'j': 'ж',
  'k': 'к',
  'l': 'л',
  'm': 'м',
  'n': 'н',
  'o': 'о',
  'p': 'п',
  'q': 'қ',
  'r': 'р',
  's': 'с',
  't': 'т',
  'u': 'у',
  'v': 'в',
  'w': 'в',
  'x': 'х',
  'y': 'й',
  'z': 'з',
  'c': 'с',
};

/// O'zbek lotin yozuvidan kirillga.
String toCyrillic(String s) => _mapWords(s, _wordToCyrillic);

String _wordToCyrillic(String w) {
  final out = StringBuffer();
  final upperWord = w.length > 1 && w == w.toUpperCase();
  var i = 0;
  String at(int k) => k < w.length ? w[k].toLowerCase() : '';
  bool apo(int k) => k < w.length && _apostrophes.contains(w[k]);
  while (i < w.length) {
    final c = w[i];
    final l = c.toLowerCase();
    final prevVowel = i > 0 && _vowels.contains(w[i - 1]);
    if ((l == 'o' || l == 'g') && apo(i + 1)) {
      out.write(_case(c, l == 'o' ? 'ў' : 'ғ'));
      i += 2;
      continue;
    }
    if (l == 's' && at(i + 1) == 'h') {
      out.write(_case(c, 'ш'));
      i += 2;
      continue;
    }
    if (l == 'c' && at(i + 1) == 'h') {
      out.write(_case(c, 'ч'));
      i += 2;
      continue;
    }
    if (l == 'y' && !apo(i + 2)) {
      final n = at(i + 1);
      final m = switch (n) {
        'o' => 'ё',
        'u' => 'ю',
        'a' => 'я',
        'e' => 'е',
        _ => null,
      };
      if (m != null) {
        out.write(_case(c, m, wholeUpper: upperWord));
        i += 2;
        continue;
      }
    }
    if (l == 'e') {
      out.write(_case(c, i == 0 || prevVowel ? 'э' : 'е'));
      i++;
      continue;
    }
    if (_apostrophes.contains(c)) {
      // Tutuq belgisi: unlidan keyin — ъ, aks holda tushib qoladi.
      if (prevVowel) out.write('ъ');
      i++;
      continue;
    }
    final m = _cyr[l];
    out.write(m == null ? c : _case(c, m));
    i++;
  }
  return out.toString();
}

/// "bugun-gi", "keyin-gi", "kun-gi": n va g alohida tovush (ñ emas).
/// "yangi" va "-ingiz" ("kodingiz") esa ñ bilan yoziladi.
bool _suffixGi(String w, int i) {
  final lw = w.toLowerCase();
  if (lw.startsWith('yang')) return false;
  if (i + 2 >= lw.length || lw[i + 2] != 'i') return false;
  return i + 3 >= lw.length || lw[i + 3] != 'z';
}

/// O'zbek lotin yozuvidan yangi lotin alifbosiga (o‘ → ó, g‘ → ǵ,
/// sh → ş, ch → ç, ng → ñ).
String toNewLatin(String s) => _mapWords(s, _wordToNewLatin);

String _wordToNewLatin(String w) {
  final out = StringBuffer();
  var i = 0;
  String at(int k) => k < w.length ? w[k].toLowerCase() : '';
  bool apo(int k) => k < w.length && _apostrophes.contains(w[k]);
  while (i < w.length) {
    final c = w[i];
    final l = c.toLowerCase();
    if ((l == 'o' || l == 'g') && apo(i + 1)) {
      out.write(_case(c, l == 'o' ? 'ó' : 'ǵ'));
      i += 2;
      continue;
    }
    if (l == 's' && at(i + 1) == 'h') {
      out.write(_case(c, 'ş'));
      i += 2;
      continue;
    }
    if (l == 'c' && at(i + 1) == 'h') {
      out.write(_case(c, 'ç'));
      i += 2;
      continue;
    }
    if (l == 'n' && at(i + 1) == 'g' && !apo(i + 2) && !_suffixGi(w, i)) {
      out.write(_case(c, 'ñ'));
      i += 2;
      continue;
    }
    if (_apostrophes.contains(c)) {
      out.write('’');
      i++;
      continue;
    }
    out.write(c);
    i++;
  }
  return out.toString();
}
