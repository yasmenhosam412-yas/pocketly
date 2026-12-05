import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imrpo/core/helpers/association_ledger_access.dart';
import 'package:imrpo/core/services/association_context.dart';
import 'package:imrpo/core/services/invite_friend_share.dart';
import 'package:imrpo/core/services/service_locator.dart';
import 'package:imrpo/core/utils/app_colors.dart';
import 'package:imrpo/core/widgets/app_toast.dart';
import 'package:imrpo/features/home/presentation/bloc/home_bloc.dart';
import 'package:imrpo/l10n/app_localizations.dart';

/// Explains why to invite someone, then sends a ready message.
class InviteFriendCard extends StatefulWidget {
  const InviteFriendCard({super.key});

  @override
  State<InviteFriendCard> createState() => _InviteFriendCardState();
}

class _InviteFriendCardState extends State<InviteFriendCard> {
  bool _visible = false;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    inviteFriendPromptVisible().then((visible) {
      if (mounted) setState(() => _visible = visible);
    });
  }

  Future<void> _dismiss() async {
    setState(() => _visible = false);
    await dismissInviteFriendPrompt();
  }

  Future<void> _send() async {
    if (_sending) return;
    setState(() => _sending = true);
    final l10n = AppLocalizations.of(context)!;
    final username = context.read<HomeBloc>().state.profile?.username ?? '';
    final opened = await openInviteFriendShare(
      inviteFriendMessage(l10n, username),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (!opened) {
      AppToast.show(context, l10n.inviteFriendCopied);
    }
    await _dismiss();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();

    return ListenableBuilder(
      listenable: getIt<AssociationContext>(),
      builder: (context, _) {
        if (!AssociationLedgerAccess.canEdit) return const SizedBox.shrink();

        final l10n = AppLocalizations.of(context)!;
        final palette = context.appPalette;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Material(
            color: palette.card,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.group_add_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.inviteFriendTitle,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: _dismiss,
                        icon: Icon(
                          Icons.close_rounded,
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Text(
                      l10n.inviteFriendReason,
                      style: TextStyle(
                        color: palette.textMuted,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FilledButton.icon(
                      onPressed: _sending ? null : _send,
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: Text(l10n.inviteFriendAction),
                    ),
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
