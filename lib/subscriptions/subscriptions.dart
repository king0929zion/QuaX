import 'package:flutter_triple/flutter_triple.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/database/entities.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/group/group_model.dart';
import 'package:quax/subscriptions/_groups.dart';
import 'package:quax/subscriptions/_import.dart';
import 'package:quax/subscriptions/_list.dart';
import 'package:quax/subscriptions/users_model.dart';
import 'package:provider/provider.dart';

class SubscriptionsScreen extends StatelessWidget {
  final ScrollController scrollController;

  const SubscriptionsScreen({super.key, required this.scrollController});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return Scaffold(
      body: CustomScrollView(
        controller: scrollController,
        slivers: [
          HalftoneLargeTitleSliver(
            title: L10n.current.subscriptions,
            meta: _SubscriptionsMeta(),
            actions: [
              IconButton(
                icon: HIcon(HIcons.settings, size: 22, semanticLabel: L10n.of(context).settings),
                onPressed: () async {
                  Navigator.pushNamed(context, routeSettings);
                },
              ),
            ],
          ),
          SliverPadding(
            padding: EdgeInsets.zero,
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  ExpansionTile(
                    // `.sec`: uppercase mono under a 2px ink rule
                    title: Text(L10n.of(context).groups.toUpperCase(), style: HalftoneType.label(h.mute)),
                    shape: Border(top: BorderSide(color: h.ink, width: 2)),
                    collapsedShape: Border(top: BorderSide(color: h.ink, width: 2)),
                    enabled: false,
                    initiallyExpanded: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: HalftoneIcon(
                            Icons.add,
                            color: h.mute,
                            semanticLabel: L10n.of(context).new_group,
                          ),
                          onPressed: () => openSubscriptionGroupDialog(
                            context,
                            null,
                            '',
                            defaultGroupIcon,
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: HalftoneIcon(
                            Icons.sort,
                            color: h.mute,
                          ),
                          tooltip: L10n.of(context).sort_by,
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'name',
                              child: Text(L10n.of(context).name),
                            ),
                            PopupMenuItem(
                              value: 'created_at',
                              child: Text(L10n.of(context).date_created),
                            ),
                          ],
                          onSelected: (value) => context
                              .read<GroupsModel>()
                              .changeOrderSubscriptionGroupsBy(value),
                        ),
                        IconButton(
                          icon: HalftoneIcon(
                            Icons.sort_by_alpha,
                            color: h.mute,
                            semanticLabel: L10n.of(context).reverse_order,
                          ),
                          onPressed: () => context
                              .read<GroupsModel>()
                              .toggleOrderSubscriptionGroupsAscending(),
                        ),
                      ],
                    ),
                    children: [
                      SubscriptionGroups(scrollController: scrollController),
                    ],
                  ),
                  const SizedBox(height: 12.0),
                  ExpansionTile(
                    title: Text(L10n.of(context).subscriptions.toUpperCase(), style: HalftoneType.label(h.mute)),
                    shape: Border(top: BorderSide(color: h.ink, width: 2), bottom: BorderSide(color: h.line)),
                    collapsedShape: Border(top: BorderSide(color: h.ink, width: 2)),
                    enabled: false,
                    initiallyExpanded: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: HalftoneIcon(
                            Icons.cloud_download,
                            color: h.mute,
                            semanticLabel: L10n.of(context).import_subscriptions,
                          ),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SubscriptionImportScreen(),
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: HalftoneIcon(
                            Icons.sort,
                            color: h.mute,
                          ),
                          tooltip: L10n.of(context).sort_by,
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'name',
                              child: Text(L10n.of(context).name),
                            ),
                            PopupMenuItem(
                              value: 'screen_name',
                              child: Text(L10n.of(context).username),
                            ),
                            PopupMenuItem(
                              value: 'created_at',
                              child: Text(L10n.of(context).date_subscribed),
                            ),
                          ],
                          onSelected: (value) => context
                              .read<SubscriptionsModel>()
                              .changeOrderSubscriptionsBy(value),
                        ),
                        IconButton(
                          icon: HalftoneIcon(
                            Icons.sort_by_alpha,
                            color: h.mute,
                            semanticLabel: L10n.of(context).reverse_order,
                          ),
                          onPressed: () => context
                              .read<SubscriptionsModel>()
                              .toggleOrderSubscriptionsAscending(),
                        ),
                      ],
                    ),
                    children: const [],
                  ),
                ],
              ),
            ),
          ),
          const SubscriptionUsers(),
          SliverToBoxAdapter(child: SizedBox(height: MediaQuery.of(context).padding.bottom)),
        ],
      ),
    );
  }
}

/// `.meta`: how many accounts are followed, the count in accent.
class _SubscriptionsMeta extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.read<SubscriptionsModel>();
    return ScopedBuilder<SubscriptionsModel, List<Subscription>>(
      store: model,
      onState: (context, data) => HalftoneMeta(accent: '${data.length}', text: L10n.of(context).subscriptions),
      onLoading: (context) => HalftoneMeta(text: L10n.of(context).subscriptions),
      onError: (context, _) => HalftoneMeta(text: L10n.of(context).subscriptions),
    );
  }
}
