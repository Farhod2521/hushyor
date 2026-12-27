// Ota-ona boshqaruvi: "+vaqt" so'rovi kartasi va "Telefonni qulflash".
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/utils/formatters.dart';
import 'package:hushyor/core/widgets/bento_card.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/icon_badge.dart';
import 'package:hushyor/features/apps/presentation/apps_page.dart';
import 'package:hushyor/features/dashboard/domain/dashboard.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:hushyor/features/dashboard/presentation/widgets/app_icon.dart';

void _snack(ScaffoldMessengerState messenger, String text) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// Javob kutayotgan so'rovlar; [childId] berilsa — faqat shu farzandniki.
class TimeRequestsSection extends StatelessWidget {
  const TimeRequestsSection({this.childId, super.key});

  final String? childId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final all = state is DashboardLoaded
            ? state.requests
            : const <TimeRequest>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final r in all)
              if (childId == null || r.childId == childId)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: _TimeRequestCard(key: ValueKey(r.id), request: r),
                ),
          ],
        );
      },
    );
  }
}

class _TimeRequestCard extends StatefulWidget {
  const _TimeRequestCard({required this.request, super.key});

  final TimeRequest request;

  @override
  State<_TimeRequestCard> createState() => _TimeRequestCardState();
}

class _TimeRequestCardState extends State<_TimeRequestCard> {
  bool _busy = false;

  Future<void> _decide({required bool approve}) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final ok = await context.read<DashboardCubit>().decideRequest(
      widget.request.id,
      approve: approve,
    );
    if (mounted) setState(() => _busy = false);
    _snack(
      messenger,
      !ok
          ? 'Javob yuborilmadi. So‘rov muddati o‘tgan bo‘lishi mumkin.'.tr
          : approve
          ? 'Qo‘shimcha vaqt berildi'.tr
          : 'So‘rov rad etildi'.tr,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final app = r.appLabel;
    return BentoCard(
      border: AppColors.coral,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (app != null)
                AppIcon(name: app, iconBase64: r.iconBase64, size: 42)
              else
                const IconBadge(
                  icon: CupertinoIcons.timer,
                  tone: BadgeTone.orange,
                  size: 42,
                ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  app == null
                      ? trf('{0} yana {1} daqiqa so‘rayapti', [
                          r.childName,
                          r.minutes,
                        ])
                      : trf('{0} {1} uchun yana {2} daqiqa so‘rayapti', [
                          r.childName,
                          app,
                          r.minutes,
                        ]),
                  style: AppTypography.body.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: HButton(
                  label: 'Rad etish'.tr,
                  variant: HButtonVariant.secondary,
                  compact: true,
                  onPressed: _busy ? null : () => _decide(approve: false),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: HButton(
                  label: 'Ruxsat berish'.tr,
                  compact: true,
                  loading: _busy,
                  onPressed: () => _decide(approve: true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

bool isLocked(DateTime? until) => until?.isAfter(DateTime.now()) ?? false;

/// Qulflaydi (avval muddat so'raladi) yoki qulfdan chiqaradi.
Future<void> toggleLock(
  BuildContext context, {
  required String childId,
  required DateTime? until,
  ValueChanged<bool>? onBusy,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final cubit = context.read<DashboardCubit>();
  final locked = isLocked(until);
  int? minutes;
  if (!locked) {
    minutes = await showOptionsSheet<int>(
      context,
      title: 'Qancha vaqtga qulflaysiz?'.tr,
      options: [
        for (final m in const [15, 30, 60, 120, 240])
          SheetOption(
            value: m,
            label: formatMinutesLong(m),
            leading: Icon(CupertinoIcons.lock, color: AppColors.brandBlue),
          ),
      ],
    );
    if (minutes == null) return;
  }
  onBusy?.call(true);
  final result = locked
      ? await cubit.unlock(childId)
      : await cubit.lockNow(childId: childId, minutes: minutes);
  onBusy?.call(false);
  _snack(
    messenger,
    result != LockResult.sent
        ? 'Buyruqni yuborib bo‘lmadi'.tr
        : locked
        ? 'Telefon qulfdan chiqarildi'.tr
        : 'Qulflandi. Telefon onlayn bo‘lsa, yarim daqiqada ishga tushadi.'.tr,
  );
}

/// "Telefonni hozir qulflash" yoki, qulflangan bo'lsa, "Qulfdan chiqarish".
class LockSection extends StatefulWidget {
  const LockSection({required this.childId, required this.until, super.key});

  final String childId;

  /// Qulf qachongacha; null — qulflanmagan.
  final DateTime? until;

  @override
  State<LockSection> createState() => _LockSectionState();
}

class _LockSectionState extends State<LockSection> {
  bool _busy = false;
  Timer? _expiry;

  @override
  void initState() {
    super.initState();
    _watch();
  }

  @override
  void didUpdateWidget(LockSection old) {
    super.didUpdateWidget(old);
    if (old.until != widget.until) _watch();
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }

  /// Qulf muddati tugaganda tugma o'zi almashadi.
  void _watch() {
    _expiry?.cancel();
    final left = widget.until?.difference(DateTime.now());
    if (left == null || left.isNegative) return;
    _expiry = Timer(left, () {
      if (mounted) setState(() {});
    });
  }

  Future<void> _toggle() => toggleLock(
    context,
    childId: widget.childId,
    until: widget.until,
    onBusy: (busy) {
      if (mounted) setState(() => _busy = busy);
    },
  );

  @override
  Widget build(BuildContext context) {
    final until = widget.until;
    if (until == null || !isLocked(until)) {
      return HButton(
        label: 'Telefonni hozir qulflash'.tr,
        icon: CupertinoIcons.lock,
        loading: _busy,
        onPressed: _toggle,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          trf('Telefon {0} gacha qulflangan', [formatClock(until)]),
          textAlign: TextAlign.center,
          style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppSpacing.sm),
        HButton(
          label: 'Qulfdan chiqarish'.tr,
          icon: CupertinoIcons.lock_open,
          variant: HButtonVariant.secondary,
          loading: _busy,
          onPressed: _toggle,
        ),
      ],
    );
  }
}
