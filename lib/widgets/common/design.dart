import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../utils/app_colors.dart';
import '../../viewmodels/planner_viewmodel.dart';

class ScreenHeading extends StatelessWidget {
  const ScreenHeading(
    this.title,
    this.subtitle, {
    super.key,
    this.onAdd,
    this.onBack,
    this.trailing,
    this.onTitleTap,
  });
  final String title;
  final String subtitle;
  final VoidCallback? onAdd;
  final VoidCallback? onBack;
  final Widget? trailing;
  final VoidCallback? onTitleTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 15, 20, 24),
            child: Row(
              children: [
                if (onBack != null) ...[
                  RoundAction(Icons.arrow_back, 'Back', onBack!),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: onTitleTap,
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.55,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(color: muted, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                if (onAdd != null) RoundAction(Icons.add, 'Add', onAdd!),
                ?trailing,
              ],
            ),
          ),
        ),
        const FeedbackSlot(padding: EdgeInsets.fromLTRB(20, 0, 20, 8)),
      ],
    );
  }
}

// Keep scrollable ink and content inside the space below the fixed header.
class ScreenContent extends StatelessWidget {
  const ScreenContent({
    required PageStorageKey<String> key,
    required this.padding,
    required this.children,
  }) : super(key: key);

  final EdgeInsets padding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: Material(
      type: MaterialType.transparency,
      child: ListView(primary: false, padding: padding, children: children),
    ),
  );
}

class RoundAction extends StatelessWidget {
  const RoundAction(this.icon, this.label, this.action, {super.key});
  final IconData icon;
  final String label;
  final VoidCallback action;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 44,
    child: IconButton(
      tooltip: label,
      onPressed: action,
      style: IconButton.styleFrom(backgroundColor: line, foregroundColor: blue),
      icon: Icon(icon, size: 23),
    ),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, this.detail, {super.key, this.onTap});
  final String title;
  final String detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              letterSpacing: -.35,
            ),
          ),
        ),
        if (detail.isNotEmpty)
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                detail,
                style: const TextStyle(
                  color: navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class FlowCard extends StatelessWidget {
  const FlowCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.gradient,
  });
  final Widget child;
  final Color color;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: Ink(
      decoration: BoxDecoration(
        color: color,
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: gradient != null || color == navy ? Colors.transparent : line,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

class FlowProgress extends StatelessWidget {
  const FlowProgress(this.value, {super.key, this.color = blue});
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: LinearProgressIndicator(
      value: value,
      minHeight: 8,
      color: color,
      backgroundColor: line,
    ),
  );
}

class FlowButton extends StatelessWidget {
  const FlowButton(
    this.label,
    this.onTap, {
    super.key,
    this.secondary = false,
    this.labelFontSize,
  });
  final String label;
  final VoidCallback? onTap;
  final bool secondary;
  final double? labelFontSize;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      textAlign: TextAlign.center,
      maxLines: labelFontSize == null ? null : 1,
      softWrap: labelFontSize == null,
      style: TextStyle(fontSize: labelFontSize, fontWeight: FontWeight.w600),
    );
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          foregroundColor: secondary ? navy : Colors.white,
          backgroundColor: secondary ? lavender : primaryBlue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: onTap,
        child: labelFontSize == null
            ? text
            : FittedBox(fit: BoxFit.scaleDown, child: text),
      ),
    );
  }
}

class EmptyStateText extends StatelessWidget {
  const EmptyStateText(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Center(
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: muted, fontSize: 14),
      ),
    ),
  );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(
      color: status == 'Pending' ? const Color(0xFFF9F0DC) : lavender,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Text(
      status,
      style: TextStyle(
        fontSize: 12,
        color: status == 'Pending' ? const Color(0xFF885D15) : navy,
      ),
    ),
  );
}

Widget flowTitle(String text) => Text(
  text,
  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
);
Widget smallText(String text) =>
    Text(text, style: const TextStyle(color: muted, fontSize: 14));

const flowGradient = LinearGradient(colors: [primaryBlue, navy]);

class OverviewCountTile extends StatelessWidget {
  const OverviewCountTile(
    this.label,
    this.count, {
    super.key,
    required this.height,
  });

  final String label;
  final int count;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '$count',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(
          height: 15,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(color: lavender, fontSize: 11),
            ),
          ),
        ),
      ],
    ),
  );
}

const updateFailedMessage = 'Failed to update. Please try again.';

enum FeedbackKind {
  saved('Saved successfully', Color(0xFF187044), Icons.check_circle_outline),
  updated('Updated successfully', Color(0xFF25489F), Icons.edit_outlined),
  deleted('Deleted successfully', danger, Icons.delete_outline),
  error('', danger, Icons.error_outline),
  information('', navy, Icons.info_outline);

  const FeedbackKind(this.message, this.color, this.icon);
  final String message;
  final Color color;
  final IconData icon;
}

class FeedbackController extends ChangeNotifier {
  FeedbackController(this._isOnline);

  final bool Function() _isOnline;
  Timer? _timer;
  bool _disposed = false;
  FeedbackKind? kind;
  String message = '';

  void show(FeedbackKind type, {String? text, bool pendingSync = false}) {
    if (_disposed) return;
    _timer?.cancel();
    kind = type;
    final showPending = pendingSync && !_isOnline();
    message =
        text ?? (showPending ? '${type.message} · Sync pending' : type.message);
    notifyListeners();
    _timer = Timer(const Duration(seconds: 4), () {
      kind = null;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}

Widget feedbackScope(Widget child) => ChangeNotifierProvider(
  create: (context) {
    final model = context.read<PlannerViewModel>();
    return FeedbackController(() => model.online);
  },
  child: child,
);

class FeedbackSlot extends StatelessWidget {
  const FeedbackSlot({
    super.key,
    this.padding = EdgeInsets.zero,
    this.reveal = false,
  });
  final EdgeInsets padding;
  final bool reveal;

  @override
  Widget build(BuildContext context) {
    final feedback = context.watch<FeedbackController?>();
    final kind = feedback?.kind;
    if (kind == null) return const SizedBox.shrink();
    if (reveal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Scrollable.ensureVisible(context);
      });
    }
    return Padding(
      padding: padding,
      child: Semantics(
        liveRegion: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: kind.color,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Icon(kind.icon, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    feedback!.message,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CalendarWeekdayHeader extends StatelessWidget {
  const CalendarWeekdayHeader({super.key});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final letter in 'MTWTFSS'.split(''))
        Expanded(
          child: Text(
            letter,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 12),
          ),
        ),
    ],
  );
}
