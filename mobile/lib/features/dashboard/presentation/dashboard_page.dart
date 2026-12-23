// Ota-ona bosh sahifasi (HUSHYOR.md §13.7.8, §3.1.4).
//
// Tepada — shu telefonning o'zi: bugungi ekran vaqti va eng ko'p ishlatilgan
// ilovalar. Pastda — farzandlar ro'yxati, har birining bugungi vaqti.
// Farzand bosilsa, uning batafsil sahifasi (ChildDetailPage) ochiladi.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hushyor/core/guard/guard.dart';
import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/shadows.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/child_avatar.dart';
import 'package:hushyor/core/widgets/floating_nav_bar.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/h_sheet.dart';
import 'package:hushyor/core/widgets/home_top_bar.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/core/widgets/soft_background.dart';
import 'package:hushyor/core/widgets/stat_ring.dart';
import 'package:hushyor/features/apps/domain/app_rule.dart';
import 'package:hushyor/features/apps/presentation/apps_cubit.dart';
import 'package:hushyor/features/apps/presentation/apps_page.dart';
import 'package:hushyor/features/apps/presentation/apps_tab.dart';
import 'package:hushyor/features/children/presentation/add_child_flow.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/app_icon.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/icon_accent.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    required this.parentName,
    required this.onOpenSettings,
    required this.onOpenApps,
    super.key,
  });

  final String? parentName;
  final VoidCallback onOpenSettings;

  /// Pastki menyudagi "Ilovalar" bo'limini ochadi.
  final VoidCallback onOpenApps;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with WidgetsBindingObserver {
  static const _guard = Guard();

  /// Shu telefonning bugungi ishlatilishi; null — hali yuklanmagan.
  TodaySummary? _me;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadMe());
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _loadMe());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_loadMe());
  }

  Future<void> _loadMe() async {
    TodaySummary today;
    try {
      today = await _guard.todaySummary();
    } on MissingPluginException {
      today = const TodaySummary(totalSeconds: 0, apps: []);
    } on PlatformException {
      today = const TodaySummary(totalSeconds: 0, apps: []);
    }
    if (mounted) setState(() => _me = today);
  }

  Future<void> _refresh() async {
    await Future.wait([context.read<DashboardCubit>().load(), _loadMe()]);
  }

  void _openChild(ChildProfile c) {
    final cubit = context.read<DashboardCubit>();
    // Yangi sahifa ildiz navigatorda ochiladi: kerakli provider'lar uzatiladi.
    final appsRepo = context.read<AppsRepository>();
    unawaited(cubit.selectChild(c.id));
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RepositoryProvider.value(
            value: appsRepo,
            child: BlocProvider.value(
              value: cubit,
              child: ChildDetailPage(
                childId: c.id,
                onOpenApps: widget.onOpenApps,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openMyApps() {
    final me = _me;
    if (me == null) return;
    if (!me.usageAccess) {
      unawaited(_guard.openUsageAccessSettings());
      return;
    }
    unawaited(
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => _MyAppsPage(today: me))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final first = widget.parentName?.trim().split(' ').first;
    final alerts = context.select<DashboardCubit, int>((c) {
      final s = c.state;
      return s is DashboardLoaded
          ? s.summaries.values.fold(0, (n, x) => n + x.newAlerts)
          : 0;
    });
    return RefreshIndicator(
      color: AppColors.brandBlue,
      backgroundColor: AppColors.white,
      edgeOffset: MediaQuery.viewPaddingOf(context).top,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          MediaQuery.viewPaddingOf(context).top + AppSpacing.sm,
          AppSpacing.lg,
          FloatingNavBar.clearance(context),
        ),
        children: [
          Reveal(
            child: HomeTopBar(
              name: widget.parentName,
              alerts: alerts,
              onBell: () => showSoonSheet(
                context,
                icon: CupertinoIcons.bell_fill,
                tone: BadgeTone.orange,
                title: 'Signallar'.tr,
                text:
                    'Xavfli sayt, yangi ilova yoki vaqt so‘rovi bo‘lsa, '
                            'darhol bilib olasiz.'
                        .tr,
              ),
              onAvatar: widget.onOpenSettings,
            ),
          ),
          Reveal(order: 1, child: _Hero(name: first)),
          Reveal(
            order: 2,
            // Farzandlarning bugungi umumiy holati (ota-ona telefonining
            // o'zi emas).
            child: BlocBuilder<DashboardCubit, DashboardState>(
              builder: (context, state) {
                if (state is! DashboardLoaded) {
                  return _TodayPanel(
                    minutes: state is DashboardLoading ? null : 0,
                    limit: null,
                    apps: const [],
                    onOpenApps: _openMyApps,
                  );
                }
                final sums = [
                  for (final c in state.children)
                    if (state.summaries[c.id] case final s?)
                      if (s.paired) s,
                ];
                final byApp = <String, AppUsage>{};
                for (final s in sums) {
                  for (final a in s.topApps) {
                    final key = a.packageName ?? a.name;
                    final prev = byApp[key];
                    byApp[key] = AppUsage(
                      name: a.name,
                      minutes: (prev?.minutes ?? 0) + a.minutes,
                      packageName: a.packageName,
                      iconBase64: a.iconBase64 ?? prev?.iconBase64,
                    );
                  }
                }
                final apps = byApp.values.where((a) => a.minutes >= 1).toList()
                  ..sort((a, b) => b.minutes.compareTo(a.minutes));
                final limits = [
                  for (final s in sums)
                    if (s.limitMinutes case final l? when l > 0) l,
                ];
                return _TodayPanel(
                  minutes: sums.fold<int>(0, (n, s) => n + s.screenTimeMinutes),
                  limit: limits.length == sums.length && limits.isNotEmpty
                      ? limits.fold<int>(0, (n, l) => n + l)
                      : null,
                  apps: apps,
                  onOpenApps: state.children.isEmpty
                      ? _openMyApps
                      : () => _openChild(state.children.first),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Reveal(
            order: 4,
            child: _ChildrenHeader(onAdd: () => startAddChild(context)),
          ),
          const SizedBox(height: AppSpacing.md),
          BlocBuilder<DashboardCubit, DashboardState>(
            builder: (context, state) => switch (state) {
              DashboardLoading() => const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: CupertinoActivityIndicator(radius: 13),
              ),
              DashboardError() => _InfoCard(
                icon: CupertinoIcons.wifi_slash,
                tone: BadgeTone.orange,
                title: 'Ma’lumot yuklanmadi'.tr,
                text: 'Internet aloqasini tekshirib, qayta urinib ko‘ring.'.tr,
                action: 'Qayta urinish'.tr,
                onAction: context.read<DashboardCubit>().load,
              ),
              DashboardEmpty() => _InfoCard(
                icon: CupertinoIcons.person_badge_plus_fill,
                tone: BadgeTone.blue,
                title: 'Farzandingizni qo‘shing'.tr,
                text:
                    'Farzandingiz telefonidagi kodni kiriting — bugun '
                            'qancha vaqt ishlatgani shu yerda ko‘rinadi.'
                        .tr,
                action: 'Farzand qo‘shish'.tr,
                onAction: () => startAddChild(context),
              ),
              DashboardLoaded() => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, c) in state.children.indexed) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.md),
                    Reveal(
                      order: 5 + i,
                      child: _ChildCard(
                        profile: c,
                        index: i,
                        summary: state.summaries[c.id],
                        onTap: () => _openChild(c),
                      ),
                    ),
                  ],
                ],
              ),
            },
          ),
        ],
      ),
    );
  }
}

/// Oila rasmi va salomlashish.
class _Hero extends StatelessWidget {
  const _Hero({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final n = name;
    return SizedBox(
      height: 168,
      child: Row(
        children: [
          Expanded(
            flex: 13,
            child: Image.asset(
              'assets/images/family.png',
              fit: BoxFit.contain,
              alignment: Alignment.bottomLeft,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 10,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assalomu alaykum,'.tr,
                  style: AppTypography.body.copyWith(color: AppColors.slate),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    n == null || n.isEmpty ? 'Xush kelibsiz!'.tr : '$n!',
                    style: AppTypography.h1.copyWith(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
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

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: background, borderRadius: AppRadii.pill),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: color,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChildrenHeader extends StatelessWidget {
  const _ChildrenHeader({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Farzandlar'.tr,
            style: AppTypography.h2.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        Pressable(
          onTap: onAdd,
          scale: 0.94,
          semanticLabel: 'Farzand qo‘shish'.tr,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.periwinkle,
              borderRadius: AppRadii.pill,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CupertinoIcons.add, size: 18, color: AppColors.brandBlue),
                const SizedBox(width: 4),
                Text(
                  'Qo‘shish'.tr,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.brandBlue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Karta sarlavhasi: ixtiyoriy belgi, matn va ">".
class _Header extends StatelessWidget {
  const _Header({required this.title, this.icon, this.chevron = true});

  final String title;
  final IconData? icon;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final i = icon;
    return Row(
      children: [
        if (i != null) ...[
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.periwinkle,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(i, size: 16, color: AppColors.brandBlue),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.h3.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (chevron)
          Icon(CupertinoIcons.chevron_right, size: 16, color: AppColors.ink),
      ],
    );
  }
}

/// Bosh sahifadagi "Bugungi holat": L shaklidagi karta (chapda o'lchagich,
/// pastda butun kenglikdagi holat qatori), o'ng yuqori o'yiqda alohida
/// "Eng ko'p ishlatilgan" kartasi (2 ta ilova).
class _TodayPanel extends StatelessWidget {
  const _TodayPanel({
    required this.minutes,
    required this.limit,
    required this.apps,
    required this.onOpenApps,
  });

  /// null — hali yuklanmagan.
  final int? minutes;

  /// null — limit qo'yilmagan (cheklanmagan).
  final int? limit;
  final List<AppUsage> apps;
  final VoidCallback onOpenApps;

  @override
  Widget build(BuildContext context) {
    final m = minutes;
    final l = limit == null || limit == 0 ? null : limit;
    const gap = AppSpacing.sm + 2;
    const pad = AppSpacing.md;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final leftW = (w - gap) / 2;
        final gaugeW = math.min<double>(leftW - pad * 2, 190);
        // Yuqori qism balandligi: sarlavha + o'lchagich, ilovalar kartasi
        // ham shu balandlikda.
        final topH = math.max<double>(
          pad + 28 + pad + gaugeW * 0.62 + pad,
          184,
        );
        return Stack(
          children: [
            // "Bugungi holat": L shaklidagi karta — o'ng yuqori burchakda
            // "Eng ko'p ishlatilgan" uchun egri chiziqli o'yiq.
            Positioned.fill(
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: AppColors.white,
                  shadows: AppShadows.card,
                  shape: _NotchedCardBorder(
                    notchWidth: w - leftW,
                    notchHeight: topH + gap,
                  ),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: topH,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: leftW,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(pad, pad, pad, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _Header(
                                title: 'Bugungi holat'.tr,
                                icon: CupertinoIcons.device_phone_portrait,
                                chevron: false,
                              ),
                              Expanded(
                                child: Center(
                                  child: SizedBox(
                                    width: gaugeW,
                                    child: _TimeGauge(minutes: m, limit: l),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: gap),
                      Expanded(
                        child: _TopTwoApps(
                          apps: apps,
                          totalMinutes: m ?? 0,
                          onTap: onOpenApps,
                          empty: 'Bugun hali ilova ishlatilmagan'.tr,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(pad, gap + pad, pad, pad),
                  child: _statusStrip(m, l),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _statusStrip(int? m, int? l) {
    if (l == null) {
      return _StatusStrip(
        icon: CupertinoIcons.checkmark_alt_circle_fill,
        title: 'Normal'.tr,
        text: 'Cheklanmagan'.tr,
        color: AppColors.mintText,
        background: AppColors.greenSoft,
      );
    }
    final used = m ?? 0;
    if (used >= l) {
      return _StatusStrip(
        icon: CupertinoIcons.exclamationmark_circle_fill,
        title: 'Limit tugadi'.tr,
        text: used == l ? 'Vaqt tugadi'.tr : '',
        bold: used == l ? null : formatMinutes(used - l),
        after: used == l ? '' : ' ortiq'.tr,
        color: AppColors.crimson,
        background: AppColors.crimsonSoft,
      );
    }
    final near = used >= l * 0.8;
    return _StatusStrip(
      icon: near
          ? CupertinoIcons.exclamationmark_circle_fill
          : CupertinoIcons.checkmark_alt_circle_fill,
      title: near ? 'Oz qoldi'.tr : 'Normal'.tr,
      text: 'Yana '.tr,
      bold: formatMinutes(l - used),
      after: ' qoldi'.tr,
      color: near ? AppColors.chartVideo : AppColors.mintText,
      background: near ? AppColors.warnSoft : AppColors.greenSoft,
    );
  }
}

/// Yarim doira o'lchagich: juft chiziqchalardan iborat yoy, markazda bugungi
/// vaqt. Vaqt o'tgan sari chiziqchalar ko'kdan qizilgacha rang bilan to'ladi,
/// qolgani rangsiz. Limit bo'lsa yoy limitdan foizni, bo'lmasa 6 soatlik
/// shartli shkalani ko'rsatadi.
class _TimeGauge extends StatelessWidget {
  const _TimeGauge({required this.minutes, required this.limit});

  static const _scale = 6 * 60;

  final int? minutes;
  final int? limit;

  @override
  Widget build(BuildContext context) {
    final m = minutes;
    final l = limit;
    final value = m == null ? 0.0 : m / (l ?? _scale);
    return AspectRatio(
      aspectRatio: 1 / 0.62,
      child: CustomPaint(
        painter: _GaugePainter(value: value.clamp(0, 1).toDouble()),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  m == null ? '—' : formatMinutes(m),
                  style: AppTypography.h1.copyWith(
                    fontSize: 22,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  l == null || m == null
                      ? 'Ekran vaqti'.tr
                      : trf('Limitning {0}%', [(m * 100 / l).round()]),
                  style: AppTypography.caption.copyWith(
                    fontSize: 11.5,
                    color: AppColors.slate,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter({required this.value});

  final double value;

  static const _segments = 11;
  static Color get _empty => AppColors.hairline;

  /// Yoy bo'ylab rang: ilova ko'ki → yashil → sariq → to'q sariq → qizil.
  static List<(double, Color)> get _stops => [
    (0.0, AppColors.brandBlue),
    (0.3, const Color(0xFF22C55E)),
    (0.55, const Color(0xFFFACC15)),
    (0.78, const Color(0xFFF97316)),
    (1.0, const Color(0xFFEF4444)),
  ];

  static Color _colorAt(double t) {
    for (var i = 1; i < _stops.length; i++) {
      final (b, cb) = _stops[i];
      final (a, ca) = _stops[i - 1];
      if (t <= b) return Color.lerp(ca, cb, (t - a) / (b - a))!;
    }
    return _stops.last.$2;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.032;
    final outer = size.width / 2 - stroke;
    final inner = outer - stroke * 2.3;
    final center = Offset(size.width / 2, outer + stroke);
    const step = math.pi / _segments;
    const gapAngle = step * 0.32;
    // Kamida bitta chiziqcha bo'yaladi, agar vaqt bor bo'lsa.
    final filled = value <= 0 ? 0 : math.max(1, (value * _segments).round());
    for (var i = 0; i < _segments; i++) {
      final start = math.pi + i * step + gapAngle / 2;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = i < filled ? _colorAt(i / (_segments - 1)) : _empty;
      for (final r in [outer, inner]) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r),
          start,
          step - gapAngle,
          false,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.value != value;
}

/// Karta shakli: o'ng yuqori burchagida o'yiq bor (L shakli), hamma
/// burchaklar — ichki burchak ham — yumaloq.
class _NotchedCardBorder extends ShapeBorder {
  const _NotchedCardBorder({
    required this.notchWidth,
    required this.notchHeight,
  });

  final double notchWidth;
  final double notchHeight;

  static const _r = 24.0;
  static const _inner = 18.0;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final l = rect.left;
    final t = rect.top;
    final r = rect.right;
    final b = rect.bottom;
    final x = r - notchWidth;
    final y = t + notchHeight;
    const k = Radius.circular(_r);
    const ki = Radius.circular(_inner);
    return Path()
      ..moveTo(l + _r, t)
      ..lineTo(x - _r, t)
      ..arcToPoint(Offset(x, t + _r), radius: k)
      ..lineTo(x, y - _inner)
      ..arcToPoint(Offset(x + _inner, y), radius: ki, clockwise: false)
      ..lineTo(r - _r, y)
      ..arcToPoint(Offset(r, y + _r), radius: k)
      ..lineTo(r, b - _r)
      ..arcToPoint(Offset(r - _r, b), radius: k)
      ..lineTo(l + _r, b)
      ..arcToPoint(Offset(l, b - _r), radius: k)
      ..lineTo(l, t + _r)
      ..arcToPoint(Offset(l + _r, t), radius: k)
      ..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => _NotchedCardBorder(
    notchWidth: notchWidth * t,
    notchHeight: notchHeight * t,
  );
}

/// "Eng ko'p ishlatilgan": alohida karta, 2 ta ilova plitkasi.
class _TopTwoApps extends StatelessWidget {
  const _TopTwoApps({
    required this.apps,
    required this.totalMinutes,
    required this.onTap,
    required this.empty,
  });

  final List<AppUsage> apps;
  final int totalMinutes;
  final VoidCallback onTap;
  final String empty;

  /// Plitka ranglari belgidan olinadi; rang topilmasa — oq fon, ko'k chiziq.
  static (Color, Color, Color) _toneOf(Color? accent) => accent == null
      ? (AppColors.white, AppColors.brandBlue, AppColors.periwinkle)
      : (
          Color.alphaBlend(accent.withValues(alpha: 0.08), AppColors.white),
          accent,
          Color.alphaBlend(accent.withValues(alpha: 0.16), AppColors.white),
        );

  @override
  Widget build(BuildContext context) {
    final top = apps.where((a) => a.minutes > 0).take(2).toList();
    final total = math.max(totalMinutes, top.fold(0, (n, a) => n + a.minutes));
    int percent(AppUsage a) => total == 0 ? 0 : a.minutes * 100 ~/ total;
    return Pressable(
      onTap: onTap,
      semanticLabel: 'Eng ko‘p ishlatilgan ilovalar'.tr,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm + 4),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BentoCard.radius,
          boxShadow: AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(title: 'Eng ko‘p ishlatilgan'.tr),
            const SizedBox(height: AppSpacing.sm),
            if (top.isEmpty)
              Expanded(
                child: Center(
                  child: Text(
                    empty,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.slate,
                    ),
                  ),
                ),
              )
            else
              for (final (i, a) in top.indexed) ...[
                if (i > 0) const SizedBox(height: 6),
                Expanded(
                  child: IconAccentBuilder(
                    iconBase64: a.iconBase64,
                    builder: (context, accent) => _MiniAppTile(
                      app: a,
                      percent: percent(a),
                      tone: _toneOf(accent),
                    ),
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

/// Ixcham ilova plitkasi: belgi, nom, "23 daq · 85%" va chiziq.
class _MiniAppTile extends StatelessWidget {
  const _MiniAppTile({
    required this.app,
    required this.percent,
    required this.tone,
  });

  final AppUsage app;
  final int percent;

  /// (fon, asosiy rang, chiziq foni).
  final (Color, Color, Color) tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, track) = tone;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          AppIcon(name: app.name, iconBase64: app.iconBase64, size: 30),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  app.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                Text.rich(
                  TextSpan(
                    text: formatMinutes(app.minutes),
                    children: [
                      TextSpan(
                        text: '  $percent%',
                        style: TextStyle(
                          color: fg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    fontSize: 11,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                ProgressLine(
                  value: percent / 100,
                  height: 4,
                  color: fg,
                  track: track,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    required this.icon,
    required this.title,
    required this.text,
    required this.color,
    required this.background,
    this.bold,
    this.after = '',
  });

  final IconData icon;
  final String title;
  final String text;
  final String? bold;
  final String after;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 5),
            Text(
              title,
              style: AppTypography.caption.copyWith(
                color: color,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            Container(
              width: 1,
              height: 14,
              margin: const EdgeInsets.symmetric(horizontal: 7),
              color: color.withValues(alpha: 0.3),
            ),
            Text.rich(
              TextSpan(
                text: text,
                children: [
                  if (bold != null)
                    TextSpan(
                      text: bold,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  TextSpan(text: after),
                ],
              ),
              style: AppTypography.caption.copyWith(
                fontSize: 11.5,
                color: AppColors.slate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Avatar atrofidagi halqa: yashil — me'yorda, to'q sariq — limitga yaqin.
class _RingAvatar extends StatelessWidget {
  const _RingAvatar({
    required this.name,
    required this.avatar,
    required this.index,
    required this.color,
  });

  static const double size = 50;

  final String name;
  final String avatar;
  final int index;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2.5),
      ),
      child: ChildAvatar(
        avatar: avatar,
        name: name,
        size: size,
        tone: PersonAvatar.toneAt(index),
      ),
    );
  }
}

Color _statusColor(ChildProfile c, DashboardSummary? s) {
  if (c.lastSeenMinutes == null) return AppColors.hairline;
  final limit = s?.limitMinutes;
  if (s != null && limit != null && limit > 0) {
    if (s.screenTimeMinutes >= limit * 0.8) return AppColors.chartVideo;
  }
  return AppColors.green;
}

String _presenceLine(ChildProfile c, DashboardSummary? s) =>
    [presenceLabel(c), if (s?.deviceName case final d?) d].join(' · ');

class _ChildCard extends StatelessWidget {
  const _ChildCard({
    required this.profile,
    required this.index,
    required this.summary,
    required this.onTap,
  });

  final ChildProfile profile;
  final int index;
  final DashboardSummary? summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final paired = profile.lastSeenMinutes != null;
    final minutes = s?.screenTimeMinutes ?? 0;
    final limit = s?.limitMinutes;
    final ratio = minutes / (limit == null || limit == 0 ? 240 : limit);
    return BentoCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md + 2,
        AppSpacing.md + 2,
        AppSpacing.md,
        AppSpacing.md + 2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _RingAvatar(
                name: profile.name,
                avatar: profile.avatar,
                index: index,
                color: _statusColor(profile, s),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: profile.isOnline
                                ? AppColors.green
                                : AppColors.chartOther,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            _presenceLine(profile, s),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (s != null && s.topApps.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      // Sig'ganicha (3 tagacha) ilova belgisi.
                      LayoutBuilder(
                        builder: (context, box) => Row(
                          children: [
                            for (final a in s.topApps.take(
                              math.min(3, (box.maxWidth + 6) ~/ 28),
                            ))
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: AppIcon(
                                  name: a.name,
                                  iconBase64: a.iconBase64,
                                  size: 22,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (paired)
                Container(
                  padding: const EdgeInsets.only(left: AppSpacing.md),
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(color: AppColors.hairline, width: 1.5),
                    ),
                  ),
                  constraints: const BoxConstraints(maxWidth: 112),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatMinutes(minutes),
                          style: AppTypography.h3.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text('bugun'.tr, style: AppTypography.caption),
                      ],
                    ),
                  ),
                )
              else
                Text(
                  'Ulash'.tr,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.brandBlue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              Icon(
                CupertinoIcons.chevron_right,
                size: 18,
                color: AppColors.slate,
              ),
            ],
          ),
          if (paired) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: ProgressLine(
                    value: ratio,
                    over: limit != null && ratio > 1,
                    height: 7,
                    color: AppColors.brandBlue,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  limit == null
                      ? 'Limitsiz'.tr
                      : trf('Limit: {0}', [formatLimit(limit)]),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.tone,
    required this.title,
    required this.text,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final BadgeTone tone;
  final String title;
  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          IconBadge(icon: icon, tone: tone, size: 56),
          const SizedBox(height: AppSpacing.md),
          Text(title, textAlign: TextAlign.center, style: AppTypography.h3),
          const SizedBox(height: AppSpacing.xs),
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.lg),
          HButton(label: action, onPressed: onAction),
        ],
      ),
    );
  }
}

/// Sahifa tepasidagi "<" va sarlavha.
class _BackBar extends StatelessWidget {
  const _BackBar({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Pressable(
          onTap: () => Navigator.of(context).maybePop(),
          scale: 0.9,
          semanticLabel: 'Orqaga'.tr,
          child: const SizedBox.square(
            dimension: 44,
            child: Icon(CupertinoIcons.chevron_left, size: 26),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.h2.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

EdgeInsets _pushedPadding(BuildContext context) => EdgeInsets.fromLTRB(
  AppSpacing.lg,
  MediaQuery.viewPaddingOf(context).top + AppSpacing.sm,
  AppSpacing.lg,
  MediaQuery.viewPaddingOf(context).bottom + AppSpacing.xl,
);

/// Farzand sahifasi: profil, bugungi ekran vaqti, ko'rsatkichlar, ilovalar
/// va tezkor amallar.
class ChildDetailPage extends StatelessWidget {
  const ChildDetailPage({
    required this.childId,
    required this.onOpenApps,
    super.key,
  });

  final String childId;
  final VoidCallback onOpenApps;

  @override
  Widget build(BuildContext context) {
    void openApps() {
      Navigator.of(context).pop();
      onOpenApps();
    }

    return BlocProvider(
      create: (ctx) => AppsCubit(ctx.read<AppsRepository>())..load(childId),
      // Bosh sahifa ma'lumoti yangilanganda (har daqiqada) ilovalar ham.
      child: BlocListener<DashboardCubit, DashboardState>(
        listenWhen: (a, b) => b is DashboardLoaded && a != b,
        listener: (context, _) =>
            unawaited(context.read<AppsCubit>().load(childId)),
        child: Scaffold(
          body: SoftBackground(
            child: BlocBuilder<DashboardCubit, DashboardState>(
              builder: (context, state) {
                if (state is! DashboardLoaded) {
                  return const Center(child: CupertinoActivityIndicator());
                }
                final profile = state.children
                    .where((c) => c.id == childId)
                    .firstOrNull;
                if (profile == null) {
                  // Farzand o'chirilgan (telefoni uzilgan): sahifa yopiladi.
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (context.mounted && Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    }
                  });
                  return const Center(child: CupertinoActivityIndicator());
                }
                final index = state.children.indexOf(profile);
                final s = state.summaries[childId];
                return RefreshIndicator(
                  color: AppColors.brandBlue,
                  backgroundColor: AppColors.white,
                  onRefresh: context.read<DashboardCubit>().load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: _pushedPadding(context),
                    children: [
                      _DetailTopBar(
                        title: 'Farzandim'.tr,
                        onMenu: () => _showMenu(context, profile),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Reveal(
                        child: _ProfileCard(
                          profile: profile,
                          index: index,
                          summary: s,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (s == null)
                        const Padding(
                          padding: EdgeInsets.all(AppSpacing.xl),
                          child: CupertinoActivityIndicator(),
                        )
                      else if (!s.paired)
                        Reveal(
                          order: 1,
                          child: _NotPaired(
                            childId: childId,
                            name: profile.name,
                          ),
                        )
                      else ...[
                        if (!s.guardOn) ...[
                          const Reveal(order: 1, child: _GuardOffCard()),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        Reveal(order: 1, child: _ScreenTimeHero(summary: s)),
                        const SizedBox(height: AppSpacing.md),
                        Reveal(
                          order: 2,
                          child: _ChildSections(
                            childId: childId,
                            apps: s.topApps,
                            onOpenApps: openApps,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Reveal(
                          order: 4,
                          child: _ChildActions(onOpenApps: openApps),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Reveal(
                          order: 5,
                          child: HButton(
                            label: 'Telefonni hozir qulflash'.tr,
                            icon: CupertinoIcons.lock,
                            onPressed: () => showSoonSheet(
                              context,
                              icon: CupertinoIcons.lock_fill,
                              title: 'Telefonni qulflash'.tr,
                              text:
                                  'Bir bosishda farzandingiz telefoni '
                                          'qulflanadi — dars yoki uyqu vaqtida '
                                          'qulay.'
                                      .tr,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  void _showMenu(BuildContext context, ChildProfile profile) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppColors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (sheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(CupertinoIcons.device_phone_portrait),
                  title: Text('Ulangan qurilmalar'.tr),
                  onTap: () {
                    Navigator.of(sheet).pop();
                    unawaited(
                      openChildDevices(
                        context,
                        childId: profile.id,
                        childName: profile.name,
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(CupertinoIcons.link),
                  title: Text('Yana telefon ulash'.tr),
                  onTap: () {
                    Navigator.of(sheet).pop();
                    unawaited(
                      startPairing(
                        context,
                        childId: profile.id,
                        childName: profile.name,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailTopBar extends StatelessWidget {
  const _DetailTopBar({required this.title, required this.onMenu});

  final String title;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Pressable(
          onTap: () => Navigator.of(context).maybePop(),
          scale: 0.9,
          semanticLabel: 'Orqaga'.tr,
          child: const SizedBox.square(
            dimension: 44,
            child: Icon(CupertinoIcons.arrow_left, size: 24),
          ),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.h3.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        Pressable(
          onTap: onMenu,
          scale: 0.9,
          semanticLabel: 'Boshqa amallar'.tr,
          child: const SizedBox.square(
            dimension: 44,
            child: Icon(CupertinoIcons.ellipsis, size: 24),
          ),
        ),
      ],
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.index,
    required this.summary,
  });

  final ChildProfile profile;
  final int index;
  final DashboardSummary? summary;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final battery = s?.batteryPercent;
    final android = androidVersionName(s?.androidSdk);
    final online = profile.isOnline;
    final girl = isGirlAvatar(profile.avatar);
    final blob = girl
        ? const [Color(0xFFFFE1EC), Color(0xFFFFC2D7)]
        : const [Color(0xFFDDE8FF), Color(0xFFB9CEFF)];
    return BentoCard(
      padding: EdgeInsets.zero,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.white, AppColors.tintBlue],
      ),
      child: ClipRRect(
        borderRadius: BentoCard.radius,
        child: Stack(
          children: [
            // O'ng tomondagi och bezak doiralari.
            Positioned(
              right: -46,
              top: -30,
              child: _SoftCircle(size: 150, color: blob.first),
            ),
            Positioned(
              right: 40,
              bottom: -60,
              child: _SoftCircle(size: 110, color: blob.first),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  _BlobAvatar(
                    avatar: profile.avatar,
                    name: profile.name,
                    colors: blob,
                    tone: PersonAvatar.toneAt(index),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.h2.copyWith(
                            fontSize: 21,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '● ',
                                style: TextStyle(
                                  color: online
                                      ? AppColors.green
                                      : AppColors.chartOther,
                                ),
                              ),
                              TextSpan(
                                text: presenceLabel(profile),
                                style: TextStyle(
                                  color: online
                                      ? AppColors.mintText
                                      : AppColors.slate,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (s?.deviceModel case final m?)
                                TextSpan(text: '  ·  $m'),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(fontSize: 12.5),
                        ),
                        if (battery != null || android != null) ...[
                          const SizedBox(height: AppSpacing.sm + 2),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (battery != null)
                                _Pill(
                                  icon: battery <= 20
                                      ? CupertinoIcons.battery_25_percent
                                      : CupertinoIcons.battery_75_percent,
                                  label: '$battery%',
                                  color: battery <= 20
                                      ? AppColors.crimson
                                      : AppColors.mintText,
                                  background: battery <= 20
                                      ? AppColors.crimsonSoft
                                      : AppColors.greenSoft,
                                ),
                              if (android != null)
                                _Pill(
                                  icon: Icons.android,
                                  label: android,
                                  color: AppColors.mintText,
                                  background: AppColors.greenSoft,
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoftCircle extends StatelessWidget {
  const _SoftCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.45),
      ),
    );
  }
}

/// Avatar rasmi orqasida yumaloq "dog'" shakli (o'g'il — ko'k, qiz — pushti).
class _BlobAvatar extends StatelessWidget {
  const _BlobAvatar({
    required this.avatar,
    required this.name,
    required this.colors,
    required this.tone,
  });

  static const double size = 118;

  final String avatar;
  final String name;
  final List<Color> colors;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final asset = avatarAsset(avatar);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: CustomPaint(painter: _BlobPainter(colors))),
          if (asset != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Image.asset(
                asset,
                width: size * 0.92,
                height: size * 0.92,
                fit: BoxFit.contain,
                cacheWidth: (size * 3).round(),
              ),
            )
          else
            PersonAvatar(name: name, size: size * 0.62, tone: tone),
        ],
      ),
    );
  }
}

class _BlobPainter extends CustomPainter {
  const _BlobPainter(this.colors);

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Biroz qiyshiq, silliq dog' (to'rt kubik egri chiziq).
    final path = Path()
      ..moveTo(w * 0.52, h * 0.06)
      ..cubicTo(w * 0.80, h * 0.02, w * 0.98, h * 0.22, w * 0.96, h * 0.50)
      ..cubicTo(w * 0.95, h * 0.80, w * 0.74, h * 0.97, w * 0.48, h * 0.95)
      ..cubicTo(w * 0.20, h * 0.94, w * 0.02, h * 0.76, w * 0.05, h * 0.48)
      ..cubicTo(w * 0.08, h * 0.20, w * 0.26, h * 0.09, w * 0.52, h * 0.06)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_BlobPainter old) => old.colors != colors;
}

/// Bugungi ekran vaqti: katta raqam, limit chizig'i va foiz halqasi.
class _ScreenTimeHero extends StatelessWidget {
  const _ScreenTimeHero({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final minutes = summary.screenTimeMinutes;
    final limit = summary.limitMinutes == 0 ? null : summary.limitMinutes;
    final ratio = limit == null ? 0.0 : minutes / limit;
    final over = ratio > 1;
    return BentoCard(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(
                  title: 'Bugungi ekran vaqti'.tr,
                  icon: CupertinoIcons.device_phone_portrait,
                  chevron: false,
                ),
                const SizedBox(height: AppSpacing.sm),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatMinutesLong(minutes),
                    style: AppTypography.h2.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  limit == null
                      ? 'Kunlik limit qo‘yilmagan'.tr
                      : trf('Kunlik limit: {0}', [formatLimit(limit)]),
                  style: AppTypography.caption.copyWith(fontSize: 12.5),
                ),
                const SizedBox(height: AppSpacing.sm),
                ProgressLine(
                  value: limit == null ? minutes / (8 * 60) : ratio,
                  over: over,
                  height: 9,
                  color: AppColors.brandBlue,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          StatRings(
            size: 96,
            rings: [
              RingData(
                value: limit == null ? 0 : ratio,
                color: over ? AppColors.coral : AppColors.brandBlue,
              ),
            ],
            child: limit == null
                ? Text(
                    'Limitsiz'.tr,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                : Text(
                    '${(ratio * 100).round()}%',
                    style: AppTypography.h3.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Uchta kichik ko'rsatkich: kechagiga nisbatan, ochilishlar, birinchi
/// foydalanish.
class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final change = summary.changePercent;
    final down = (change ?? 0) <= 0;
    final first = summary.firstUseHour;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatTile(
              icon: down ? CupertinoIcons.arrow_down : CupertinoIcons.arrow_up,
              color: change == null
                  ? AppColors.slate
                  : down
                  ? AppColors.green
                  : AppColors.crimson,
              value: change == null ? '—' : '${change > 0 ? '+' : ''}$change%',
              label: 'Kechagiga nisbatan'.tr,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _StatTile(
              icon: CupertinoIcons.device_phone_portrait,
              color: AppColors.brandBlue,
              value: trf('{0} marta', [summary.launches]),
              label: 'Ochilgan'.tr,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _StatTile(
              icon: CupertinoIcons.clock,
              color: AppColors.brandBlue,
              value: first == null
                  ? '—'
                  : '${first.toString().padLeft(2, '0')}:00',
              label: 'Birinchi foydalanish'.tr,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.12),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: AppTypography.body.copyWith(
                      color: color == AppColors.brandBlue
                          ? AppColors.ink
                          : color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  label,
                  maxLines: 2,
                  style: AppTypography.caption.copyWith(
                    fontSize: 10.5,
                    height: 1.2,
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

/// Farzand sahifasidagi bo'limlar: Ilovalar · Telegram · Saytlar. Tanlangan
/// bo'lim ma'lumoti kartalar ostida ochiladi (sukut bo'yicha — Ilovalar).
class _ChildSections extends StatefulWidget {
  const _ChildSections({
    required this.childId,
    required this.apps,
    required this.onOpenApps,
  });

  final String childId;
  final List<AppUsage> apps;
  final VoidCallback onOpenApps;

  @override
  State<_ChildSections> createState() => _ChildSectionsState();
}

class _ChildSectionsState extends State<_ChildSections> {
  int _tab = 0;

  static List<(IconData, String, String, List<Color>)> get _tabs => [
    (
      CupertinoIcons.square_grid_2x2,
      'Ilovalar'.tr,
      'Ilovalar bo‘yicha foydalanish'.tr,
      [const Color(0xFF3B82F6), const Color(0xFF1D5CF0)],
    ),
    (
      CupertinoIcons.paperplane_fill,
      'Telegram hisobot'.tr,
      'Telegramdan foydalanish'.tr,
      [const Color(0xFF2AC3F0), const Color(0xFF0EA5E9)],
    ),
    (
      CupertinoIcons.globe,
      'Sayt hisobot'.tr,
      'Brauzer va saytlar faolligi'.tr,
      [const Color(0xFFA06BFA), const Color(0xFF7C3AED)],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (icon, title, text, colors)) in _tabs.indexed) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _SectionCard(
                    icon: icon,
                    title: title,
                    text: text,
                    colors: colors,
                    selected: _tab == i,
                    onTap: () => setState(() => _tab = i),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: KeyedSubtree(
            key: ValueKey(_tab),
            child: switch (_tab) {
              0 => _TodayAppsCard(
                childId: widget.childId,
                apps: widget.apps,
                onTap: widget.onOpenApps,
              ),
              1 => _UsageGroupCard(
                childId: widget.childId,
                fallback: widget.apps,
                title: 'Telegram bugun'.tr,
                packages: _telegramPackages,
                nameHint: 'telegram',
                empty: 'Bugun Telegram ishlatilmagan'.tr,
                note:
                    'Faqat vaqt hisoblanadi — chat va xabarlar o‘qilmaydi.'.tr,
              ),
              _ => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SitesCard(childId: widget.childId),
                  const SizedBox(height: AppSpacing.md),
                  _UsageGroupCard(
                    childId: widget.childId,
                    fallback: widget.apps,
                    title: 'Brauzerlar bugun'.tr,
                    packages: _browserPackages,
                    nameHint: 'browser',
                    empty: 'Bugun brauzer ishlatilmagan'.tr,
                    note:
                        'Faqat sayt nomi ko‘rinadi — sahifa matni va '
                                'xabarlar o‘qilmaydi.'
                            .tr,
                  ),
                ],
              ),
            },
          ),
        ),
      ],
    );
  }
}

/// "Sayt hisobot": farzand bugun brauzerda ochgan saytlar (faqat domen),
/// har biri necha marta ochilgani, qancha vaqt va oxirgi marta qachon.
class _SitesCard extends StatefulWidget {
  const _SitesCard({required this.childId});

  final String childId;

  @override
  State<_SitesCard> createState() => _SitesCardState();
}

class _SitesCardState extends State<_SitesCard> {
  static const _collapsed = 6;

  List<SiteVisit>? _sites;
  bool _failed = false;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final sites = await context.read<AppsRepository>().sites(widget.childId);
      if (mounted) {
        setState(() {
          _sites = sites;
          _failed = false;
        });
      }
    } on Exception {
      if (mounted) setState(() => _failed = true);
    }
  }

  static String _time(DateTime? t) => t == null
      ? ''
      : '${t.hour.toString().padLeft(2, '0')}:'
            '${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final sites = _sites;
    final all = sites ?? <SiteVisit>[];
    final collapsible = all.length > _collapsed;
    final visible = collapsible && !_expanded
        ? all.take(_collapsed).toList()
        : all;
    // Bosh sahifa har daqiqada yangilanganda saytlar ham yangilanadi.
    return BlocListener<DashboardCubit, DashboardState>(
      listenWhen: (a, b) => b is DashboardLoaded && a != b,
      listener: (_, _) => unawaited(_load()),
      child: BentoCard(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md + 2,
          AppSpacing.md + 2,
          AppSpacing.md,
          AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              title: sites == null || sites.isEmpty
                  ? 'Bugun ochilgan saytlar'.tr
                  : trf('Bugun ochilgan saytlar · {0} ta', [sites.length]),
              chevron: false,
            ),
            const SizedBox(height: AppSpacing.xs),
            if (sites == null && !_failed)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: CupertinoActivityIndicator(),
              )
            else if (all.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text(
                  _failed
                      ? 'Saytlar ro‘yxati yuklanmadi'.tr
                      : 'Bugun hali sayt ochilmagan.\nFarzand telefonida '
                                '“Hushyor himoyasi” yoqilgan bo‘lishi kerak.'
                            .tr,
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(color: AppColors.slate),
                ),
              ),
            for (final (i, s) in visible.indexed) ...[
              if (i > 0)
                Divider(height: 1, indent: 48, color: AppColors.hairline),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    _DomainBadge(domain: s.domain),
                    const SizedBox(width: AppSpacing.sm + 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.domain,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            [
                              trf('{0} marta', [s.visits]),
                              if (s.seconds >= 60)
                                formatMinutes(s.seconds ~/ 60),
                              ?s.browserLabel,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      _time(s.lastAt),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (collapsible) ...[
              Divider(height: 1, color: AppColors.hairline),
              Pressable(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          _expanded
                              ? 'Kamroq ko‘rsatish'.tr
                              : trf('Barchasini ko‘rish ({0})', [all.length]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.brandBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          CupertinoIcons.chevron_down,
                          size: 16,
                          color: AppColors.brandBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else
              const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

/// Sayt belgisi: domenning bosh harfi, rangi domendan.
class _DomainBadge extends StatelessWidget {
  const _DomainBadge({required this.domain});

  final String domain;

  static const _colors = [
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFF0EA5E9),
    Color(0xFFF97316),
    Color(0xFF10B981),
    Color(0xFFEF4444),
    Color(0xFFEAB308),
  ];

  @override
  Widget build(BuildContext context) {
    final color =
        _colors[domain.codeUnits.fold(0, (a, b) => a + b) % _colors.length];
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        domain.isEmpty ? '?' : domain[0].toUpperCase(),
        style: AppTypography.bodySmall.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

const _telegramPackages = {
  'org.telegram.messenger',
  'org.telegram.messenger.web',
  'org.telegram.plus',
  'org.thunderdog.challegram',
  'uz.unnarsx.cherrygram',
  'tw.nekomimi.nekogram',
  'com.exteragram.messenger',
};

const _browserPackages = {
  'com.android.chrome',
  'org.mozilla.firefox',
  'com.opera.browser',
  'com.opera.mini.native',
  'com.yandex.browser',
  'com.sec.android.app.sbrowser',
  'com.microsoft.emmx',
  'com.brave.browser',
  'com.mi.globalbrowser',
  'com.android.browser',
  'com.duckduckgo.mobile.android',
};

/// Bo'lim tugmasi: rangli belgi, sarlavha, izoh, "→" va fonda katta och belgi.
class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.colors,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String text;
  final List<Color> colors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = colors.last;
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: title,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(
                accent.withValues(alpha: selected ? 0.10 : 0.04),
                AppColors.white,
              ),
              Color.alphaBlend(
                accent.withValues(alpha: selected ? 0.18 : 0.08),
                AppColors.white,
              ),
            ],
          ),
          border: Border.all(
            color: selected ? accent.withValues(alpha: 0.7) : AppColors.white,
            width: selected ? 1.8 : 1.2,
          ),
          boxShadow: AppShadows.card,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            children: [
              Positioned(
                right: -8,
                bottom: -8,
                child: Icon(
                  icon,
                  size: 50,
                  color: accent.withValues(alpha: 0.09),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: colors,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Icon(icon, size: 19, color: AppColors.onBrand),
                        ),
                        const Spacer(),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected ? accent : AppColors.white,
                          ),
                          child: AnimatedRotation(
                            turns: selected ? 0.25 : 0,
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              CupertinoIcons.chevron_right,
                              size: 11,
                              color: selected ? AppColors.onBrand : accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      title,
                      maxLines: 2,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.ink,
                        fontSize: 13.5,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        fontSize: 10.5,
                        height: 1.2,
                        color: AppColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bir guruh ilovalar (Telegram yoki brauzerlar) bugungi vaqti.
class _UsageGroupCard extends StatelessWidget {
  const _UsageGroupCard({
    required this.childId,
    required this.fallback,
    required this.title,
    required this.packages,
    required this.nameHint,
    required this.empty,
    required this.note,
  });

  final String childId;
  final List<AppUsage> fallback;
  final String title;
  final Set<String> packages;

  /// Paket ro'yxatida bo'lmasa, nomida shu so'z bo'lgan ilovalar ham olinadi.
  final String nameHint;
  final String empty;
  final String note;

  bool _matches(String package, String name) =>
      packages.contains(package) ||
      package.toLowerCase().contains(nameHint) ||
      name.toLowerCase().contains(nameHint);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppsCubit, AppsState>(
      builder: (context, state) {
        final loaded = state is AppsLoaded && state.childId == childId;
        final all = loaded
            ? state.overview.apps
            : [
                for (final a in fallback)
                  AppRule(
                    name: a.name,
                    packageName: a.packageName,
                    category: AppCategory.other,
                    minutes: a.minutes,
                    limitMinutes: a.ruleLimitMinutes,
                    blocked: a.ruleMode == 'blocked',
                    iconBase64: a.iconBase64,
                  ),
              ];
        final group = [
          for (final a in all)
            if (a.minutes > 0 && _matches(a.packageName, a.name)) a,
        ]..sort((x, y) => y.minutes.compareTo(x.minutes));
        final total = group.fold(0, (n, a) => n + a.minutes);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppsListCard(
              title: group.isEmpty
                  ? title
                  : '$title · ${formatMinutesLong(total)}',
              apps: group,
              mode: loaded ? AppRowMode.manage : AppRowMode.waiting,
              emptyText: empty,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(
                  CupertinoIcons.lock_shield,
                  size: 15,
                  color: AppColors.slate,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    note,
                    style: AppTypography.caption.copyWith(
                      fontSize: 11.5,
                      color: AppColors.slate,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// "Ilovalar bugun" (ota-ona uchun): ilovalar ro'yxati kelgach ruxsat/blok
/// tugmalari ishlaydi; ungacha bugungi top ilovalar ko'rinadi.
class _TodayAppsCard extends StatelessWidget {
  const _TodayAppsCard({
    required this.childId,
    required this.apps,
    required this.onTap,
  });

  final String childId;

  /// Ilovalar ro'yxati kelguncha ko'rsatiladigan bugungi top ilovalar.
  final List<AppUsage> apps;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppsCubit, AppsState>(
      builder: (context, state) {
        final loaded = state is AppsLoaded && state.childId == childId;
        final all = loaded
            ? ([
                for (final a in state.overview.apps)
                  if (a.minutes > 0) a,
              ]..sort((x, y) => y.minutes.compareTo(x.minutes)))
            : [
                for (final a in apps)
                  AppRule(
                    name: a.name,
                    packageName: a.packageName,
                    category: AppCategory.other,
                    minutes: a.minutes,
                    limitMinutes: a.ruleLimitMinutes,
                    blocked: a.ruleMode == 'blocked',
                    iconBase64: a.iconBase64,
                  ),
              ];
        return AppsListCard(
          title: 'Ilovalar bugun'.tr,
          apps: all,
          mode: loaded ? AppRowMode.manage : AppRowMode.waiting,
          onHeaderTap: onTap,
        );
      },
    );
  }
}

enum AppRowMode {
  /// Ota-ona: holatni almashtiradi, ⋮ menyusi bor.
  manage,

  /// Ota-ona, ro'yxat hali yuklanmagan: tugmalar vaqtincha o'chiq.
  waiting,

  /// Farzand telefoni: faqat ko'radi.
  view,
}

/// Ilovalar kartasi: belgi, nom, vaqt, chiziq va ruxsat/blok holati.
/// [collapsedCount] berilsa, avval shuncha ilova ko'rinadi, pastdagi
/// strelka bilan qolgani ochiladi.
class AppsListCard extends StatefulWidget {
  const AppsListCard({
    required this.title,
    required this.apps,
    required this.mode,
    this.onHeaderTap,
    this.collapsedCount = 4,
    this.emptyText,
    super.key,
  });

  final String title;
  final List<AppRule> apps;
  final AppRowMode mode;
  final VoidCallback? onHeaderTap;
  final int? collapsedCount;

  /// null — "Bugun hali ilova ishlatilmagan".
  final String? emptyText;

  @override
  State<AppsListCard> createState() => _AppsListCardState();
}

class _AppsListCardState extends State<AppsListCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final all = widget.apps;
    final limit = widget.collapsedCount;
    final collapsible = limit != null && all.length > limit;
    final visible = collapsible && !_expanded ? all.take(limit).toList() : all;
    final max = all.isEmpty ? 1 : all.map((a) => a.minutes).reduce(math.max);
    final header = Padding(
      padding: const EdgeInsets.only(right: AppSpacing.md),
      child: _Header(title: widget.title, chevron: widget.onHeaderTap != null),
    );
    return BentoCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md + 2,
        AppSpacing.md + 2,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.onHeaderTap case final onTap?)
            Pressable(
              onTap: onTap,
              semanticLabel: 'Barcha ilovalar'.tr,
              child: header,
            )
          else
            header,
          const SizedBox(height: AppSpacing.xs),
          if (all.isEmpty)
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.lg,
                bottom: AppSpacing.lg,
                right: AppSpacing.md,
              ),
              child: Text(
                widget.emptyText ?? 'Bugun hali ilova ishlatilmagan'.tr,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(color: AppColors.slate),
              ),
            ),
          for (final (i, a) in visible.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 46,
                endIndent: AppSpacing.md,
                color: AppColors.hairline,
              ),
            _TodayAppRow(app: a, max: max, mode: widget.mode),
          ],
          if (collapsible) ...[
            Divider(
              height: 1,
              endIndent: AppSpacing.md,
              color: AppColors.hairline,
            ),
            Pressable(
              onTap: () => setState(() => _expanded = !_expanded),
              semanticLabel: _expanded ? 'Yig‘ish'.tr : 'Barchasini ko‘rish'.tr,
              child: Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.sm + 2,
                  bottom: AppSpacing.sm,
                  right: AppSpacing.md,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        _expanded
                            ? 'Kamroq ko‘rsatish'.tr
                            : trf('Barchasini ko‘rish ({0})', [all.length]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.brandBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        CupertinoIcons.chevron_down,
                        size: 16,
                        color: AppColors.brandBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else
            const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _TodayAppRow extends StatelessWidget {
  const _TodayAppRow({
    required this.app,
    required this.max,
    required this.mode,
  });

  final AppRule app;
  final int max;
  final AppRowMode mode;

  @override
  Widget build(BuildContext context) {
    final limit = app.limitMinutes;
    final manage = mode == AppRowMode.manage;
    final used = app.minutes == 0
        ? 'Bugun ochilmagan'.tr
        : formatMinutesLong(app.minutes);
    return Padding(
      padding: EdgeInsets.only(
        top: 8,
        bottom: 8,
        right: mode == AppRowMode.view ? AppSpacing.md : 0,
      ),
      child: Row(
        children: [
          AppIcon(name: app.name, iconBase64: app.iconBase64, size: 36),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  app.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  limit == null
                      ? used
                      : '${formatMinutes(app.minutes)} / '
                            '${formatLimit(limit)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 5),
                ProgressLine(
                  value: max == 0 ? 0 : app.minutes / max,
                  height: 5,
                  color: app.blocked ? AppColors.crimson : AppColors.brandBlue,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          AppStatusPill(
            blocked: app.blocked,
            width: 108,
            onTap: manage ? () => toggleAppBlocked(context, app) : null,
          ),
          if (mode != AppRowMode.view)
            Pressable(
              onTap: manage ? () => showAppActions(context, app) : null,
              semanticLabel: trf('{0} amallari', [app.name]),
              child: const SizedBox(
                width: 32,
                height: 44,
                child: Icon(CupertinoIcons.ellipsis_vertical, size: 19),
              ),
            ),
        ],
      ),
    );
  }
}

/// Farzand telefonining o'zida ko'rinadigan bosh qism: ota-ona ko'radigan
/// farzand sahifasi bilan bir xil — profil, ekran vaqti, ko'rsatkichlar va
/// bugungi ilovalar (ma'lumot telefonning o'zidan).
class OwnPhoneOverview extends StatelessWidget {
  const OwnPhoneOverview({
    required this.name,
    required this.avatar,
    required this.today,
    required this.lastSyncAt,
    this.onOpenApps,
    super.key,
  });

  final String name;
  final String? avatar;
  final TodaySummary today;
  final DateTime? lastSyncAt;
  final VoidCallback? onOpenApps;

  @override
  Widget build(BuildContext context) {
    final sync = lastSyncAt;
    final profile = ChildProfile(
      id: 'me',
      name: name,
      avatar: avatar ?? '',
      lastSeenMinutes: sync == null
          ? 0
          : DateTime.now().difference(sync).inMinutes.clamp(0, 1 << 20),
    );
    final minutes = today.totalSeconds ~/ 60;
    final summary = DashboardSummary(
      hours: [HourUsage(hour: 0, other: minutes)],
      limitMinutes: null,
      topApps: const [],
      newAlerts: 0,
      protectionOk: true,
      changePercent: today.changePercent,
      batteryPercent: today.battery,
      deviceName: today.manufacturer,
      deviceModel: deviceModelLabel(today.manufacturer, today.model),
      androidSdk: today.sdk,
      launches: today.launches,
      firstUseHour: today.firstUseHour,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Reveal(
          child: _ProfileCard(profile: profile, index: 0, summary: summary),
        ),
        const SizedBox(height: AppSpacing.md),
        Reveal(order: 1, child: _ScreenTimeHero(summary: summary)),
        const SizedBox(height: AppSpacing.md),
        Reveal(order: 2, child: _StatsRow(summary: summary)),
        const SizedBox(height: AppSpacing.md),
        Reveal(
          order: 3,
          child: AppsListCard(
            title: 'Ilovalar bugun'.tr,
            apps: [
              for (final a in today.apps)
                if (a.seconds >= 60) appRuleFromToday(a),
            ],
            mode: AppRowMode.view,
            onHeaderTap: onOpenApps,
          ),
        ),
      ],
    );
  }
}

/// Telefondagi ilova (native) → ro'yxat qatori.
AppRule appRuleFromToday(TodayApp a) => AppRule(
  name: a.label,
  packageName: a.packageName,
  category: AppCategory.other,
  minutes: a.seconds ~/ 60,
  limitMinutes: a.ruleMode == 'limited' ? a.ruleLimitMinutes : null,
  blocked: a.ruleMode == 'blocked',
  iconBase64: a.iconBase64,
);

/// "Xiaomi 23090RA98G": model ishlab chiqaruvchi bilan boshlansa,
/// takrorlanmaydi.
String? deviceModelLabel(String? manufacturer, String? model) {
  final maker = (manufacturer ?? '').trim();
  final m = (model ?? '').trim();
  if (maker.isEmpty) return m.isEmpty ? null : m;
  final name = maker[0].toUpperCase() + maker.substring(1);
  if (m.isEmpty) return name;
  if (m.toLowerCase().startsWith(maker.toLowerCase())) return m;
  return '$name $m';
}

/// Farzand telefonida "Hushyor himoyasi" o'chiq: bloklash va saytlar
/// ishlamaydi — ota-onaga nima qilish kerakligi aytiladi.
class _GuardOffCard extends StatelessWidget {
  const _GuardOffCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.crimsonSoft,
        borderRadius: BentoCard.radius,
        border: Border.all(color: AppColors.crimson.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            CupertinoIcons.exclamationmark_shield_fill,
            color: AppColors.crimson,
            size: 26,
          ),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Telefonda “Hushyor himoyasi” o‘chiq'.tr,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.crimson,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Ilovalarni bloklash va sayt hisobot ishlamaydi. '
                          'Farzand telefonida Hushyor’ni oching va '
                          '“Yoqish” tugmasini bosing.'
                      .tr,
                  style: AppTypography.caption.copyWith(
                    fontSize: 12.5,
                    height: 1.35,
                    color: AppColors.ink,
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

/// Tezkor amallar: Bloklash, Limitlar, Kun tartibi, Joylashuv.
class _ChildActions extends StatelessWidget {
  const _ChildActions({required this.onOpenApps});

  final VoidCallback onOpenApps;

  @override
  Widget build(BuildContext context) {
    final items = [
      (CupertinoIcons.nosign, AppColors.crimson, 'Bloklash'.tr, null),
      (
        CupertinoIcons.slider_horizontal_3,
        AppColors.brandBlue,
        'Limitlar'.tr,
        null,
      ),
      (
        CupertinoIcons.calendar,
        const Color(0xFF7C5CF2),
        'Kun tartibi'.tr,
        'Uyqu, dars va oila vaqtida telefon o‘zi cheklanadi.'.tr,
      ),
      (
        CupertinoIcons.location_solid,
        AppColors.green,
        'Joylashuv'.tr,
        'Farzandingiz qayerdaligini xaritada ko‘rasiz.'.tr,
      ),
    ];
    return Row(
      children: [
        for (final (i, (icon, color, label, soon)) in items.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: BentoCard(
              onTap: soon == null
                  ? onOpenApps
                  : () => showSoonSheet(
                      context,
                      icon: icon,
                      title: label,
                      text: soon,
                    ),
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.md,
                horizontal: AppSpacing.xs,
              ),
              child: Column(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.12),
                    ),
                    child: Icon(icon, size: 22, color: color),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Shu telefonda bugun ishlatilgan barcha ilovalar.
class _MyAppsPage extends StatelessWidget {
  const _MyAppsPage({required this.today});

  final TodaySummary today;

  @override
  Widget build(BuildContext context) {
    final apps = today.apps.where((a) => a.seconds >= 60).toList();
    final max = apps.isEmpty ? 1 : apps.first.seconds;
    return Scaffold(
      body: SoftBackground(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: _pushedPadding(context),
          children: [
            _BackBar(title: 'Bugungi ilovalarim'.tr),
            const SizedBox(height: AppSpacing.md),
            BentoCard(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: apps.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text(
                        'Bugun hali ilova ishlatilmagan.'.tr,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySmall,
                      ),
                    )
                  : Column(
                      children: [
                        for (final (i, a) in apps.indexed) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 70,
                              color: AppColors.hairline,
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.md,
                            ),
                            child: _MyAppRow(app: a, max: max),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MyAppRow extends StatelessWidget {
  const _MyAppRow({required this.app, required this.max});

  final TodayApp app;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppIcon(name: app.label, iconBase64: app.iconBase64, size: 40),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      app.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    formatMinutes(app.seconds ~/ 60),
                    style: AppTypography.bodySmall.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ProgressLine(value: app.seconds / max, height: 6),
            ],
          ),
        ),
      ],
    );
  }
}

/// Farzandga hali telefon ulanmagan: grafik o'rniga ulash taklifi.
class _NotPaired extends StatelessWidget {
  const _NotPaired({required this.childId, required this.name});

  final String childId;
  final String name;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const IconBadge(icon: CupertinoIcons.device_phone_portrait, size: 64),
          const SizedBox(height: AppSpacing.lg),
          Text(
            trf('{0} telefoni hali ulanmagan', [name]),
            textAlign: TextAlign.center,
            style: AppTypography.h3,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Farzand telefonida Hushyor ilovasini oching: Sozlamalar → '
                    '“Bu telefon” bo‘limidagi 6 belgili kodni shu yerga '
                    'kiriting. Shundan keyin ilovalar va ekran vaqti ko‘rinadi.'
                .tr,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.xl),
          HButton(
            label: 'Kodni kiritish'.tr,
            icon: CupertinoIcons.link,
            onPressed: () =>
                startPairing(context, childId: childId, childName: name),
          ),
        ],
      ),
    );
  }
}
