import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/constants.dart';
import 'package:quax/database/entities.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/group/group_screen.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/subscriptions/group_appearance.dart';
import 'package:quax/subscriptions/group_editor.dart';

/// `.sec` of the groups: a 2px ink rule, the uppercase mono label, and the chevron that folds the grid.
class GroupsHeader extends StatelessWidget {
  final bool collapsed;
  final VoidCallback onToggleCollapsed;

  const GroupsHeader({super.key, required this.collapsed, required this.onToggleCollapsed});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final h = Halftone.of(context);
    return SectionRule(
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
        child: Row(
          children: [
            Expanded(child: SectionTitle(l10n.groups)),
            IconButton(
              onPressed: onToggleCollapsed,
              tooltip: collapsed ? l10n.show_groups : l10n.hide_groups,
              icon: AnimatedRotation(
                turns: collapsed ? 0.5 : 0,
                duration: Halftone.reduceMotion(context) ? Duration.zero : HalftoneDurations.color,
                curve: kHalftoneEase,
                child: HalftoneIcon(Icons.expand_less, size: 20, color: h.mute),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The 2px ink rule that opens a section of the page (`.sec` with a rule).
class SectionRule extends StatelessWidget {
  final Widget child;

  const SectionRule({super.key, required this.child});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(border: Border(top: BorderSide(color: Halftone.of(context).ink, width: 2))),
    child: child,
  );
}

/// `.sec`: the uppercase mono label of a section. The text keeps its case for search and semantics; only its drawing
/// is uppercase.
class SectionTitle extends StatelessWidget {
  final String title;

  const SectionTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Semantics(
      header: true,
      label: title,
      excludeSemantics: true,
      child: Text(title.toUpperCase(), style: HalftoneType.label(h.mute), maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

class GroupsGrid extends StatelessWidget {
  final List<SubscriptionGroup> groups;

  const GroupsGrid({super.key, required this.groups});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 100,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: groups.length + 1,
      itemBuilder: (context, index) => index < groups.length ? GroupTile(group: groups[index]) : const _NewGroupTile(),
    );
  }
}

/// Opens the feed of the group, or its editor on a long press.
class GroupTile extends StatelessWidget {
  final SubscriptionGroup group;

  const GroupTile({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    final tone = groupTone(context, group.color);
    void edit() => openGroupEditor(context, id: group.id);
    return Semantics(
      customSemanticsActions: {CustomSemanticsAction(label: L10n.of(context).edit_group): edit},
      child: _GroupGridTile(
        icon: group.iconData,
        label: group.name,
        background: tone.background,
        foreground: tone.foreground,
        mark: group.color == null ? null : tone.foreground,
        onTap: () => Navigator.pushNamed(
          context,
          routeGroup,
          arguments: GroupScreenArguments(id: group.id, name: group.name),
        ),
        onLongPress: edit,
      ),
    );
  }
}

class _NewGroupTile extends StatelessWidget {
  const _NewGroupTile();

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return _GroupGridTile(
      icon: Icons.add,
      label: L10n.of(context).new_group,
      foreground: h.accent,
      border: BorderSide(color: h.line),
      onTap: () => openGroupEditor(context),
    );
  }
}

/// A square, flat tile: the group plane, a 3px bar of the group color on top, the Lucide icon and the name.
class _GroupGridTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? background;
  final Color foreground;
  final Color? mark;
  final BorderSide border;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _GroupGridTile({
    required this.icon,
    required this.label,
    this.background,
    required this.foreground,
    this.mark,
    this.border = BorderSide.none,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Material(
        color: background ?? Colors.transparent,
        shape: Border.fromBorderSide(border),
        clipBehavior: Clip.hardEdge,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          splashFactory: NoSplash.splashFactory,
          highlightColor: h.press,
          child: Stack(
            children: [
              if (mark != null) Positioned(left: 0, right: 0, top: 0, height: 3, child: ColoredBox(color: mark!)),
              Padding(
                padding: const EdgeInsets.all(6),
                // With a large system font, the content shrinks so that the tile stays square
                child: LayoutBuilder(
                  builder: (context, box) => FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: box.maxWidth,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HalftoneIcon(icon, size: 22, color: foreground),
                          const SizedBox(height: 6),
                          Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: HalftoneType.body(foreground, size: 12, height: 1.2, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
    );
  }
}
