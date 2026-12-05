import 'package:flutter/material.dart';
import 'package:imrpo/core/config/app_router.dart';
import 'package:imrpo/core/utils/app_colors.dart';
import 'package:imrpo/l10n/app_localizations.dart';

class MoreAppsHandle extends StatefulWidget {
  const MoreAppsHandle({super.key});

  @override
  State<MoreAppsHandle> createState() => _MoreAppsHandleState();
}

class _MoreAppsHandleState extends State<MoreAppsHandle> {
  static bool _hidden = false;

  final _chipKey = GlobalKey();
  Offset? _offset;
  Size _chipSize = const Size(108, 108);

  void _placeIfNeeded() {
    if (_offset != null) return;
    final size = MediaQuery.sizeOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    _offset = Offset(rtl ? 12 : size.width - 120, size.height * 0.38);
  }

  Offset _clamp(Offset raw) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    final minY = media.padding.top + 8;
    final maxX = screen.width - _chipSize.width - 8;
    final maxY = screen.height - _chipSize.height - media.padding.bottom - 8;
    return Offset(
      raw.dx.clamp(8, maxX < 8 ? 8 : maxX),
      raw.dy.clamp(minY, maxY < minY ? minY : maxY),
    );
  }

  void _readChipSize() {
    final box = _chipKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    if (box.size == _chipSize) return;
    _chipSize = box.size;
    final current = _offset;
    if (current == null) return;
    final clamped = _clamp(current);
    if (clamped != current) {
      setState(() => _offset = clamped);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hidden) return const SizedBox.shrink();

    _placeIfNeeded();
    WidgetsBinding.instance.addPostFrameCallback((_) => _readChipSize());

    final l10n = AppLocalizations.of(context)!;
    final palette = context.appPalette;
    final offset = _clamp(_offset!);

    return Positioned(
      left: offset.dx,
      top: offset.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          final current = _offset;
          if (current == null) return;
          setState(() => _offset = _clamp(current + details.delta));
        },
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.moreApps),
        child: SizedBox(
          key: _chipKey,
          width: 95,
          height: 95,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: Image.asset(
                    'assets/more_apps_icon.jpg',
                    width: 95,
                    height: 95,
                    fit: BoxFit.cover,
                    semanticLabel: l10n.moreAppsTitle,
                  ),
                ),
              ),
              PositionedDirectional(
                top: -4,
                end: -4,
                child: GestureDetector(
                  onTap: () => setState(() => _hidden = true),
                  behavior: HitTestBehavior.opaque,
                  child: Tooltip(
                    message: l10n.moreAppsHide,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: palette.card,
                        shape: BoxShape.circle,
                        border: Border.all(color: palette.border),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: palette.textMuted,
                      ),
                    ),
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
