// Bosh sahifa bo'laklari: oila rasmi, "Bugungi holat" paneli va farzand
// kartasi.
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/radii.dart';
import 'package:hushyor/core/theme/shadows.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/child_avatar.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/core/widgets/pressable.dart';
import 'package:hushyor/features/apps/presentation/apps_page.dart';
import 'package:hushyor/features/apps/presentation/apps_tab.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/app_icon.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/icon_accent.dart';

/// Oila rasmi va salomlashish.
class FamilyHero extends StatelessWidget {
  const FamilyHero({required this.name, super.key});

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

class ChildrenHeader extends StatelessWidget {
  const ChildrenHeader({required this.onAdd, super.key});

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
class PanelHeader extends StatelessWidget {
  const PanelHeader({
    required this.title,
    this.icon,
    this.chevron = true,
    super.key,
  });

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
class TodayPanel extends StatelessWidget {
  const TodayPanel({
    required this.minutes,
    required this.limit,
    required this.apps,
    required this.onOpenApps,
    this.unguarded = 0,
    super.key,
  });

  /// null — hali yuklanmagan.
  final int? minutes;

  /// null — limit qo'yilmagan (cheklanmagan).
  final int? limit;
  final List<AppUsage> apps;

  /// null — hali farzand yo'q, karta bosilmaydi.
  final VoidCallback? onOpenApps;

  /// Himoyasi o'chiq telefonlar soni: bu holda "Normal" deb yozilmaydi.
  final int unguarded;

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
                              PanelHeader(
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
    if (unguarded > 0) {
      return _StatusStrip(
        icon: CupertinoIcons.exclamationmark_circle_fill,
        title: 'Himoya o‘chiq'.tr,
        text: trf('{0} ta farzandga e’tibor kerak', [unguarded]),
        color: AppColors.crimson,
        background: AppColors.crimsonSoft,
      );
    }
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
  final VoidCallback? onTap;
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
            PanelHeader(
              title: 'Eng ko‘p ishlatilgan'.tr,
              chevron: onTap != null,
            ),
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
      child: _picture(),
    );
  }

  Widget _picture() {
    final asset = avatarAsset(avatar);
    if (asset == null) {
      return ChildAvatar(
        avatar: avatar,
        name: name,
        size: size,
        tone: PersonAvatar.toneAt(index),
      );
    }
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.only(top: size * 0.1),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isGirlAvatar(avatar)
              ? const [Color(0xFFFFEEF4), Color(0xFFFFD6E4)]
              : const [Color(0xFFEAF1FF), Color(0xFFCFDDFF)],
        ),
      ),
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        cacheWidth: (size * 3).round(),
      ),
    );
  }
}

Color _statusColor(ChildProfile c, DashboardSummary? s) {
  if (c.lastSeenMinutes == null) return AppColors.hairline;
  if (s != null && s.paired && !s.guardOn) return AppColors.crimson;
  final limit = s?.limitMinutes;
  if (s != null && limit != null && limit > 0) {
    if (s.screenTimeMinutes >= limit * 0.8) return AppColors.chartVideo;
  }
  return AppColors.green;
}

String _presenceLine(ChildProfile c, DashboardSummary? s) =>
    [presenceLabel(c), if (s?.deviceName case final d?) d].join(' · ');

class HomeChildCard extends StatelessWidget {
  const HomeChildCard({
    required this.profile,
    required this.index,
    required this.summary,
    required this.onTap,
    super.key,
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
    final limit = (s?.limitMinutes ?? 0) == 0 ? null : s?.limitMinutes;
    final ratio = minutes / (limit ?? 240);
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
