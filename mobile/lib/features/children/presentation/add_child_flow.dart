// Farzand qo'shish: farzand telefonidagi soatlik kod kiritiladi.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:hushyor/core/network/api_client.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/h_sheet.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/core/widgets/soft_background.dart';
import 'package:hushyor/features/children/data/children_api.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:hushyor/features/link/link_api.dart';

/// "Farzand qo'shish": farzand telefonidagi kod + ismi. Tugagach ro'yxat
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
      value: SystemUiOverlayStyle.dark,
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
  final _name = TextEditingController();
  final _code = TextEditingController();
  final int _thisYear = DateTime.now().year;
  late int _year = _thisYear - 10;
  String _avatar = 'boy_1';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final code = _code.text;
    if (code.length != linkCodeLength) {
      setState(() => _error = 'Farzand telefonidagi 6 belgili kodni kiriting');
      return;
    }
    if (name.isEmpty) {
      setState(() => _error = 'Ismini kiriting');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.link(
        code: code,
        name: name,
        birthYear: _year,
        avatar: _avatar,
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => _LinkedPage(childName: name)),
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
      title: 'Farzand qo‘shish',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          Text(
            'Farzand telefonidagi kod',
            style: AppTypography.caption.copyWith(fontSize: 14),
          ),
          const SizedBox(height: AppSpacing.sm),
          _CodeField(controller: _code),
          const SizedBox(height: AppSpacing.sm),
          const _WhereIsCode(),
          const SizedBox(height: AppSpacing.xl),
          Text('Ismi', style: AppTypography.caption.copyWith(fontSize: 14)),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            maxLength: 64,
            style: AppTypography.body,
            decoration: InputDecoration(
              hintText: 'Masalan, Ali',
              counterText: '',
              filled: true,
              fillColor: AppColors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: AppColors.hairline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: AppColors.hairline),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Tug‘ilgan yili',
            style: AppTypography.caption.copyWith(fontSize: 14),
          ),
          const SizedBox(height: AppSpacing.sm),
          BentoCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xs,
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _year,
                isExpanded: true,
                style: AppTypography.body.copyWith(color: AppColors.ink),
                items: [
                  for (var y = _thisYear - 2; y >= 2000; y--)
                    DropdownMenuItem(value: y, child: Text('$y')),
                ],
                onChanged: (y) => setState(() => _year = y ?? _year),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Kim?', style: AppTypography.caption.copyWith(fontSize: 14)),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final (i, (value, label, tone)) in [
                ('boy_1', 'O‘g‘il', BadgeTone.blue),
                ('girl_1', 'Qiz', BadgeTone.violet),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Pressable(
                    onTap: () => setState(() => _avatar = value),
                    selected: _avatar == value,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: _avatar == value
                              ? AppColors.brandBlue
                              : AppColors.hairline,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          PersonAvatar(
                            name: _name.text.isEmpty ? label : _name.text,
                            tone: tone,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(label, style: AppTypography.bodySmall),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(color: AppColors.crimson),
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
          HButton(
            label: 'Ulash',
            icon: CupertinoIcons.link,
            loading: _busy,
            onPressed: _busy ? null : _submit,
          ),
        ],
      ),
    );
  }
}

class _CodeField extends StatelessWidget {
  const _CodeField({required this.controller, this.onSubmitted});

  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: true,
      textAlign: TextAlign.center,
      textCapitalization: TextCapitalization.characters,
      keyboardType: TextInputType.visiblePassword,
      autocorrect: false,
      enableSuggestions: false,
      inputFormatters: [LinkCodeFormatter()],
      onSubmitted: onSubmitted,
      style: AppTypography.h1.copyWith(
        letterSpacing: 10,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        hintText: 'AB3K7P',
        hintStyle: AppTypography.h1.copyWith(
          letterSpacing: 10,
          color: AppColors.hairline,
        ),
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.hairline),
        ),
      ),
    );
  }
}

class _WhereIsCode extends StatelessWidget {
  const _WhereIsCode();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Farzandingiz telefonida Hushyor ilovasini oching: Sozlamalar → '
      '“Ulanish kodingiz”. Kod har soatda yangilanadi.',
      style: AppTypography.caption.copyWith(color: AppColors.slate),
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
      setState(() => _error = '6 belgili kodni kiriting');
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
      title: '${widget.childName} telefonini ulash',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          Text(
            '${widget.childName} telefonidagi kod',
            style: AppTypography.caption.copyWith(fontSize: 14),
          ),
          const SizedBox(height: AppSpacing.sm),
          _CodeField(controller: _code, onSubmitted: (_) => _submit()),
          const SizedBox(height: AppSpacing.sm),
          const _WhereIsCode(),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(color: AppColors.crimson),
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
          HButton(
            label: 'Ulash',
            icon: CupertinoIcons.link,
            loading: _busy,
            onPressed: _busy ? null : _submit,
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
          const SizedBox(height: 60),
          const Center(
            child: IconBadge(
              icon: CupertinoIcons.checkmark_alt,
              tone: BadgeTone.green,
              size: 88,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const Text(
            'Telefon ulandi!',
            textAlign: TextAlign.center,
            style: AppTypography.h2,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '$childName telefonida “Foydalanish ma’lumotlari”ga ruxsat '
            'berilgach, ilovalar va ekran vaqti bir necha daqiqada shu '
            'yerda ko‘rinadi.',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.xxl),
          HButton(
            label: 'Tayyor',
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
  title: 'Farzand telefonini qanday ulash?',
  text:
      'Farzandingiz telefoniga ham shu Hushyor ilovasini o‘rnating va '
      'Telegram orqali kiring. Uning Sozlamalarida “Ulanish kodingiz” '
      'turadi: 6 belgi, har soatda yangilanadi. Shu kodni bu yerda, '
      '“Farzand qo‘shish”da kiritsangiz, telefon ulanadi.',
  actionLabel: 'Tushunarli',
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
      title: '${d.title} uzilsinmi?',
      text:
          'Bu telefondan ma’lumot kelishi to‘xtaydi. Qayta ulash uchun '
          'telefondagi yangi kod kerak bo‘ladi.',
      actionLabel: 'Uzish',
      actionVariant: HButtonVariant.danger,
      cancelLabel: 'Bekor qilish',
    );
    if (!ok) return;
    try {
      await widget.api.unlink(widget.childId, d.id);
      await _load();
    } on ApiError {
      messenger.showSnackBar(
        const SnackBar(content: Text('Uzib bo‘lmadi. Internetni tekshiring.')),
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
              'Ulangan qurilmalar',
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
                  'Yuklab bo‘lmadi. Qayta urinish uchun bosing.',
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
                        'kodni kiritib ulang.',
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
                  ? 'Telefonni ulash'
                  : 'Yana telefon ulash',
              icon: CupertinoIcons.link,
              onPressed: _pair,
            ),
            const SizedBox(height: AppSpacing.md),
            HButton(
              label: 'Kod qayerda?',
              variant: HButtonVariant.text,
              onPressed: () => showKidsAppHelp(context),
            ),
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
    if (t == null) return 'Hali aloqa bo‘lmagan';
    final m = DateTime.now().difference(t).inMinutes;
    if (m <= 1) return 'Onlayn';
    if (m < 60) return '$m daq oldin';
    if (m < 1440) return '${m ~/ 60} soat oldin';
    return '${m ~/ 1440} kun oldin';
  }

  static String _date(DateTime t) =>
      '${t.day.toString().padLeft(2, '0')}.'
      '${t.month.toString().padLeft(2, '0')}.${t.year}';

  /// Android SDK → versiya (taxminiy, ko'rsatish uchun).
  static String? _android(int? sdk) => switch (sdk) {
    null => null,
    >= 36 => 'Android 16',
    35 => 'Android 15',
    34 => 'Android 14',
    33 => 'Android 13',
    32 || 31 => 'Android 12',
    30 => 'Android 11',
    29 => 'Android 10',
    _ => 'Android (SDK $sdk)',
  };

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
      if (_android(d.osVersion) case final v?) (CupertinoIcons.info, v),
      (CupertinoIcons.link, 'Ulangan: ${_date(d.pairedAt)}'),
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
                          online ? 'Onlayn' : 'Oflayn',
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
                tooltip: 'Uzish',
                onPressed: onUnlink,
                icon: const Icon(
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
                'ekran vaqti kelmayapti.',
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
                'ishlamaydi. Farzand telefonida Hushyor bosh sahifasidagi '
                '“Yoqish” tugmasini bosing.',
                style: AppTypography.caption.copyWith(color: AppColors.crimson),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
