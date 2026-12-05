import 'package:flutter/material.dart';
import 'package:imrpo/core/config/app_router.dart';
import 'package:imrpo/core/utils/app_colors.dart';
import 'package:imrpo/features/smart_import/presentation/pages/smart_import_screen.dart';
import 'package:imrpo/l10n/app_localizations.dart';

class _BenefitBanner {
  const _BenefitBanner({
    required this.icon,
    required this.tint,
    required this.ink,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final Color ink;
  final String title;
  final String body;
  final VoidCallback onTap;
}

/// Swipeable banners that name a real app advantage and open it.
class AppBenefitBanners extends StatefulWidget {
  const AppBenefitBanners({super.key});

  @override
  State<AppBenefitBanners> createState() => _AppBenefitBannersState();
}

class _AppBenefitBannersState extends State<AppBenefitBanners> {
  final _controller = PageController(viewportFraction: 0.86);
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.appPalette;

    final banners = [
      _BenefitBanner(
        icon: Icons.sms_rounded,
        tint: palette.expenseLight,
        ink: AppColors.expenseDark,
        title: l10n.appBenefitImportTitle,
        body: l10n.appBenefitImportBody,
        onTap: () => Navigator.of(context).pushNamed(
          AppRoutes.smartImport,
          arguments: SmartImportScreen.smsTabIndex,
        ),
      ),
      _BenefitBanner(
        icon: Icons.date_range_rounded,
        tint: palette.balanceLight,
        ink: AppColors.primaryInk,
        title: l10n.appBenefitWeekTitle,
        body: l10n.appBenefitWeekBody,
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.weeklyReport),
      ),
      _BenefitBanner(
        icon: Icons.repeat_rounded,
        tint: palette.plansLight,
        ink: AppColors.plansDark,
        title: l10n.appBenefitRecurringTitle,
        body: l10n.appBenefitRecurringBody,
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.recurring),
      ),
      _BenefitBanner(
        icon: Icons.bar_chart_rounded,
        tint: palette.incomeLight,
        ink: AppColors.incomeDark,
        title: l10n.appBenefitStatsTitle,
        body: l10n.appBenefitStatsBody,
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.statistics),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        children: [
          SizedBox(
            height: 96,
            child: PageView.builder(
              controller: _controller,
              itemCount: banners.length,
              onPageChanged: (index) => setState(() => _page = index),
              itemBuilder: (context, index) {
                final banner = banners[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Material(
                    color: banner.tint,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      onTap: banner.onTap,
                      borderRadius: BorderRadius.circular(18),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: banner.ink.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                banner.icon,
                                color: banner.ink,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    banner.title,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    banner.body,
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 13,
                                      height: 1.25,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: banner.ink,
                              size: 18,
                              textDirection: Directionality.of(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < banners.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 14 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _page ? AppColors.primary : palette.border,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
