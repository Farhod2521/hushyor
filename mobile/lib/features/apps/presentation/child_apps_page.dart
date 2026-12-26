// Farzand telefonidagi barcha ilovalar: bloklash va kunlik limit.
// AppsCubit'ni ochgan sahifa beradi.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:hushyor/core/l10n/l10n.dart';
import 'package:hushyor/core/theme/colors.dart';
import 'package:hushyor/core/theme/spacing.dart';
import 'package:hushyor/core/theme/typography.dart';
import 'package:hushyor/core/widgets/h_button.dart';
import 'package:hushyor/core/widgets/pushed_page.dart';
import 'package:hushyor/core/widgets/soft_background.dart';
import 'package:hushyor/features/apps/presentation/apps_cubit.dart';
import 'package:hushyor/features/dashboard/presentation/dashboard_page.dart';

class ChildAppsPage extends StatefulWidget {
  const ChildAppsPage({required this.childId, super.key});

  final String childId;

  @override
  State<ChildAppsPage> createState() => _ChildAppsPageState();
}

class _ChildAppsPageState extends State<ChildAppsPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    return Scaffold(
      body: SoftBackground(
        child: BlocBuilder<AppsCubit, AppsState>(
          builder: (context, state) => ListView(
            physics: const BouncingScrollPhysics(),
            padding: pushedPadding(context),
            children: [
              BackBar(title: 'Ilovalar va limitlar'.tr),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Limit qo‘yish uchun ilova yonidagi ⋮ belgisini bosing.'.tr,
                style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
              ),
              const SizedBox(height: AppSpacing.md),
              CupertinoSearchTextField(
                placeholder: 'Ilova qidirish'.tr,
                backgroundColor: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 12,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: AppSpacing.md),
              ...switch (state) {
                AppsLoading() => const [
                  Padding(
                    padding: EdgeInsets.all(AppSpacing.huge),
                    child: CupertinoActivityIndicator(radius: 14),
                  ),
                ],
                AppsError() => [
                  Text(
                    'Ilovalar ro‘yxati yuklanmadi'.tr,
                    textAlign: TextAlign.center,
                    style: AppTypography.body,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  HButton(
                    label: 'Qayta urinish'.tr,
                    variant: HButtonVariant.secondary,
                    onPressed: () =>
                        context.read<AppsCubit>().load(widget.childId),
                  ),
                ],
                AppsLoaded(:final overview) => [
                  AppsListCard(
                    title: 'Barcha ilovalar'.tr,
                    apps: [
                      for (final a in overview.apps)
                        if (a.name.toLowerCase().contains(q)) a,
                    ],
                    mode: AppRowMode.manage,
                    collapsedCount: null,
                    emptyText: overview.apps.isEmpty
                        ? 'Ilovalar topilmadi'.tr
                        : 'Hech narsa topilmadi'.tr,
                  ),
                ],
              },
            ],
          ),
        ),
      ),
    );
  }
}
