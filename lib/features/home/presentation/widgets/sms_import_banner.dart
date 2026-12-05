import 'package:flutter/material.dart';
import 'package:imrpo/core/config/app_router.dart';
import 'package:imrpo/core/helpers/association_ledger_access.dart';
import 'package:imrpo/core/services/service_locator.dart';
import 'package:imrpo/core/services/sms_import_nudge_service.dart';
import 'package:imrpo/core/utils/app_colors.dart';
import 'package:imrpo/features/smart_import/presentation/pages/smart_import_screen.dart';
import 'package:imrpo/l10n/app_localizations.dart';

/// Points people at bank-message import when messages are waiting,
/// or before SMS permission has been granted.
class SmsImportBanner extends StatelessWidget {
  const SmsImportBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AssociationLedgerAccess.canEdit) return const SizedBox.shrink();

    final nudge = getIt<SmsImportNudgeService>();
    return ListenableBuilder(
      listenable: nudge,
      builder: (context, _) {
        final pending = nudge.showPendingBanner;
        final discover = nudge.showDiscoverBanner;
        if (!pending && !discover) return const SizedBox.shrink();

        final l10n = AppLocalizations.of(context)!;
        final palette = context.appPalette;
        final title = pending
            ? l10n.smsImportNudgeBanner(nudge.pendingCount)
            : l10n.smsImportDiscoverTitle;
        final action = pending
            ? l10n.smsImportNudgeAction
            : l10n.smsImportDiscoverAction;

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: palette.card,
            elevation: 8,
            shadowColor: palette.textPrimary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.sms_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        height: 1.25,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pushNamed(
                        AppRoutes.smartImport,
                        arguments: SmartImportScreen.smsTabIndex,
                      );
                    },
                    child: Text(action),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: nudge.dismissBanner,
                    icon: Icon(Icons.close_rounded, color: palette.textMuted),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
