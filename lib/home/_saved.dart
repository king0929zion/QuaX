import 'package:quax/halftone/states.dart';
import 'dart:convert';

import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/refresh.dart';
import 'package:flutter/services.dart';
import 'package:flutter_triple/flutter_triple.dart';

import 'package:quax/client/client.dart';
import 'package:quax/constants.dart';
import 'package:quax/database/entities.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/profile/profile.dart';
import 'package:quax/saved/folder_picker.dart';
import 'package:quax/saved/liked_tweet_model.dart';
import 'package:quax/saved/saved_tab_order.dart';
import 'package:quax/saved/saved_tweet_folder_model.dart';
import 'package:quax/saved/saved_tweet_model.dart';
import 'package:quax/tweet/tweet.dart';
import 'package:quax/ui/errors.dart';
import 'package:pref/pref.dart';
import 'package:provider/provider.dart';
import 'package:quax/halftone/motion_art_r11.dart';

class SavedScreen extends StatefulWidget {
  final ScrollController scrollController;
  final bool? showTitle;

  const SavedScreen({super.key, required this.scrollController, this.showTitle});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> with AutomaticKeepAliveClientMixin<SavedScreen> {
  // Selected folder filter: savedTabAll, savedTabUnfiled, or a folder id.
  String _filter = savedTabAll;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();

    context.read<SavedTweetModel>().listSavedTweets();
    context.read<SavedTweetFolderModel>().listFolders();
    context.read<LikedTweetModel>().listLikedTweets();
  }

  // If the selected tab is no longer reachable (folder deleted elsewhere, or its
  // built-in tab was hidden in settings), fall back to "All".
  void _reconcileFilter(List<SavedTweetFolder> folders, {required bool showUnfiled, required bool showFavorites}) {
    var reachable = _filter == savedTabAll ||
        (_filter == savedTabUnfiled && showUnfiled && folders.isNotEmpty) ||
        (_filter == savedTabFavorites && showFavorites) ||
        folders.any((f) => f.id == _filter);
    if (reachable) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _filter = savedTabAll);
      }
    });
  }

  Future<void> _refresh() async {
    // Silent reload: keeps the current list on screen while the RefreshIndicator
    // spinner runs, and swaps in the fresh data only once it is ready.
    if (_filter == savedTabFavorites) {
      await context.read<LikedTweetModel>().refreshLikedTweets();
    } else {
      await context.read<SavedTweetModel>().refreshSavedTweets();
    }
  }

  Widget _buildEmptyState() {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            // `.empty`
            child: HalftoneEmpty(
              // Round 11: dots fall into a bookmark instead of the generic empty frame
              artwork: const HalftoneSavedEmptyArt(),
              title: L10n.of(context).saved,
              message: switch (_filter) {
                savedTabAll => L10n.of(context).you_have_not_saved_any_tweets_yet,
                savedTabFavorites => L10n.of(context).no_liked_posts_yet,
                _ => L10n.of(context).folder_is_empty,
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildList({required int itemCount, required SavedTweetTile Function(int) tileAt}) {
    return ListView.builder(
      controller: widget.scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: itemCount,
      itemBuilder: (context, index) => tileAt(index),
    );
  }

  List<SavedTweet> _applyFilter(List<SavedTweet> tweets) {
    switch (_filter) {
      case savedTabAll:
        return tweets;
      case savedTabUnfiled:
        return tweets.where((e) => e.folderId == null).toList();
      default:
        return tweets.where((e) => e.folderId == _filter).toList();
    }
  }

  Widget _buildFolderStrip() {
    var prefs = PrefService.of(context, listen: false);
    var showAll = prefs.get<bool>(optionSavedShowAllTab) ?? true;
    var showUnfiled = prefs.get<bool>(optionSavedShowUnfiledTab) ?? true;
    var showFavorites = prefs.get<bool>(optionSavedShowFavoritesTab) ?? true;
    var storedOrder = prefs.get<String>(optionSavedTabOrder);

    return ScopedBuilder<SavedTweetFolderModel, List<SavedTweetFolder>>(
      store: context.read<SavedTweetFolderModel>(),
      onState: (context, folders) {
        // Reconcile before the empty check, otherwise deleting the last folder would
        // leave `_filter` stranded on a now-deleted id (the strip returns early).
        _reconcileFilter(folders, showUnfiled: showUnfiled, showFavorites: showFavorites);

        // With no folders, only show the strip when the Favorites tab is available to
        // switch to — otherwise there is nothing to switch between (just "All").
        if (folders.isEmpty && !showFavorites) {
          return const SizedBox.shrink();
        }

        var options = <(String, String)>[];
        for (var token in orderedSavedTabs(folders, storedOrder)) {
          if (token == savedTabAll) {
            if (showAll) options.add((savedTabAll, L10n.of(context).all));
          } else if (token == savedTabUnfiled) {
            // "Unfiled" only makes sense with folders — otherwise it duplicates "All".
            if (showUnfiled && folders.isNotEmpty) {
              options.add((savedTabUnfiled, L10n.of(context).unfiled));
            }
          } else if (token == savedTabFavorites) {
            if (showFavorites) options.add((savedTabFavorites, L10n.of(context).favorites));
          } else {
            var matches = folders.where((f) => f.id == token);
            if (matches.isNotEmpty) options.add((token, matches.first.name));
          }
        }

        // `.ftabs` of the saved page: folders as text tabs with the sliding accent underline
        return HalftoneTextTabs<String>(
          options: options,
          value: _filter,
          onChanged: (value) => setState(() => _filter = value),
          onLongPress: (value, label) {
            if (value != savedTabAll && value != savedTabUnfiled && value != savedTabFavorites) {
              _showFolderMenu(value, label);
            }
          },
        );
      },
    );
  }

  Future<void> _showFolderMenu(String folderId, String label) async {
    var folderModel = context.read<SavedTweetFolderModel>();
    var matches = folderModel.state.where((f) => f.id == folderId);
    if (matches.isEmpty) {
      return;
    }
    var folder = matches.first;

    await HapticFeedback.lightImpact();
    if (!mounted) {
      return;
    }

    await showModalBottomSheet(
      context: context,
      sheetAnimationStyle: HalftoneMotionStyles.sheet(context),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HalftoneSheetHeader(title: label),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: const HalftoneIcon(Icons.edit_outlined),
              title: Text(L10n.of(sheetContext).rename),
              onTap: () {
                Navigator.pop(sheetContext);
                showCreateFolderDialog(context, folderModel, existing: folder);
              },
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: const HalftoneIcon(Icons.delete_outline),
              title: Text(L10n.of(sheetContext).delete),
              onTap: () async {
                Navigator.pop(sheetContext);
                var deleted = await showDeleteFolderDialog(context, folderModel, folder);
                if (deleted && mounted && _filter == folderId) {
                  setState(() => _filter = savedTabAll);
                }
              },
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: const HalftoneIcon(Icons.folder_copy_outlined),
              title: Text(L10n.of(sheetContext).manage_folders),
              onTap: () async {
                Navigator.pop(sheetContext);
                await Navigator.pushNamed(context, routeSavedFolders);
                if (mounted) {
                  setState(() {});
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedBody(SavedTweetModel model) {
    return ScopedBuilder<SavedTweetModel, List<SavedTweet>>.transition(
      store: model,
      onError: (_, e) => FullPageErrorWidget(
        error: e,
        stackTrace: null,
        prefix: (l10n) => l10n.unable_to_load_the_tweets,
        onRetry: () => model.listSavedTweets(),
      ),
      onLoading: (_) => HalftoneLoading.page(),
      onState: (_, data) {
        var filtered = _applyFilter(data);

        return HalftoneRefresh(
          onRefresh: _refresh,
          child: filtered.isEmpty
              ? _buildEmptyState()
              : _buildList(
                  itemCount: filtered.length,
                  tileAt: (i) => SavedTweetTile(id: filtered[i].id, content: filtered[i].content)),
        );
      },
    );
  }

  Widget _buildFavoritesBody() {
    var model = context.read<LikedTweetModel>();

    return ScopedBuilder<LikedTweetModel, List<LikedTweet>>.transition(
      store: model,
      onError: (_, e) => FullPageErrorWidget(
        error: e,
        stackTrace: null,
        prefix: (l10n) => l10n.unable_to_load_the_tweets,
        onRetry: () => model.listLikedTweets(),
      ),
      onLoading: (_) => HalftoneLoading.page(),
      onState: (_, data) => HalftoneRefresh(
        onRefresh: _refresh,
        child: data.isEmpty
            ? _buildEmptyState()
            : _buildList(
                itemCount: data.length,
                tileAt: (i) => SavedTweetTile(id: data[i].id, content: data[i].content)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    var model = context.read<SavedTweetModel>();

    var prefs = PrefService.of(context, listen: false);

    final actions = [
      IconButton(
          icon: const HIcon(HIcons.folder, size: 22),
          tooltip: L10n.current.manage_folders,
          onPressed: () async {
            await Navigator.pushNamed(context, routeSavedFolders);
            if (mounted) {
              setState(() {});
            }
          }),
      IconButton(
          icon: HIcon(HIcons.settings, size: 22, semanticLabel: L10n.current.settings),
          onPressed: () async {
            Navigator.pushNamed(context, routeSettings);
          })
    ];

    return ExtendedNestedScrollView(
      controller: widget.scrollController,
      onlyOneScrollInBody: true,
      pinnedHeaderSliverHeightBuilder: () =>
          widget.showTitle != false ? HalftoneLargeTitleSliver.pinnedHeight(context) : 0,
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          if (widget.showTitle != false)
            HalftoneLargeTitleSliver(
              title: L10n.current.saved,
              meta: _SavedMeta(model: model),
              actions: actions,
            )
        ];
      },
      body: MultiProvider(
        providers: [
          ChangeNotifierProvider<TweetContextState>(
              create: (_) => TweetContextState(prefs.get(optionTweetsHideSensitive))),
        ],
        child: Column(
          children: [
            _buildFolderStrip(),
            Expanded(
              child: _filter == savedTabFavorites ? _buildFavoritesBody() : _buildSavedBody(model),
            ),
          ],
        ),
      ),
    );
  }
}

/// `.meta` of the saved page: the number of saved posts in accent.
class _SavedMeta extends StatelessWidget {
  final SavedTweetModel model;

  const _SavedMeta({required this.model});

  @override
  Widget build(BuildContext context) {
    return ScopedBuilder<SavedTweetModel, List<SavedTweet>>(
      store: model,
      onState: (context, data) => HalftoneMeta(accent: '${data.length}', text: L10n.of(context).saved),
      onLoading: (context) => HalftoneMeta(text: L10n.of(context).saved),
      onError: (context, _) => HalftoneMeta(text: L10n.of(context).saved),
    );
  }
}

class SavedTweetTile extends StatelessWidget {
  final String id;
  final String? content;

  const SavedTweetTile({super.key, required this.id, this.content});

  @override
  Widget build(BuildContext context) {
    var content = this.content;
    if (content == null) {
      // The tweet is probably too big to fit inside the cursor and has been removed from the result set
      return SavedTweetTooLarge(id: id);
    }

    var tweet = TweetWithCard.fromJson(jsonDecode(content));

    return TweetTile(key: Key(tweet.idStr!), tweet: tweet, clickable: true);
  }
}

class SavedTweetTooLarge extends StatelessWidget {
  final String id;

  const SavedTweetTooLarge({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: HalftoneIcon(Icons.error_outline, color: Halftone.of(context).accent),
              title: Text(L10n.current.oops_something_went_wrong),
              subtitle: Text(L10n.current.saved_tweet_too_large),
            ),
          ],
        ),
      ),
    );
  }
}

class SavedTweetTooLargeException implements Exception {
  final String id;

  SavedTweetTooLargeException(this.id);

  @override
  String toString() {
    return 'The saved tweet with the ID $id was too large';
  }
}
