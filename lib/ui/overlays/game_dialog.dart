import 'package:bid_to_brawl/core/theme.dart';
import 'package:material_ui/material_ui.dart';

class GameDialog extends StatelessWidget {
  const GameDialog({
    super.key,
    required this.title,
    required this.child,
    this.maxWidth = 420,
  });
  final String title;
  final Widget child;
  final double maxWidth;

  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required WidgetBuilder builder,
    double maxWidth = 420,
  }) => showDialog<T>(
    context: context,
    barrierColor: AppPalette.ink.withValues(alpha: .72),
    builder: (dialogContext) => GameDialog(
      title: title,
      maxWidth: maxWidth,
      child: builder(dialogContext),
    ),
  );

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppPalette.panelBase,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppPalette.gold, width: 2.8),
          boxShadow: const [
            BoxShadow(
              color: AppPalette.ink,
              offset: Offset(0, 6),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: gameTextStyles.title.copyWith(
                color: AppPalette.goldBright,
              ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    ),
  );
}
