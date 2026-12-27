// Farzand qo'shish: farzand telefonidagi soatlik kod kiritiladi.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/theme.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/child_avatar.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/h_sheet.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/core/widgets/soft_background.dart';
import 'package:hushyor/features/children/data/children_api.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:hushyor/features/link/link_api.dart';

/// "Farzand qo'shish": farzand telefonidagi kod, yili va avatari (ism
/// telefon egasining Telegram ismidan olinadi). Tugagach ro'yxat
/// yangilanadi.
Future<void> startAddChild(BuildContext context) async {
  final api = LinkApi(context.read<ApiClient>());
  final cubit = context.read<DashboardCubit>();
  await Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute<void>(builder: (_) => _AddChildPage(api: api)));
  await cubit.load();
}

/// Mavjud farzandga telefon ulash: uning telefonidagi kod kiritiladi.
Future<void> startPairing(
  BuildContext context, {
  required String childId,
  required String childName,
}) async {
  final api = LinkApi(context.read<ApiClient>());
  final cubit = context.read<DashboardCubit>();
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          _EnterCodePage(api: api, childId: childId, childName: childName),
    ),
  );
  await cubit.load();
}

class _Scaffold extends StatelessWidget {
  const _Scaffold({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlay,
      child: Scaffold(
        body: SoftBackground(
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    0,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(CupertinoIcons.back, size: 26),
                      ),
                      Expanded(
                        child: Text(
                          title,
                          style: AppTypography.h3.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddChildPage extends StatefulWidget {
  const _AddChildPage({required this.api});

  final LinkApi api;

  @override
  State<_AddChildPage> createState() => _AddChildPageState();
}

class _AddChildPageState extends State<_AddChildPage> {
  final _code = TextEditingController();
  final int _thisYear = DateTime.now().year;
  late int _year = _thisYear - 10;
  bool _girl = false;
  String _avatar = boyAvatars.first;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _setGirl(bool girl) {
    if (girl == _girl) return;
    setState(() {
      _girl = girl;
      _avatar = (girl ? girlAvatars : boyAvatars).first;
    });
  }

  Future<void> _pickYear() async {
    final years = [for (var y = _thisYear - 2; y >= 2000; y--) y];
    var picked = _year;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tug‘ilgan yili'.tr,
                textAlign: TextAlign.center,
                style: AppTypography.h3,
              ),
              SizedBox(
                height: 200,
                child: CupertinoPicker(
                  itemExtent: 44,
                  scrollController: FixedExtentScrollController(
                    initialItem: years.indexOf(_year),
                  ),
                  onSelectedItemChanged: (i) => picked = years[i],
                  children: [
                    for (final y in years)
                      Center(
                        child: Text(
                          trf('{0}  ·  {1} yosh', [y, _thisYear - y]),
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              HButton(
                label: 'Tayyor'.tr,
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok ?? false) setState(() => _year = picked);
  }

  Future<void> _submit() async {
    final code = _code.text;
    if (code.length != linkCodeLength) {
      setState(
        () => _error = 'Farzand telefonidagi 6 belgili kodni kiriting'.tr,
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final child = await widget.api.link(
        code: code,
        birthYear: _year,
        avatar: _avatar,
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => _LinkedPage(
            childName: child.name.isEmpty ? 'Farzandingiz'.tr : child.name,
          ),
        ),
      );
    } on ApiError catch (e) {
      setState(() {
        _busy = false;
        _error = linkErrorText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    TextStyle label() => AppTypography.body.copyWith(
      color: AppColors.slate,
      fontWeight: FontWeight.w600,
    );
    final avatars = _girl ? girlAvatars : boyAvatars;
    return _Scaffold(
      title: 'Farzand qo‘shish'.tr,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: [
          Text(
            'Farzandingiz telefonidagi ulanish kodini kiriting'.tr,
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.md),
          _CodeField(controller: _code, onSubmitted: (_) => _submit()),
          const SizedBox(height: AppSpacing.md),
          const _WhereIsCode(),
          const SizedBox(height: AppSpacing.xl),
          Text('Tug‘ilgan yili'.tr, style: label()),
          const SizedBox(height: AppSpacing.sm),
          _YearField(year: _year, age: _thisYear - _year, onTap: _pickYear),
          const SizedBox(height: AppSpacing.xl),
          Text('Farzand turini tanlang'.tr, style: label()),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _KindOption(
                  icon: Icons.male_rounded,
                  label: 'O‘g‘il'.tr,
                  color: AppColors.brandBlue,
                  selected: !_girl,
                  onTap: () => _setGirl(false),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _KindOption(
                  icon: Icons.female_rounded,
                  label: 'Qiz'.tr,
                  color: const Color(0xFFE8457E),
                  selected: _girl,
                  onTap: () => _setGirl(true),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Belgi rangini tanlang'.tr, style: label()),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 84,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: avatars.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, i) => _AvatarChoice(
                avatar: avatars[i],
                selected: avatars[i] == _avatar,
                onTap: () => setState(() => _avatar = avatars[i]),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(color: AppColors.crimson),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          HButton(
            label: 'Ulash'.tr,
            icon: CupertinoIcons.link,
            loading: _busy,
            onPressed: _busy ? null : _submit,
          ),
        ],
      ),
    );
  }
}

/// Tug'ilgan yil: bosilganda g'ildirakli tanlagich ochiladi.
class _YearField extends StatelessWidget {
  const _YearField({
    required this.year,
    required this.age,
    required this.onTap,
  });

  final int year;
  final int age;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md + 2,
      ),
      child: Row(
        children: [
          Icon(CupertinoIcons.calendar, color: AppColors.slate),
          const SizedBox(width: AppSpacing.md),
          Text(
            '$year',
            style: AppTypography.h3.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            trf('· {0} yosh', [age]),
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          const Spacer(),
          Icon(CupertinoIcons.chevron_down, size: 18, color: AppColors.slate),
        ],
      ),
    );
  }
}

class _KindOption extends StatelessWidget {
  const _KindOption({
    required this.icon,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.brandBlue : AppColors.hairline,
            width: selected ? 2 : 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.1),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                label,
                style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            AnimatedOpacity(
              opacity: selected ? 1 : 0,
              duration: const Duration(milliseconds: 150),
              child: Icon(
                CupertinoIcons.checkmark_alt_circle_fill,
                color: AppColors.brandBlue,
                size: 24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarChoice extends StatelessWidget {
  const _AvatarChoice({
    required this.avatar,
    required this.selected,
    required this.onTap,
  });

  final String avatar;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: 'Avatar'.tr,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppColors.brandBlue : Colors.transparent,
                width: 2.5,
              ),
            ),
            child: ChildAvatar(avatar: avatar, name: '', size: 72),
          ),
          if (selected)
            Positioned(
              right: 0,
              bottom: 2,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(1.5),
                child: Icon(
                  CupertinoIcons.checkmark_alt_circle_fill,
                  color: AppColors.brandBlue,
                  size: 24,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Ulanish kodi: 6 ta katak. Ostida yashirin maydon klaviaturadan oladi;
/// yonidagi tugma nusxalangan kodni qo'yadi.
class _CodeField extends StatefulWidget {
  const _CodeField({required this.controller, this.onSubmitted});

  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;

  @override
  State<_CodeField> createState() => _CodeFieldState();
}

class _CodeFieldState extends State<_CodeField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _focus.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _focus.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    final value = LinkCodeFormatter().formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(text: text),
    );
    widget.controller.value = value.copyWith(
      selection: TextSelection.collapsed(offset: value.text.length),
    );
    if (value.text.isEmpty && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Nusxalangan kod topilmadi'.tr)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.controller.text;
    final focused = _focus.hasFocus;
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: _focus.requestFocus,
            child: Stack(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: focused ? AppColors.brandBlue : AppColors.hairline,
                      width: focused ? 2 : 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < linkCodeLength; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          child: _CodeBox(
                            char: i < code.length ? code[i] : null,
                            active:
                                focused &&
                                (i == code.length ||
                                    (code.length == linkCodeLength &&
                                        i == linkCodeLength - 1)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Ko'rinmas maydon: klaviatura va kiritish shu orqali.
                Positioned.fill(
                  child: Opacity(
                    opacity: 0,
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      autofocus: true,
                      showCursor: false,
                      enableInteractiveSelection: false,
                      textCapitalization: TextCapitalization.characters,
                      keyboardType: TextInputType.visiblePassword,
                      autocorrect: false,
                      enableSuggestions: false,
                      inputFormatters: [LinkCodeFormatter()],
                      onSubmitted: widget.onSubmitted,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        counterText: '',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Pressable(
          onTap: _paste,
          semanticLabel: 'Nusxalangan kodni qo‘yish'.tr,
          child: Container(
            width: 56,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.periwinkle,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              CupertinoIcons.doc_on_clipboard,
              color: AppColors.brandBlue,
              size: 26,
            ),
          ),
        ),
      ],
    );
  }
}

class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.char, required this.active});

  final String? char;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 0.86,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? AppColors.brandBlue : AppColors.hairline,
            width: active ? 1.8 : 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F1E3A8A),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          char ?? '',
          style: AppTypography.h2.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class _WhereIsCode extends StatelessWidget {
  const _WhereIsCode();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.periwinkle.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            CupertinoIcons.info_circle,
            color: AppColors.brandBlue,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Text(
              'Kod Hushyor ilovasida: Sozlamalar → “Bu telefon” bo‘limida '
                      'ko‘rsatiladi. Kod har soatda yangilanadi.'
                  .tr,
              style: AppTypography.bodySmall.copyWith(color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mavjud farzandga telefon ulash: faqat kod kiritiladi.
class _EnterCodePage extends StatefulWidget {
  const _EnterCodePage({
    required this.api,
    required this.childId,
    required this.childName,
  });

  final LinkApi api;
  final String childId;
  final String childName;

  @override
  State<_EnterCodePage> createState() => _EnterCodePageState();
}

class _EnterCodePageState extends State<_EnterCodePage> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_code.text.length != linkCodeLength) {
      setState(() => _error = '6 belgili kodni kiriting'.tr);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.link(code: _code.text, childId: widget.childId);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => _LinkedPage(childName: widget.childName),
        ),
      );
    } on ApiError catch (e) {
      setState(() {
        _busy = false;
        _error = linkErrorText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _Scaffold(
      title: trf('{0} telefonini ulash', [widget.childName]),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text(
                  trf('{0} telefonidagi kod', [widget.childName]),
                  style: AppTypography.caption.copyWith(fontSize: 14),
                ),
                const SizedBox(height: AppSpacing.sm),
                _CodeField(controller: _code, onSubmitted: (_) => _submit()),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.crimson,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                const _CodeGuide(),
                const SizedBox(height: AppSpacing.md),
                const _WhatYouSee(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: HButton(
              label: 'Ulash'.tr,
              icon: CupertinoIcons.link,
              loading: _busy,
              onPressed: _busy ? null : _submit,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kod qayerda turishi: farzand telefonida uch qadam.
class _CodeGuide extends StatelessWidget {
  const _CodeGuide();

  @override
  Widget build(BuildContext context) => _RowsCard(
    title: 'Kodni qanday topish mumkin'.tr,
    rows: [
      (
        CupertinoIcons.device_phone_portrait,
        'Farzand telefonida Hushyor’ni oching'.tr,
        'Telegram orqali kirgan bo‘lishi kerak'.tr,
      ),
      (
        CupertinoIcons.gear,
        'Sozlamalar bo‘limiga o‘ting'.tr,
        'Pastki menyuda, o‘ng tomonda'.tr,
      ),
      (
        CupertinoIcons.number,
        'Ulanish kodini ko‘chiring'.tr,
        '6 belgi, har soatda yangilanadi'.tr,
      ),
    ],
  );
}

class _WhatYouSee extends StatelessWidget {
  const _WhatYouSee();

  @override
  Widget build(BuildContext context) => _RowsCard(
    title: 'Ulangandan keyin'.tr,
    rows: [
      (
        CupertinoIcons.chart_bar,
        'Ekran vaqti va ilovalar'.tr,
        'Soatlar va turlar bo‘yicha'.tr,
      ),
      (
        CupertinoIcons.hourglass,
        'Limit va kun tartibi'.tr,
        'Uyqu, dars va oila vaqti'.tr,
      ),
      (
        CupertinoIcons.location_solid,
        'Joylashuv'.tr,
        'Farzand telefonida ruxsat berilsa'.tr,
      ),
    ],
  );
}

/// Telefon ulangach farzand telefonida beriladigan ruxsatlar.
class _NextSteps extends StatelessWidget {
  const _NextSteps();

  @override
  Widget build(BuildContext context) => _RowsCard(
    title: 'Farzand telefonidagi ruxsatlar'.tr,
    rows: [
      (
        CupertinoIcons.chart_bar,
        'Foydalanish ma’lumotlari'.tr,
        'Ilovalar va ekran vaqti ko‘rinadi'.tr,
      ),
      (
        CupertinoIcons.checkmark_shield,
        'Hushyor himoyasi'.tr,
        'Bloklash va limitlar ishlaydi'.tr,
      ),
      (
        CupertinoIcons.location_solid,
        'Joylashuv'.tr,
        'Xaritada qayerdaligi ko‘rinadi'.tr,
      ),
    ],
  );
}

class _RowsCard extends StatelessWidget {
  const _RowsCard({required this.title, required this.rows});

  final String title;
  final List<(IconData, String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppTypography.h3.copyWith(fontSize: 17)),
          for (final (icon, label, text) in rows)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: Row(
                children: [
                  IconBadge(icon: icon, size: 42),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: AppTypography.bodySmall.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(text, style: AppTypography.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LinkedPage extends StatelessWidget {
  const _LinkedPage({required this.childName});

  final String childName;

  @override
  Widget build(BuildContext context) {
    return _Scaffold(
      title: '',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          const SizedBox(height: AppSpacing.lg),
          const Center(
            child: IconBadge(
              icon: CupertinoIcons.checkmark_alt,
              tone: BadgeTone.green,
              size: 72,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Telefon ulandi!'.tr,
            textAlign: TextAlign.center,
            style: AppTypography.h2,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            trf(
              '{0} telefonida “Foydalanish ma’lumotlari”ga ruxsat '
              'berilgach, ilovalar va ekran vaqti bir necha daqiqada shu '
              'yerda ko‘rinadi.',
              [childName],
            ),
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.xxl),
          const _NextSteps(),
          const SizedBox(height: AppSpacing.xxl),
          HButton(
            label: 'Tayyor'.tr,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// Farzand ilovasi qayerdan olinishi va qanday ulanishi haqida yo'riqnoma.
Future<void> showKidsAppHelp(BuildContext context) => showHSheet(
  context,
  icon: CupertinoIcons.device_phone_portrait,
  title: 'Farzand telefonini qanday ulash?'.tr,
  text:
      'Farzandingiz telefoniga ham shu Hushyor ilovasini o‘rnating va '
              'Telegram orqali kiring. Uning Sozlamalarida “Ulanish kodingiz” '
              'turadi: 6 belgi, har soatda yangilanadi. Shu kodni bu yerda, '
              '“Farzand qo‘shish”da kiritsangiz, telefon ulanadi.'
          .tr,
  actionLabel: 'Tushunarli'.tr,
  actionVariant: HButtonVariant.secondary,
);

/// Farzandning ulangan telefonlari, ulash kodi va uzish.
Future<void> openChildDevices(
  BuildContext context, {
  required String childId,
  required String childName,
}) async {
  final api = ChildrenApi(context.read<ApiClient>());
  final cubit = context.read<DashboardCubit>();
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          _ChildDevicesPage(api: api, childId: childId, childName: childName),
    ),
  );
  await cubit.load();
}

class _ChildDevicesPage extends StatefulWidget {
  const _ChildDevicesPage({
    required this.api,
    required this.childId,
    required this.childName,
  });

  final ChildrenApi api;
  final String childId;
  final String childName;

  @override
  State<_ChildDevicesPage> createState() => _ChildDevicesPageState();
}

class _ChildDevicesPageState extends State<_ChildDevicesPage> {
  List<ChildDevice>? _devices;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final list = await widget.api.devices(widget.childId);
      if (mounted) {
        setState(() {
          _devices = list;
          _failed = false;
        });
      }
    } on ApiError {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _pair() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _EnterCodePage(
          api: LinkApi(context.read<ApiClient>()),
          childId: widget.childId,
          childName: widget.childName,
        ),
      ),
    );
    await _load();
  }

  Future<void> _unlink(ChildDevice d) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showHSheet(
      context,
      icon: CupertinoIcons.link,
      tone: BadgeTone.crimson,
      title: trf('{0} uzilsinmi?', [d.title]),
      text:
          'Bu telefondan ma’lumot kelishi to‘xtaydi. Qayta ulash uchun '
                  'telefondagi yangi kod kerak bo‘ladi.'
              .tr,
      actionLabel: 'Uzish'.tr,
      actionVariant: HButtonVariant.danger,
      cancelLabel: 'Bekor qilish'.tr,
    );
    if (!ok) return;
    final last = (_devices ?? const []).length <= 1;
    try {
      await widget.api.unlink(widget.childId, d.id);
      // Oxirgi telefon uzilsa, farzand ham ro'yxatdan olib tashlanadi.
      if (last) {
        if (mounted) Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(
            content: Text(trf('{0} ro‘yxatdan olindi', [widget.childName])),
          ),
        );
        return;
      }
      await _load();
    } on ApiError {
      messenger.showSnackBar(
        SnackBar(content: Text('Uzib bo‘lmadi. Internetni tekshiring.'.tr)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final devices = _devices;
    return _Scaffold(
      title: widget.childName,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            Text(
              'Ulangan qurilmalar'.tr,
              style: AppTypography.caption.copyWith(fontSize: 14),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (devices == null && !_failed)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xxl),
                child: CupertinoActivityIndicator(radius: 12),
              )
            else if (devices == null)
              BentoCard(
                onTap: _load,
                child: Text(
                  'Yuklab bo‘lmadi. Qayta urinish uchun bosing.'.tr,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.slate,
                  ),
                ),
              )
            else if (devices.isEmpty)
              BentoCard(
                child: Row(
                  children: [
                    const IconBadge(
                      icon: CupertinoIcons.device_phone_portrait,
                      tone: BadgeTone.orange,
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Text(
                        'Hali telefon ulanmagan. Farzand telefonidagi '
                                'kodni kiritib ulang.'
                            .tr,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.slate,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final d in devices)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: _DeviceCard(device: d, onUnlink: () => _unlink(d)),
                ),
            const SizedBox(height: AppSpacing.xl),
            HButton(
              label: devices?.isEmpty ?? true
                  ? 'Telefonni ulash'.tr
                  : 'Yana telefon ulash'.tr,
              icon: CupertinoIcons.link,
              onPressed: _pair,
            ),
            const SizedBox(height: AppSpacing.md),
            HButton(
              label: 'Kod qayerda?'.tr,
              variant: HButtonVariant.text,
              onPressed: () => showKidsAppHelp(context),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (devices?.isEmpty ?? true)
              const _CodeGuide()
            else
              const _NextSteps(),
          ],
        ),
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.device, required this.onUnlink});

  final ChildDevice device;
  final VoidCallback onUnlink;

  static String _ago(DateTime? t) {
    if (t == null) return 'Hali aloqa bo‘lmagan'.tr;
    final m = DateTime.now().difference(t).inMinutes;
    if (m <= 1) return 'Onlayn'.tr;
    if (m < 60) return trf('{0} daq oldin', [m]);
    if (m < 1440) return trf('{0} soat oldin', [m ~/ 60]);
    return trf('{0} kun oldin', [m ~/ 1440]);
  }

  static String _date(DateTime t) =>
      '${t.day.toString().padLeft(2, '0')}.'
      '${t.month.toString().padLeft(2, '0')}.${t.year}';

  /// Android SDK → versiya (taxminiy, ko'rsatish uchun).
  @override
  Widget build(BuildContext context) {
    final d = device;
    final online =
        d.lastSeenAt != null &&
        DateTime.now().difference(d.lastSeenAt!).inMinutes <= 1;
    final facts = <(IconData, String)>[
      (CupertinoIcons.clock, _ago(d.lastSeenAt)),
      if (d.batteryLevel != null && d.batteryLevel! >= 0)
        (
          d.isCharging ?? false
              ? CupertinoIcons.battery_charging
              : CupertinoIcons.battery_full,
          '${d.batteryLevel}%',
        ),
      if (androidVersionName(d.osVersion) case final v?)
        (CupertinoIcons.info, v),
      (CupertinoIcons.link, trf('Ulangan: {0}', [_date(d.pairedAt)])),
    ];
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBadge(icon: CupertinoIcons.device_phone_portrait),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.title,
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: online ? AppColors.green : AppColors.muted,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          online ? 'Onlayn'.tr : 'Oflayn'.tr,
                          style: AppTypography.caption.copyWith(
                            color: online ? AppColors.green : AppColors.slate,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Uzish'.tr,
                onPressed: onUnlink,
                icon: Icon(
                  CupertinoIcons.xmark_circle,
                  color: AppColors.crimson,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (icon, text) in facts)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 15, color: AppColors.slate),
                    const SizedBox(width: 4),
                    Text(
                      text,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.slate,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (d.usagePermission == false) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.crimsonSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Telefonda “Foydalanish ma’lumotlari” ruxsati o‘chiq — '
                        'ekran vaqti kelmayapti.'
                    .tr,
                style: AppTypography.caption.copyWith(color: AppColors.crimson),
              ),
            ),
          ],
          if (d.accessibility == false) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.crimsonSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Telefonda “Hushyor himoyasi” o‘chiq — bloklash va limitlar '
                        'ishlamaydi. Farzand telefonida Hushyor bosh '
                        'sahifasidagi “Yoqish” tugmasini bosing.'
                    .tr,
                style: AppTypography.caption.copyWith(color: AppColors.crimson),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
