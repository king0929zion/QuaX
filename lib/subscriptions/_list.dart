import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/database/entities.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/subscriptions/group_appearance.dart';
import 'package:quax/subscriptions/subscription_display.dart';
import 'package:quax/subscriptions/subscription_kind.dart';
import 'package:quax/subscriptions/subscription_order.dart';

class SubscriptionRow extends StatelessWidget {
  final Subscription subscription;
  final List<SubscriptionGroup> groups;
  final bool selected;
  final bool selecting;
  final VoidCallback onToggleSelected;

  final int? reorderIndex;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  const SubscriptionRow({
    super.key,
    required this.subscription,
    required this.groups,
    required this.selected,
    required this.selecting,
    required this.onToggleSelected,
    this.reorderIndex,
    this.onMoveUp,
    this.onMoveDown,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final h = Halftone.of(context);
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: l10n.move_up): ?onMoveUp,
        CustomSemanticsAction(label: l10n.move_down): ?onMoveDown,
      },
      // `.acc-row`: a flat row on a hairline; a selected row takes the pressed plane and an accent edge
      child: Material(
        color: selected ? h.press : Colors.transparent,
        shape: Border(
          bottom: BorderSide(color: h.line),
          left: BorderSide(color: selected ? h.accent : Colors.transparent, width: 2),
        ),
        child: InkWell(
          onTap: selecting ? onToggleSelected : () => openSubscription(context, subscription),
          onLongPress: onToggleSelected,
          splashFactory: NoSplash.splashFactory,
          highlightColor: h.press,
          // The tags sit below the tile, so that the picture lines up with the name and the handle only
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                selected: selected,
                // Without padding below, the tags follow the handle as closely as lines of text
                contentPadding: EdgeInsetsDirectional.only(start: 14, end: 16, top: 10, bottom: groups.isEmpty ? 10 : 0),
                horizontalTitleGap: 14,
                minVerticalPadding: 0,
                minTileHeight: 0,
                leading: _selectableAvatar(l10n),
                title: _SubscriptionTitle(subscription: subscription),
                subtitle: _SubscriptionHandle(subscription: subscription),
                trailing: reorderIndex == null
                    ? null
                    : ReorderableDragStartListener(
                        index: reorderIndex!,
                        child: ExcludeSemantics(child: HalftoneIcon(Icons.drag_indicator, size: 20, color: h.mute)),
                      ),
              ),
              if (groups.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: _textStart, end: 16, top: 6, bottom: 10),
                  child: GroupTags(groups: groups),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selectableAvatar(L10n l10n) => Semantics(
    button: true,
    selected: selected,
    label: l10n.select_subscription(subscription.name),
    excludeSemantics: true,
    child: InkResponse(
      onTap: onToggleSelected,
      radius: subscriptionAvatarSize / 2,
      highlightShape: BoxShape.rectangle,
      splashFactory: NoSplash.splashFactory,
      child: SubscriptionAvatar(subscription: subscription, selected: selected),
    ),
  );
}

/// Where the text of a tile starts: its padding, the picture and the gap after it.
const double _textStart = 14 + subscriptionAvatarSize + 14;

class _SubscriptionTitle extends StatelessWidget {
  final Subscription subscription;

  const _SubscriptionTitle({required this.subscription});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            subscription.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: HalftoneType.title(Halftone.of(context).ink, size: 15, tracking: -.01),
          ),
        ),
        if (subscription.verified) ...[
          const SizedBox(width: 6),
          HalftoneIcon(Icons.verified, size: 14, color: Halftone.of(context).accent),
        ],
      ],
    );
  }
}

class _SubscriptionHandle extends StatelessWidget {
  final Subscription subscription;

  const _SubscriptionHandle({required this.subscription});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final hiddenFromFeed = SubscriptionKind.of(subscription).canHideFromMainFeed && !subscription.inFeed;
    final h = Halftone.of(context);
    return Row(
      children: [
        Flexible(
          child: Text(
            subscriptionHandle(l10n, subscription),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: HalftoneType.mono(h.mute, size: 11.5),
          ),
        ),
        if (hiddenFromFeed) ...[
          const SizedBox(width: 6),
          HalftoneIcon(Icons.visibility_off_outlined, size: 14, color: h.mute, semanticLabel: l10n.hidden_from_main_feed),
        ],
      ],
    );
  }
}

class SortControls extends StatelessWidget {
  final SubscriptionOrder order;
  final VoidCallback onNextSort;
  final VoidCallback onReverse;

  const SortControls({super.key, required this.order, required this.onNextSort, required this.onReverse});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final label = switch (order.sort) {
      SubscriptionSort.name => l10n.name,
      SubscriptionSort.screenName => l10n.username,
      SubscriptionSort.createdAt => l10n.date_subscribed,
      SubscriptionSort.custom => l10n.custom_order,
    };
    final h = Halftone.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (order.sort != SubscriptionSort.custom)
          IconButton(
            onPressed: onReverse,
            tooltip: l10n.reverse_order,
            icon: HalftoneIcon(order.ascending ? Icons.arrow_upward : Icons.arrow_downward, size: 18, color: h.mute),
          ),
        // The sort in use, as a mono value that cycles on tap
        Tooltip(
          message: l10n.sort_by,
          child: TextButton.icon(
            onPressed: onNextSort,
            style: TextButton.styleFrom(foregroundColor: h.ink, minimumSize: const Size(44, 40)),
            icon: HalftoneIcon(Icons.swap_vert, size: 16, color: h.accent),
            label: Text(
              label,
              semanticsLabel: l10n.sort_by_value(label),
              style: HalftoneType.mono(h.ink, size: 12, weight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

class EmptySubscriptions extends StatelessWidget {
  final IconData icon;
  final String message;
  final IconData actionIcon;
  final String actionLabel;
  final VoidCallback onAction;

  const EmptySubscriptions({
    super.key,
    required this.icon,
    required this.message,
    required this.actionIcon,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    // `.empty`: a framed Lucide mark, the sentence, then an outlined square action
    final h = Halftone.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(border: Border.all(color: h.ink, width: 1.5)),
            alignment: Alignment.center,
            child: HalftoneIcon(icon, size: 24, color: h.ink),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: HalftoneType.body(h.mute, size: 14, height: 1.5),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: onAction,
            icon: HalftoneIcon(actionIcon, size: 16, color: h.ink),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
