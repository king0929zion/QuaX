import 'package:extended_image/extended_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/community/community_screen.dart';
import 'package:quax/constants.dart';
import 'package:quax/database/entities.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/lists/x_list_screen.dart';
import 'package:quax/profile/profile.dart';
import 'package:quax/search/search.dart';
import 'package:quax/subscriptions/subscription_filters.dart';
import 'package:quax/subscriptions/subscription_kind.dart';
import 'package:quax/user.dart';

extension SubscriptionKindDisplay on SubscriptionKind {
  IconData get icon => switch (this) {
    SubscriptionKind.user => Icons.person,
    SubscriptionKind.search => Icons.saved_search,
    SubscriptionKind.community => Icons.groups,
    SubscriptionKind.list => Icons.list_alt,
  };

  String label(L10n l10n) => switch (this) {
    SubscriptionKind.user => l10n.kind_accounts,
    SubscriptionKind.search => l10n.kind_searches,
    SubscriptionKind.community => l10n.kind_communities,
    SubscriptionKind.list => l10n.kind_lists,
  };

  String count(L10n l10n, int count) => switch (this) {
    SubscriptionKind.user => l10n.n_accounts(count),
    SubscriptionKind.search => l10n.n_searches(count),
    SubscriptionKind.community => l10n.n_communities(count),
    SubscriptionKind.list => l10n.n_lists(count),
  };

  IconData get followIcon => switch (this) {
    SubscriptionKind.user || SubscriptionKind.search => Icons.person_add,
    SubscriptionKind.community => Icons.group_add,
    SubscriptionKind.list => Icons.playlist_add,
  };

  IconData get unfollowIcon => switch (this) {
    SubscriptionKind.user || SubscriptionKind.search => Icons.person_remove,
    SubscriptionKind.community => Icons.group_remove,
    SubscriptionKind.list => Icons.playlist_remove,
  };

  /// Shown on the subscriptions page when none of this kind is followed.
  String emptyMessage(L10n l10n) => switch (this) {
    SubscriptionKind.user => l10n.no_subscriptions_try_searching_or_importing_some,
    SubscriptionKind.search => l10n.no_saved_searches,
    SubscriptionKind.community => l10n.no_followed_communities,
    SubscriptionKind.list => l10n.no_followed_lists,
  };

  /// The search tab that finds this kind.
  SearchTab get searchTab => switch (this) {
    SubscriptionKind.user => SearchTab.people,
    SubscriptionKind.search => SearchTab.top,
    SubscriptionKind.community => SearchTab.communities,
    SubscriptionKind.list => SearchTab.lists,
  };
}

void openSubscription(BuildContext context, Subscription subscription) => switch (subscription) {
  UserSubscription() => Navigator.pushNamed(
    context,
    routeProfile,
    arguments: ProfileScreenArguments(subscription.id, subscription.screenName, null),
  ),
  SearchSubscription() => Navigator.pushNamed(
    context,
    routeSearch,
    arguments: SearchArguments(SearchTab.top, focusInputOnOpen: false, query: subscription.id),
  ),
  CommunitySubscription() => Navigator.pushNamed(
    context,
    routeCommunity,
    arguments: CommunityScreenArguments(subscription.id),
  ),
  ListSubscription() => Navigator.pushNamed(context, routeList, arguments: XListScreenArguments(subscription.id)),
};

/// The size of the picture of a subscription in lists.
const double subscriptionAvatarSize = 40;

class SubscriptionAvatar extends StatelessWidget {
  final Subscription subscription;
  final bool selected;

  const SubscriptionAvatar({super.key, required this.subscription, this.selected = false});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    if (selected) {
      // A selected row: an accent square with a check, in place of the picture
      return SizedBox.square(
        dimension: subscriptionAvatarSize,
        child: ColoredBox(
          color: h.accent,
          child: Center(child: HalftoneIcon(Icons.check, size: 20, color: h.accentInk, strokeWidth: 2.2)),
        ),
      );
    }
    return switch (subscription) {
      UserSubscription(:final profileImageUrlHttps) => UserAvatar(
        uri: profileImageUrlHttps,
        size: subscriptionAvatarSize,
      ),
      SearchSubscription() => _kindAvatar(h, SubscriptionKind.search, null),
      BannerSubscription(:final bannerUrl) => _kindAvatar(h, SubscriptionKind.of(subscription), bannerUrl),
    };
  }

  /// The picture, or the Lucide icon of the kind on the soft plane when there is no picture. Square, like `.av`.
  Widget _kindAvatar(HalftoneColors h, SubscriptionKind kind, String? imageUrl) {
    final icon = Center(child: HalftoneIcon(kind.icon, size: 20, color: h.ink));
    return SizedBox.square(
      dimension: subscriptionAvatarSize,
      child: ColoredBox(
        color: h.soft,
        child: imageUrl == null
            ? icon
            : ExtendedImage.network(
                imageUrl,
                fit: BoxFit.cover,
                loadStateChanged: (state) => state.extendedImageLoadState == LoadState.completed ? null : icon,
              ),
      ),
    );
  }
}

String subscriptionHandle(L10n l10n, Subscription subscription) => switch (subscription) {
  UserSubscription() => '@${subscription.screenName}',
  SearchSubscription() => l10n.search_term,
  CommunitySubscription() => l10n.community,
  ListSubscription() => l10n.x_list,
};

/// "3 accounts · 1 search"
String membersSummary(BuildContext context, Iterable<Subscription> members) {
  final l10n = L10n.of(context);
  final parts = countByKind(members).entries.map((e) => e.key.count(l10n, e.value));
  return parts.isEmpty ? l10n.no_members_yet : parts.join(' · ');
}

class KindFilters extends StatelessWidget {
  final List<Subscription> subscriptions;
  final SubscriptionKind? chosen;
  final ValueChanged<SubscriptionKind?> onChosen;

  const KindFilters({super.key, required this.subscriptions, required this.chosen, required this.onChosen});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final counts = countByKind(subscriptions);
    // `.chip`s: hairline squares, the chosen one an ink plane
    Widget chip(String label, int count, SubscriptionKind? kind) => HalftoneChip(
      label: l10n.label_with_count(label, count),
      icon: kind?.icon,
      selected: chosen == kind,
      onTap: () => onChosen(kind),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: Wrap(
        spacing: 0,
        children: [
          chip(l10n.all, subscriptions.length, null),
          for (final kind in kindsToFilterBy(subscriptions, chosen)) chip(kind.label(l10n), counts[kind] ?? 0, kind),
        ],
      ),
    );
  }
}
