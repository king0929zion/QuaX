import 'dart:async';
import 'dart:ui' as ui;
import 'dart:io' show Platform;
import 'package:auto_direction/auto_direction.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:quax/halftone/motion_art.dart';
import 'package:quax/halftone/haptics.dart';
import 'package:quax/halftone/strings.dart';
import 'package:quax/tweet/action_row.dart';
import 'package:quax/tweet/mute_filter.dart';
import 'package:quax/tweet/text_spacing.dart';
import 'package:dart_twitter_api/twitter_api.dart' show Media;
import 'package:quax/client/client.dart';
import 'package:quax/community/community_screen.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/import_data_model.dart';
import 'package:quax/profile/profile.dart';
import 'package:quax/saved/folder_picker.dart';
import 'package:quax/search/search.dart';
import 'package:quax/search/search_filters.dart';
import 'package:quax/saved/liked_tweet_model.dart';
import 'package:quax/tweet/_like_button.dart';
import 'package:quax/saved/saved_tweet_model.dart';
import 'package:quax/status.dart';
import 'package:quax/tweet/_expandable_tweet_text.dart';
import 'package:quax/tweet/_card.dart';
import 'package:quax/tweet/_media.dart';
import 'package:quax/tweet/_more_actions_sheet.dart';
import 'package:quax/tweet/tweet_action_display.dart';
import 'package:quax/tweet/tweet_actions.dart';
import 'package:quax/tweet/unavailable_tweet.dart';
import 'package:quax/article/article.dart';
import 'package:quax/ui/dates.dart';
import 'package:quax/ui/errors.dart';
import 'package:quax/user.dart';
import 'package:quax/ui/link_style.dart';
import 'package:quax/utils/rich_text.dart';
import 'package:quax/utils/clipboard.dart';
import 'package:quax/utils/urls.dart';
import 'package:quax/utils/translation.dart';
import 'package:intl/intl.dart';
import 'package:quax/ui/locale_fallback.dart';
import 'package:logging/logging.dart';
import 'package:pref/pref.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:quax/halftone/motion_art_r11.dart';

/// Footer buttons should feel flat: no ripple and no pressed/hover background.
/// Round 11: the counted buttons (reply, repost, like, views) of a feed post, 3px tighter a side than
/// [footerButtonStyle] so reply · repost · like · views · save fit a 360dp phone.
const footerCountedStyle = ButtonStyle(
  overlayColor: WidgetStatePropertyAll(Colors.transparent),
  splashFactory: NoSplash.splashFactory,
  padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 5)),
  minimumSize: WidgetStatePropertyAll(Size(40, 44)),
);

const footerButtonStyle = ButtonStyle(
  overlayColor: WidgetStatePropertyAll(Colors.transparent),
  splashFactory: NoSplash.splashFactory,
  // Tighter than the 12px of the theme so the default action row fits a phone's width
  padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)),
  minimumSize: WidgetStatePropertyAll(Size(40, 44)),
);

class TweetTile extends StatefulWidget {
  final bool clickable;
  final String? currentUsername;
  final TweetWithCard tweet;
  final bool isPinned;
  final bool isThread;
  final bool isQuotedTweet;

  // Whether to draw a connector line above/below the avatar, linking this tile to the
  // previous/next tweet of the same thread.
  final bool threadConnectTop;
  final bool threadConnectBottom;

  final bool tweetOpened;

  /// Draws the tile as the opened tweet of a detail page (`.dt`): larger text,
  /// the stamp and stats rows, the spread action row.
  final bool detail;
  final bool addSeparator;
  final bool isBirdwatchQuote;
  final int initialMediaIndex;

  const TweetTile(
      {super.key,
      required this.clickable,
      this.currentUsername,
      required this.tweet,
      this.isPinned = false,
      this.isThread = false,
      this.tweetOpened = false,
      this.detail = false,
      this.addSeparator = true,
      this.isQuotedTweet = false,
      this.isBirdwatchQuote = false,
      this.threadConnectTop = false,
      this.threadConnectBottom = false,
      this.initialMediaIndex = 0});

  @override
  TweetTileState createState() => TweetTileState();
}

class TweetTileState extends State<TweetTile> with SingleTickerProviderStateMixin {
  static final log = Logger('TweetTile');

  bool get clickable => widget.clickable;
  String? get currentUsername => widget.currentUsername;
  TweetWithCard get tweet => widget.tweet;
  bool get isPinned => widget.isPinned;
  bool get isThread => widget.isThread;
  bool get isQuotedTweet => widget.isQuotedTweet;
  bool get addSeparator => widget.addSeparator;
  bool get isBirdwatchQuote => widget.isBirdwatchQuote;

  TranslationStatus _translationStatus = TranslationStatus.original;

  /// Round 11: how many translations arrived while this post was on screen; each plays the translate mark once.
  int _translations = 0;

  List<RichTextPart> _originalParts = [];
  List<RichTextPart> _displayParts = [];
  List<RichTextPart> _translatedParts = [];

  bool _isInitialized = false;

  final GlobalKey _globalKey = GlobalKey(); // needed for "share tweet as image"

  late int _mediaIndex = widget.initialMediaIndex;

  bool get _detail => widget.detail && !widget.isQuotedTweet;

  @override
  void didUpdateWidget(TweetTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A list can give this tile another tweet when it reuses it
    if (oldWidget.tweet.idStr != widget.tweet.idStr) {
      _translationStatus = TranslationStatus.original;
      _translatedParts = [];
      _mediaIndex = widget.initialMediaIndex;
      _originalParts = _displayParts = _tweetParts();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_isInitialized) {
      _originalParts = _displayParts = _tweetParts();
      _isInitialized = true;
    }
  }

  List<RichTextPart> _tweetParts() {
    // An unavailable post is drawn as such, often without any text to prepare
    if (tweet.isTombstone ?? false) {
      return [];
    }

    // Get the text to display from the actual tweet, i.e. the retweet if there is one, otherwise we end up with "RT @" crap in our text
    var actualTweet = tweet.retweetedStatusWithCard ?? tweet;
    // get the longest tweet between legacy (still used most of the time) and noteText (mostly ny premium users?)
    var tweetTextFinal = actualTweet.noteText ?? actualTweet.fullText ?? actualTweet.text!;
    var entitiesFinal = actualTweet.noteEntities ?? actualTweet.entities;

    return buildRichText(context, tweetTextFinal, entitiesFinal, cardUrl: actualTweet.card?['url'] as String?);
  }

  Future<void> onClickTranslate(BuildContext context, Locale locale) async {
    // If we've already translated this text before, use those results instead of translating again
    if (_translatedParts.isNotEmpty) {
      return setState(() {
        _displayParts = _translatedParts;
        _translationStatus = TranslationStatus.translated;
        _translations++;
      });
    }

    setState(() {
      _translationStatus = TranslationStatus.translating;
    });

    var originalText = _originalParts.map((e) => e.toString()).toList();
    var res = await TranslationAPI.translate(locale, tweet.idStr!, originalText, tweet.lang ?? "");
    if (res.success) {
      if (!context.mounted) return;
      final List<RichTextPart> translatedParts =
        buildRichText(context, res.body['result']['text'], res.body['result']['entities']);

      // We cache the translated parts in a property in case the user swaps back and forth
      return setState(() {
        _displayParts = translatedParts;
        _translatedParts = translatedParts;
        _translationStatus = TranslationStatus.translated;
        _translations++;
      });
    } else {
      return showTranslationError(res.errorMessage ?? 'An unknown error occurred while translating');
    }
  }

  void showTranslationError(String message) {
    setState(() {
      _translationStatus = TranslationStatus.translationFailed;
    });

    showSnackBar(context, icon: '💥', message: message);
  }

  Future<void> onClickShowOriginal() async {
    setState(() {
      _displayParts = _originalParts;
      _translationStatus = TranslationStatus.original;
    });
  }

  bool _hasVisibleText() => _displayParts.any((part) => (part.plainText ?? part.entity!.toPlainText()).trim().isNotEmpty);

  void onClickOpenTweet(TweetWithCard tweet) {
    Navigator.pushNamed(context, routeStatus,
        arguments: StatusScreenArguments(
            id: tweet.idStr!, username: tweet.user!.screenName!, tweetOpened: true, initialTweet: tweet));
  }

  void _openQuotes(TweetWithCard tweet) {
    Navigator.pushNamed(context, routeSearch,
        arguments: SearchArguments(SearchTab.top, filters: SearchFilters(quotedTweetId: tweet.idStr)));
  }

  IconButton _createFooterIconButton(IconData icon, String label, [Color? color, double? fill, Function()? onPressed]) {
    return IconButton(
      icon: HalftoneIcon(
        icon,
        fill: fill,
        semanticLabel: label,
      ),
      color: color ?? Halftone.of(context).mute,
      iconSize: _detail ? 22 : 20,
      onPressed: onPressed,
      style: footerButtonStyle,
    );
  }

  /// Shows a one-time hint teaching the long-press-to-file gesture after the first save.
  void _maybeShowFolderHint(BuildContext context) {
    var prefs = PrefService.of(context, listen: false);
    if (prefs.get<bool>(optionSavedFolderHintShown) ?? false) {
      return;
    }

    prefs.set(optionSavedFolderHintShown, true);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.of(context).long_press_folder_hint)));
  }

  /// Shows a one-time notice, on the very first like, that likes never leave the device.
  void _maybeShowLikeToast(BuildContext context) {
    var prefs = PrefService.of(context, listen: false);
    if (prefs.get<bool>(optionLikedFirstToastShown) ?? false) {
      return;
    }

    prefs.set(optionLikedFirstToastShown, true);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(L10n.of(context).likes_stay_on_device_notice),
      duration: const Duration(seconds: 6),
    ));
  }

  TextButton _createFooterTextButton(IconData icon, String name, String label, [Color? color, Function()? onPressed]) {
    // `.act`: 44px target, glyph + tabular mono count that rolls when it changes
    return TextButton.icon(
      icon: HalftoneIcon(icon, size: _detail ? 22 : 20, color: color, semanticLabel: name),
      onPressed: onPressed,
      label: HRoll(label, style: HalftoneType.mono(color ?? Halftone.of(context).mute, size: 12, weight: FontWeight.w500)),
      style: _detail ? footerButtonStyle : footerCountedStyle,
    );
  }

  Widget _buildTranslateButton(Locale locale) {
    switch (_translationStatus) {
      case TranslationStatus.original:
        return _createFooterIconButton(Icons.translate, L10n.of(context).translate, buttonsColor(context), null,
            () async => onClickTranslate(context, locale));
      case TranslationStatus.translating:
        return const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: HalftoneDotRing(size: 18),
        );
      case TranslationStatus.translationFailed:
        return _createFooterIconButton(
            Icons.translate,
            L10n.of(context).translate,
            Halftone.of(context).accent,
            null,
            () async => onClickTranslate(context, locale));
      case TranslationStatus.translated:
        // Round 11: dots orbit the icon and settle as a red square in its corner while the translation shows
        return Stack(alignment: Alignment.center, children: [
          _createFooterIconButton(Icons.translate, L10n.of(context).show_original, Halftone.of(context).ink, 1,
              () async => onClickShowOriginal()),
          IgnorePointer(
            child: ExcludeSemantics(
              child: HTranslateMark(
                  key: ValueKey('translated-$_translations'),
                  translated: true,
                  play: _translations > 0,
                  size: _detail ? 22 : 20),
            ),
          ),
        ]);
    }
  }

  Widget _buildFooterBar(_FooterData data) {
    final config = parseTweetActions(PrefService.of(context).get<String>(optionTweetActions));
    final menuActions = config.disabled.where(data.fitsMenu).toList();
    // Round 9: the menu always offers to mute the author, so "more" stays whenever it is enabled and the author is known
    final canMute = data.tweet.user?.screenName != null;
    final actions = config.enabled
        .where(data.isAvailable)
        .where((a) => a != TweetAction.more || menuActions.isNotEmpty || canMute);

    final buttons = actions.map((a) => _buildFooterAction(a, data, menuActions)).toList();
    if (_detail && !data.isArticle) {
      // `.dact`: the detail page spreads the actions across a hairline-bounded row
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Halftone.of(context).line))),
        child: LayoutBuilder(builder: (context, c) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: c.maxWidth),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: buttons),
            ),
          );
        }),
      );
    }
    // `.acts{margin:2px 0 0 -10px}`: the first glyph sits on the text axis. Round 11: an action straddling the right
    // edge is ghosted whole instead of being cut mid-glyph (see HalftoneActionRow), and the counted buttons are a
    // little tighter in feeds so the save icon fits a 360dp phone.
    return Container(
      alignment: Alignment.centerLeft,
      margin: const EdgeInsets.only(top: 2),
      child: HalftoneActionRow(children: buttons),
    );
  }

  Widget _buildFooterAction(TweetAction action, _FooterData data, List<TweetAction> menuActions) {
    final color = buttonsColor(context);
    final icon = tweetActionIcon(action);
    final label = tweetActionLabel(context, action);

    return switch (action) {
      TweetAction.reply || TweetAction.retweet || TweetAction.views =>
        _createFooterTextButton(
            icon, label, _detail ? '' : data.count(action) ?? '', color, _actionCallback(action, data)),
      TweetAction.like => _buildLikeButton(data),
      TweetAction.bookmark => _buildBookmarkButton(data.tweet),
      TweetAction.translate => _buildTranslateButton(data.locale),
      TweetAction.more => _createFooterIconButton(icon, label, color, null, () => _showMoreActions(data, menuActions)),
      _ => _createFooterIconButton(icon, label, color, null, _actionCallback(action, data)),
    };
  }

  VoidCallback? _actionCallback(TweetAction action, _FooterData data) => switch (action) {
        TweetAction.reply => () => onClickOpenTweet(data.tweet),
        TweetAction.retweet => () => _openQuotes(data.tweet),
        TweetAction.views || TweetAction.more => null,
        TweetAction.like => () => _toggleLike(data.tweet),
        TweetAction.bookmark => () => _toggleSave(data.tweet),
        TweetAction.share => () => _showShareSheet(data),
        TweetAction.translate => () => _translationStatus == TranslationStatus.translated
            ? onClickShowOriginal()
            : onClickTranslate(context, data.locale),
        TweetAction.copyLink => () => copyToClipboard(context, data.link, L10n.of(context).link_copied),
        TweetAction.copyText => () => copyToClipboard(context, data.tweetText, L10n.of(context).text_copied),
        TweetAction.download => () => _downloadCurrentMedia(data.tweet),
        TweetAction.downloadAll => () => downloadAllTweetMedia(context, data.media, data.tweet.user!.screenName!),
      };

  /// Opens the community the post was posted in. Hidden in that community, where every post would show it.
  Widget? _communityBadge(String? communityId) {
    if (communityId == null) return null;
    final opened = ModalRoute.of(context)?.settings.arguments;
    if (opened is CommunityScreenArguments && opened.id == communityId) return null;

    return _TweetTileLeading(
      onTap: () => Navigator.pushNamed(context, routeCommunity, arguments: CommunityScreenArguments(communityId)),
      icon: Icons.groups,
      children: [TextSpan(text: L10n.of(context).community, style: Theme.of(context).textTheme.bodySmall)],
    );
  }

  IconData _menuIcon(TweetAction action, TweetWithCard tweet) => switch (action) {
        TweetAction.like when context.read<LikedTweetModel>().isLiked(tweet.idStr!) => Icons.favorite,
        TweetAction.bookmark when context.read<SavedTweetModel>().isSaved(tweet.idStr!) => Icons.bookmark,
        _ => tweetActionIcon(action),
      };

  void _showMoreActions(_FooterData data, List<TweetAction> actions) {
    final handle = data.tweet.user?.screenName;
    showMoreActionsSheet(context, [
      ...actions.map((a) => MoreActionsEntry(
          icon: _menuIcon(a, data.tweet),
          label: tweetActionLabel(context, a),
          count: data.count(a),
          onTap: _actionCallback(a, data))),
      if (handle != null)
        MoreActionsEntry(
            icon: Icons.volume_off,
            label: HalftoneStrings.of(context).muteAuthor(handle),
            onTap: () => muteAuthor(context, handle)),
    ]);
  }

  Widget _buildLikeButton(_FooterData data) {
    return Consumer<LikedTweetModel>(builder: (context, likedModel, child) {
      var isLiked = likedModel.isLiked(data.tweet.idStr!);

      return LikeButton(
        isLiked: isLiked,
        label: data.count(TweetAction.like) ?? '',
        color: isLiked ? Halftone.of(context).accent : buttonsColor(context),
        onPressed: () => _toggleLike(data.tweet),
        compact: !_detail,
      );
    });
  }

  Future<void> _toggleLike(TweetWithCard tweet) async {
    unawaited(HalftoneHaptics.light());
    final likedModel = context.read<LikedTweetModel>();
    final isLiked = likedModel.isLiked(tweet.idStr!);
    if (isLiked) {
      await likedModel.unlikeTweet(tweet.idStr!);
    } else {
      await likedModel.likeTweet(tweet.idStr!, tweet.user?.idStr, tweet.toJson());
    }
    if (!mounted) {
      return;
    }
    setState(() {});
    if (!isLiked) {
      _maybeShowLikeToast(context);
    }
  }

  Widget _buildBookmarkButton(TweetWithCard tweet) {
    return Consumer<SavedTweetModel>(builder: (context, model, child) {
      var isSaved = model.isSaved(tweet.idStr!);
      var button = isSaved
          ? _createFooterIconButton(Icons.bookmark, L10n.of(context).remove_from_saved,
              Halftone.of(context).ink, 1, () => _toggleSave(tweet))
          : _createFooterIconButton(
              Icons.bookmark_border, L10n.of(context).save, buttonsColor(context), 0, () => _toggleSave(tweet));

      return MergeSemantics(
        child: GestureDetector(
          onLongPress: () async {
            await showSaveToFolderSheet(context,
                tweetId: tweet.idStr!, userId: tweet.user?.idStr, content: tweet.toJson());
            if (mounted) {
              setState(() {});
            }
          },
          child: HTick(active: isSaved, drops: true, child: button),
        ),
      );
    });
  }

  Future<void> _toggleSave(TweetWithCard tweet) async {
    unawaited(HalftoneHaptics.light());
    final model = context.read<SavedTweetModel>();
    final isSaved = model.isSaved(tweet.idStr!);
    if (isSaved) {
      await model.deleteSavedTweet(tweet.idStr!);
    } else {
      await model.saveTweet(tweet.idStr!, tweet.user?.idStr, tweet.toJson());
    }
    if (!mounted) {
      return;
    }
    setState(() {});
    if (!isSaved) {
      _maybeShowFolderHint(context);
    }
  }

  Future<void> _downloadCurrentMedia(TweetWithCard tweet) {
    final media = tweet.extendedEntities!.media!;
    return downloadTweetMedia(context, media[_mediaIndex.clamp(0, media.length - 1)], tweet.user!.screenName!);
  }

  void _showShareSheet(_FooterData data) {
    createSheetButton(title, icon, onTap) => ListTile(
          onTap: onTap,
          leading: HalftoneIcon(icon),
          title: Text(title),
          shape: Border(bottom: BorderSide(color: Halftone.of(context).line)),
        );

    showModalBottomSheet(
        context: context,
        sheetAnimationStyle: HalftoneMotionStyles.sheet(context),
        builder: (context) {
          return SafeArea(
              child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HalftoneSheetHeader(title: L10n.of(context).share),
              if (!data.isArticle)
                createSheetButton(
                  L10n.of(context).share_tweet_content,
                  Icons.text_snippet,
                  () async {
                    SharePlus.instance.share(ShareParams(text: data.tweetText));
                    Navigator.pop(context);
                  },
                ),
              createSheetButton(
                  data.isArticle ? L10n.of(context).share_article_link : L10n.of(context).share_tweet_link, Icons.link,
                  () async {
                SharePlus.instance.share(ShareParams(text: data.link));
                Navigator.pop(context);
              }),
              if (!data.isArticle)
                createSheetButton(L10n.of(context).share_tweet_content_and_link, Icons.add_link, () async {
                  SharePlus.instance.share(ShareParams(text: '${data.tweetText}\n\n${data.link}'));
                  Navigator.pop(context);
                }),
              createSheetButton(
                  data.isArticle ? L10n.of(context).share_article_as_image : L10n.of(context).share_tweet_as_image,
                  Icons.screenshot, () async {
                Uint8List? imgBytes = await captureWidget();
                if (imgBytes != null) {
                  SharePlus.instance.share(ShareParams(files: [XFile.fromData(imgBytes, mimeType: 'image/png')]));
                }
                if (context.mounted) {
                  Navigator.pop(context);
                }
              }),
              createSheetButton(
                L10n.of(context).cancel,
                Icons.close,
                () => Navigator.pop(context),
              )
            ],
          ));
        });
  }

  /// `.act` colour: the Halftone mute.
  Color? buttonsColor(BuildContext c) => Halftone.of(c).mute;

  Widget _buildUnavailableQuote(TweetWithCard tweet) {
    final permalink = Uri.tryParse(tweet.quotedStatusPermalink?.expanded ?? '');
    final screenName = permalink == null ? null : parsePostLink(permalink)?.screenName;
    return UnavailableTweetCard(
      reason: tweet.quotedStatusWithCard?.text,
      screenName: screenName,
      id: tweet.quotedStatusIdStr,
      margin: EdgeInsets.zero,
    );
  }

  Future<Uint8List?> captureWidget() async {
    if (_globalKey.currentContext == null) {
      return null;
    }
    final RenderRepaintBoundary boundary = _globalKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
    final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      return null;
    }
    final Uint8List pngBytes = byteData.buffer.asUint8List();

    return pngBytes;
  }

  @override
  Widget build(BuildContext context) {
    final prefs = PrefService.of(context, listen: false);

    var shareBaseUrl = shareBaseUrlOf(prefs);

    TweetWithCard tweet = this.tweet.retweetedStatusWithCard == null ? this.tweet : this.tweet.retweetedStatusWithCard!;

    // If the user is on a profile, all the shown tweets are from that profile, so it makes no sense to hide it
    final isTweetOnSameProfile =
        currentUsername != null && tweet.user != null && currentUsername == tweet.user!.screenName;
    final hideAuthorInformation = !isTweetOnSameProfile && prefs.get(optionNonConfirmationBiasMode);

    var numberFormat = NumberFormat.compact(locale: formattingLocale());
    var theme = Theme.of(context);

    if (tweet.isTombstone ?? false) {
      return UnavailableTweetCard(reason: tweet.text);
    }

    Widget media = Container();
    if (tweet.extendedEntities?.media != null && tweet.extendedEntities!.media!.isNotEmpty) {
      // `.media`: a soft plane with an inset hairline, 10px under the text
      media = Container(
        margin: const EdgeInsets.only(top: 10),
        foregroundDecoration: BoxDecoration(border: Border.all(color: Halftone.of(context).line)),
        color: Halftone.of(context).soft,
        child: TweetMedia(
        sensitive: tweet.possiblySensitive,
        media: tweet.extendedEntities!.media!,
        username: tweet.user!.screenName!,
        initialMediaIndex: widget.initialMediaIndex,
        tweetId: tweet.idStr,
        onPageChanged: (index) => _mediaIndex = index,
      ));
    }

    Widget retweetBanner = Container();
    if (this.tweet.retweetedStatusWithCard != null) {
      retweetBanner = _TweetTileLeading(
        icon: Icons.repeat,
        onTap: () => Navigator.pushNamed(context, routeProfile,
            arguments: ProfileScreenArguments.fromScreenName(this.tweet.user!.screenName!, null)),
        children: [
          TextSpan(
              text: L10n.of(context)
                  .this_tweet_user_name_retweeted(this.tweet.user!.name!, createRelativeDate(this.tweet.createdAt!)),
              style: theme.textTheme.bodySmall)
        ],
      );

    }

    Widget replyToTile = Container();
    var replyTo = tweet.inReplyToScreenName;
    if (replyTo != null) {
      replyToTile = _TweetTileLeading(
        onTap: () {
          var replyToId = tweet.inReplyToStatusIdStr;
          if (replyToId == null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(
                L10n.of(context).sorry_the_replied_tweet_could_not_be_found,
              ),
            ));
          } else {
            Navigator.pushNamed(context, routeStatus,
                arguments: StatusScreenArguments(id: replyToId, username: replyTo));
          }
        },
        icon: Icons.reply,
        children: [
          TextSpan(text: '${L10n.of(context).replying_to} ', style: theme.textTheme.bodySmall),
          TextSpan(text: '@$replyTo', style: theme.textTheme.bodySmall!.copyWith(fontWeight: FontWeight.bold)),
        ],
      );
    }

    var tweetText = tweet.fullText ?? tweet.text;
    if (tweetText == null) {
      return Text(L10n.of(context).the_tweet_did_not_contain_any_text_this_is_unexpected);
    }

    if (isBirdwatchQuote) {
      // `.xcard`: an ink rule on top and an accent mono label
      return DecoratedBox(
          decoration: BoxDecoration(border: Border(top: BorderSide(color: Halftone.of(context).ink))),
          child: Container(
            // Fill the width so both RTL and LTR text are displayed correctly
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(0, 10, 0, 2),
              child: Column(
                  children: [
                    Container(
                      alignment: Alignment.centerLeft,
                      child: RichText(
                        text: TextSpan(children: [
                          WidgetSpan(
                              child: HalftoneIcon(Icons.group_rounded, size: 13, color: Halftone.of(context).accent),
                              alignment: PlaceholderAlignment.middle
                          ),
                          const WidgetSpan(child: SizedBox(width: 6)),
                          TextSpan(
                            text: L10n
                                .of(context)
                                .community_notes_header,
                            style: HalftoneType.label(Halftone.of(context).accent, tracking: .08),
                          )
                        ]),
                      ),
                    ),
                    SizedBox(height: 6),
                    AutoDirection(
                        text: tweetText,
                        child: SelectableText.rich(
                          TextSpan(children: displayRichText(_displayParts, linkStyle(context))),
                        )
                    ),
                  ]
              )
          )
      );
    }

    var birdwatchQuoted = Container();
    if (tweet.birdwatchQuotedStatus != null) {
      birdwatchQuoted = Container(
        margin: const EdgeInsets.only(top: 10),
        child: TweetTile(
          clickable: false,
          tweet: tweet.birdwatchQuotedStatus!,
          isBirdwatchQuote: true,
        ),
      );
    }

    var quotedTweet = Container();

    // don't display a nested quoted tweet if we are already building a quoted tweet
    if (!isQuotedTweet && (tweet.isQuoteStatus ?? false)) {
      final quoted = tweet.quotedStatusWithCard;
      final Widget quotedContent = quoted != null && !(quoted.isTombstone ?? false)
          ? TweetTile(
              clickable: true,
              tweet: quoted,
              currentUsername: currentUsername,
              addSeparator: false,
              isQuotedTweet: true,
            )
          : _buildUnavailableQuote(tweet);
      quotedTweet = Container(
        decoration: BoxDecoration(border: Border.all(color: Halftone.of(context).line)),
        margin: const EdgeInsets.only(top: 10),
        child: quotedContent,
      );
    }

    // Only create the tweet content if the tweet contains text
    Widget content = Container();

    if (tweet.displayTextRange![1] != 0 && _hasVisibleText()) {
      // `.tx`: 15px/1.55 (20px/1.5 on the detail page)
      content = Container(
          // Fill the width so both RTL and LTR text are displayed correctly
          width: double.infinity,
          padding: EdgeInsets.only(top: _detail ? 14 : 3, bottom: 2),
          child: AutoDirection(
            text: tweetText,
            child: DefaultTextStyle.merge(
             style: _detail
                 ? HalftoneType.body(Halftone.of(context).ink,
                         size: 20, height: tweetLineHeight(PrefService.of(context), 1.5))
                     .copyWith(letterSpacing: -.1)
                 : HalftoneType.body(Halftone.of(context).ink,
                     size: isQuotedTweet ? 14 : 15, height: tweetLineHeight(PrefService.of(context), 1.55)),
             child: ExpandableTweetText(
              textSpans: displayRichText(_displayParts, linkStyle(context)),
              onTap: () => !widget.tweetOpened ? onClickOpenTweet(tweet) : null,
              maxLines: PrefService.of(context).get(alwaysShowFullTweetContents) ? null : 8,
            ),
          )));
    }

    var localeStr = PrefService.of(context).get<String>(optionLocale);
    final isSystemLocale = (localeStr ?? optionLocaleDefault) == optionLocaleDefault;
    if (isSystemLocale) {
      localeStr = Platform.localeName;
    }

    final splitLocale = localeStr!.split(RegExp(r'[-_]'));
    late Locale locale;
    if (splitLocale.length == 1) {
      locale = Locale(splitLocale[0]);
    } else {
      locale = Locale(splitLocale[0], splitLocale[1]);
    }

    final footerBar = _buildFooterBar(_FooterData(
        tweet: tweet,
        tweetText: tweetText,
        shareBaseUrl: shareBaseUrl,
        locale: locale,
        numberFormat: numberFormat,
        isArticle: tweet.article != null));

    Widget article = Container();
    if (tweet.article != null) {
      article = ArticleWidget(
        article: tweet.article!,
        expand: widget.tweetOpened,
        onTap: () => onClickOpenTweet(tweet),
        bottomBar: widget.tweetOpened ? footerBar : null,
        padding: const EdgeInsets.only(top: 14),
      );
    }

    DateTime? createdAt;
    if (tweet.createdAt != null) {
      createdAt = tweet.createdAt;
    }

    // `.av`: square and flat; 36px in lists, 44px on the detail page
    final avatarSize = _detail ? 44.0 : (isQuotedTweet ? 20.0 : 36.0);
    final avatar = hideAuthorInformation
        ? SizedBox.square(dimension: avatarSize, child: ColoredBox(color: Halftone.of(context).soft))
        : UserAvatar(uri: tweet.user!.profileImageUrlHttps, size: avatarSize);

    void onTapProfile() {
      // If the tweet is by the currently-viewed profile, don't allow clicks as it doesn't make sense
      if (currentUsername != null && tweet.user!.screenName!.endsWith(currentUsername!)) {
        return;
      }
      Navigator.pushNamed(context, routeProfile,
          arguments: ProfileScreenArguments(tweet.user!.idStr, tweet.user!.screenName, null));
    }

    final h = Halftone.of(context);
    final timestamp = createdAt == null
        ? null
        : DefaultTextStyle(
            style: HalftoneType.mono(h.mute, size: 11.5),
            maxLines: 1,
            child: Timestamp(timestamp: createdAt, absoluteTimestamp: prefs.get(optionUseAbsoluteTimestamp)));

    // `.who`: name in display 700, handle muted, time in mono pushed to the end
    final titleRow = Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      if (!hideAuthorInformation) ...[
        Flexible(
          flex: 3,
          child: Text(tweet.user!.name!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HalftoneType.title(h.ink, size: _detail ? 16 : 14.5)),
        ),
        if (tweet.user!.verified ?? false) ...[
          const SizedBox(width: 4),
          HalftoneIcon(Icons.verified, size: 14, color: h.accent),
        ],
        if (!_detail) ...[
          const SizedBox(width: 8),
          Flexible(
            flex: 2,
            child: Text('@${tweet.user!.screenName!}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: HalftoneType.body(h.mute, size: 12.5, height: 1.2)),
          ),
        ],
      ],
      if (!_detail) ...[
        const Spacer(),
        if (timestamp != null) Padding(padding: const EdgeInsets.only(left: 8), child: timestamp),
      ],
    ]);

    final subtitleRow = Row(
      mainAxisAlignment: hideAuthorInformation ? MainAxisAlignment.end : MainAxisAlignment.spaceBetween,
      children: [
        // Twitter name
        if (!hideAuthorInformation) ...[
          Flexible(
              child: Text('@${tweet.user!.screenName!}',
                  overflow: TextOverflow.ellipsis, style: HalftoneType.mono(h.mute, size: 12))),
          const SizedBox(width: 4),
        ],
        ?timestamp,
      ],
    );

    final headerTile = Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTapProfile,
        child: _detail
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [titleRow, subtitleRow])
            : titleRow,
      ),
    );

    final pinnedBadge = isPinned
        ? _TweetTileLeading(icon: Icons.push_pin, children: [
            TextSpan(text: L10n.of(context).pinned_tweet, style: theme.textTheme.bodySmall)
          ])
        : null;
    final communityBadge = _communityBadge(tweet.communityId);
    final threadBadge = isThread
        ? _TweetTileLeading(icon: Icons.forum, children: [
            TextSpan(text: L10n.of(context).thread, style: theme.textTheme.bodySmall)
          ])
        : null;

    final bodyChildren = <Widget>[
      if (tweet.article == null) content,
      if (tweet.isSubscriberPreview) _SubscriberPreviewNotice(screenName: tweet.user?.screenName ?? ''),
      media,
      quotedTweet,
      TweetCard(tweet: tweet, card: tweet.card),
      birdwatchQuoted,
      article,
      if (_detail && tweet.article == null)
        _DetailStats(tweet: tweet, numberFormat: numberFormat, absolute: createdAt),
      footerBar,
    ];

    final isThreadTile = widget.threadConnectTop || widget.threadConnectBottom;

    if (isThreadTile) {
      return Consumer<ImportDataModel>(
          builder: (context, model, child) => RepaintBoundary(
              key: _globalKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  retweetBanner,
                  if (!widget.threadConnectTop) replyToTile,
                  ?pinnedBadge,
                  ?communityBadge,
                  ?threadBadge,
                  _buildThreadBody(
                      theme,
                      avatar,
                      Padding(
                        padding: const EdgeInsets.only(left: 12, right: 16, top: 14, bottom: 0),
                        child: headerTile,
                      ),
                      bodyChildren,
                      indentBody: widget.threadConnectBottom,
                      onTapProfile: onTapProfile),
                ],
              )));
    }

    // `.tw`: a 36px avatar column and the text column on one hard left axis,
    // a hairline below, `rise` on entrance, `--press` while held.
    final row = Container(
      decoration: BoxDecoration(
        color: tweetCardColor(context),
        border: addSeparator && !isQuotedTweet ? Border(bottom: BorderSide(color: h.line)) : null,
      ),
      padding: isQuotedTweet
          ? const EdgeInsets.fromLTRB(12, 10, 12, 4)
          : EdgeInsets.fromLTRB(16, _detail ? 14 : 14, 16, _detail ? 0 : 4),
      child: Container(
        decoration: this.tweet.retweetedStatusWithCard != null
            ? BoxDecoration(border: Border(left: BorderSide(color: h.accent, width: 2)))
            : null,
        padding: EdgeInsets.only(left: this.tweet.retweetedStatusWithCard != null ? 10 : 0),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              retweetBanner,
              replyToTile,
              ?pinnedBadge,
              ?communityBadge,
              ?threadBadge,
              if (_detail) ...[
                // `.dt .row`: 44px avatar beside name and handle
                Row(children: [
                  HPressScale(onTap: onTapProfile, semanticLabel: L10n.of(context).profile_picture, child: avatar),
                  const SizedBox(width: 12),
                  Expanded(child: headerTile),
                ]),
                ...bodyChildren,
              ] else
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  HPressScale(onTap: onTapProfile, semanticLabel: L10n.of(context).profile_picture, child: avatar),
                  SizedBox(width: isQuotedTweet ? 8 : 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [headerTile, ...bodyChildren],
                    ),
                  ),
                ]),
            ],
          ),
      ),
    );

    return Consumer<ImportDataModel>(
        builder: (context, model, child) => RepaintBoundary(
            key: _globalKey,
            child: isQuotedTweet || _detail
                ? row
                : HRise(id: 'tweet-${this.tweet.idStr}', child: row)));
  }

  Widget _buildThreadBody(ThemeData theme, Widget avatar, Widget header, List<Widget> bodyChildren,
      {required bool indentBody, required VoidCallback onTapProfile}) {
    // Thread rail: the 36px avatar column of `.tw` joined by a 2px line
    const railLeft = 16.0;
    const topGap = 14.0;
    const avatarSize = 36.0;
    const lineWidth = 2.0;
    const lineX = railLeft + avatarSize / 2 - lineWidth / 2;
    const avatarCenterY = topGap + avatarSize / 2;
    const bodyIndent = railLeft + avatarSize + 12;
    final lineColor = Halftone.of(context).line;
    Widget lineSeg() => Container(width: lineWidth, color: lineColor);

    return Stack(
      children: [
        if (widget.threadConnectTop)
          Positioned(left: lineX, top: 0, height: avatarCenterY, child: lineSeg()),
        if (widget.threadConnectBottom)
          Positioned(left: lineX, top: avatarCenterY, bottom: 0, child: lineSeg()),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(width: railLeft),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: topGap),
                    SizedBox(
                      width: avatarSize,
                      height: avatarSize,
                      child: Semantics(
                        button: true,
                        label: L10n.of(context).profile_picture,
                        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTapProfile, child: avatar),
                      ),
                    ),
                  ],
                ),
                Expanded(child: header),
              ],
            ),
            Padding(
              padding: EdgeInsets.only(left: indentBody ? bodyIndent : 16, right: 16, bottom: 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: bodyChildren),
            ),
          ],
        ),
      ],
    );
  }
}

/// Tweets sit directly on the page plane in Halftone; the "true black tweet
/// cards" preference still paints them pure black.
Color? tweetCardColor(BuildContext context) {
  final theme = Theme.of(context);
  final prefs = PrefService.of(context, listen: false);
  final trueBlack = theme.brightness == Brightness.dark &&
      prefs.get(optionThemeTrueBlack) &&
      prefs.get(optionThemeTrueBlackTweetCards);
  return trueBlack ? Colors.black : null;
}

class TweetHasNoContentException {
  final String? id;

  TweetHasNoContentException(this.id);

  @override
  String toString() {
    return 'The tweet has no content {id: $id}';
  }
}

/// Says why a post reserved to the subscribers of its author stops short
class _SubscriberPreviewNotice extends StatelessWidget {
  final String screenName;

  const _SubscriberPreviewNotice({required this.screenName});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
      child: Row(children: [
        HalftoneIcon(Icons.lock_outline, size: 14, color: style?.color),
        const SizedBox(width: 8),
        Flexible(child: Text(L10n.of(context).subscribers_only_post(screenName), style: style)),
      ]),
    );
  }
}

/// Context line above a tweet (repost, reply, pinned, community, thread):
/// a small glyph and a muted line on the text axis of `.tw`.
class _TweetTileLeading extends StatelessWidget {
  final Function()? onTap;
  final IconData icon;
  final Iterable<InlineSpan> children;

  const _TweetTileLeading({this.onTap, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(bottom: 6, left: 24, right: 0, top: 0),
        child: RichText(
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          text: TextSpan(style: HalftoneType.body(h.mute, size: 12, height: 1.3, weight: FontWeight.w500), children: [
            WidgetSpan(child: HalftoneIcon(icon, size: 13, color: h.mute), alignment: PlaceholderAlignment.middle),
            const WidgetSpan(child: SizedBox(width: 8)),
            ...children
          ]),
        ),
      ),
    );
  }
}

/// `.stamp` + `.stats` on the detail page: the absolute time in mono, then the
/// counts as large display numerals over muted labels, between hairlines.
class _DetailStats extends StatelessWidget {
  final TweetWithCard tweet;
  final NumberFormat numberFormat;
  final DateTime? absolute;

  const _DetailStats({required this.tweet, required this.numberFormat, required this.absolute});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final l10n = L10n.of(context);
    final stats = <(int?, String)>[
      (tweet.replyCount, l10n.replies),
      ((tweet.retweetCount ?? 0) + (tweet.quoteCount ?? 0), l10n.reposts),
      (tweet.favoriteCount, l10n.favorites),
      (tweet.viewCount, l10n.views),
    ].where((e) => e.$1 != null).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (absolute != null)
        Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: h.line))),
          child: Text(absoluteDateFormat.format(absolute!.toLocal()), style: HalftoneType.mono(h.mute, size: 11.5)),
        ),
      Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: h.line), bottom: BorderSide(color: h.line))),
        child: Wrap(spacing: 22, runSpacing: 8, children: [
          for (final (value, label) in stats)
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              HRoll(numberFormat.format(value),
                  style: HalftoneType.title(h.ink, size: 20, weight: FontWeight.w800, tracking: -.02).copyWith(height: 1.1)),
              Text(label, style: HalftoneType.body(h.mute, size: 12, height: 1.3)),
            ]),
        ]),
      ),
    ]);
  }
}

enum TranslationStatus { original, translating, translationFailed, translated }

class _FooterData {
  final TweetWithCard tweet;
  final String tweetText;
  final String shareBaseUrl;
  final Locale locale;
  final NumberFormat numberFormat;
  final bool isArticle;

  const _FooterData(
      {required this.tweet,
      required this.tweetText,
      required this.shareBaseUrl,
      required this.locale,
      required this.numberFormat,
      required this.isArticle});

  String get link => '$shareBaseUrl/${tweet.user!.screenName}/status/${tweet.idStr}';

  List<Media> get media => tweet.extendedEntities?.media ?? const [];

  bool get hasMedia => media.isNotEmpty;

  bool isAvailable(TweetAction action) => switch (action) {
        TweetAction.retweet => tweet.retweetCount != null && tweet.quoteCount != null,
        TweetAction.views => tweet.viewCount != null,
        TweetAction.translate || TweetAction.copyText => !isArticle,
        TweetAction.download => hasMedia,
        TweetAction.downloadAll => media.length > 1,
        _ => true,
      };

  bool fitsMenu(TweetAction action) => action != TweetAction.more && isAvailable(action);

  String? count(TweetAction action) {
    final value = switch (action) {
      TweetAction.reply => tweet.replyCount,
      TweetAction.retweet => isAvailable(action) ? tweet.retweetCount! + tweet.quoteCount! : null,
      TweetAction.like => tweet.favoriteCount,
      TweetAction.views => tweet.viewCount,
      _ => null,
    };
    return value == null ? null : numberFormat.format(value);
  }
}
