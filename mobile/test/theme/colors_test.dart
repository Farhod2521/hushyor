// AppColors tokentlari mavjudligi va qiymatlari (HUSHYOR.md §13.1).
import 'package:flutter_test/flutter_test.dart';
import 'package:hushyor/core/theme/colors.dart';

void main() {
  test('rang tokentlari spetsifikatsiyadagi qiymatlarga teng', () {
    expect(AppColors.pearl.toARGB32(), 0xFFF5F4F0);
    expect(AppColors.ink.toARGB32(), 0xFF0F1222);
    expect(AppColors.cobalt.toARGB32(), 0xFF3355FF);
    expect(AppColors.cobaltDeep.toARGB32(), 0xFF1F36C7);
    expect(AppColors.lavender.toARGB32(), 0xFFE6E3FF);
    expect(AppColors.coral.toARGB32(), 0xFFFF7A5C);
    expect(AppColors.coralSoft.toARGB32(), 0xFFFFE4DC);
    expect(AppColors.mint.toARGB32(), 0xFFCFF3E3);
    expect(AppColors.crimson.toARGB32(), 0xFFE11D48);
    expect(AppColors.muted.toARGB32(), 0xFF6B6E80);
    expect(AppColors.border.toARGB32(), 0xFFECE9E2);
  });

  test('crimson faqat bloklash uchun — boshqa ranglardan farqli', () {
    expect(AppColors.crimson, isNot(AppColors.cobalt));
    expect(AppColors.crimson, isNot(AppColors.coral));
  });
}
