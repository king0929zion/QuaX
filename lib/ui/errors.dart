import 'dart:async';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'dart:io';

import 'package:async_button_builder/async_button_builder.dart';
import 'package:dynamic_color/dynamic_color.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:quax/ui/locale_fallback.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:quax/catcher/exceptions.dart';

import 'package:quax/client/client.dart';
import 'package:quax/client/login_webview.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/tweet/tweet.dart';
import 'package:quax/utils/bug_report.dart';
import 'package:quax/utils/urls.dart';
import 'package:quax/halftone/motion_art_r11.dart';

void showSnackBar(BuildContext context, {required String icon, required String message, bool clearBefore = true}) {
  if (clearBefore) {
    ScaffoldMessenger.of(context).clearSnackBars();
  }

  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    // Round 11: the red square shakes and drops its dots instead of an emoji
    content: Row(
      children: [
        const HalftoneSnackArt(HalftoneSnackKind.error),
        const SizedBox(width: 12),
        Flexible(child: Text(message, style: const TextStyle(height: 1.5))),
      ],
    ),
  ));
}

/// Picks the message explaining what failed, so that it can be read in any language
typedef ErrorPrefix = String Function(L10n l10n);

abstract class FritterErrorWidget extends StatelessWidget {
  const FritterErrorWidget({super.key});
}

class UnknownTwitterErrorCode with SyntheticException implements Exception {
  final int code;
  final String message;
  final String uri;

  UnknownTwitterErrorCode(this.code, this.message, this.uri);

  @override
  String toString() {
    return 'Unknown Twitter error code: {code: $code, message: $message, uri: $uri}';
  }
}

/// Message explaining a known X error code
String twitterErrorMessage(TwitterError error) => switch (error.code) {
      22 => L10n.current.private_profile,
      34 => L10n.current.page_not_found,
      50 => L10n.current.user_not_found,
      63 => L10n.current.account_suspended,
      200 => L10n.current.forbidden,
      239 => L10n.current.bad_guest_token,
      _ => L10n.current.catastrophic_failure,
    };

class EmojiErrorWidget extends FritterErrorWidget {
  final String emoji;
  final String message;
  final String errorMessage;
  final Function? onRetry;
  final String? retryText;
  final bool showBackButton;

  const EmojiErrorWidget(
      {super.key,
      required this.emoji,
      required this.message,
      required this.errorMessage,
      this.onRetry,
      this.retryText,
      this.showBackButton = true});

  @override
  Widget build(BuildContext context) {
    var onRetry = this.onRetry;
    final h = Halftone.of(context);

    // Halftone `.empty`: the symbol in a hairline square, a display line, a muted sentence, then square buttons
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // As wide as the symbol, at least a 64px square
            DecoratedBox(
              decoration: BoxDecoration(border: Border.all(color: h.line)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 64, minHeight: 64),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Center(widthFactor: 1, heightFactor: 1, child: Text(emoji, style: const TextStyle(fontSize: 26))),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(message,
                textAlign: TextAlign.center,
                style: HalftoneType.title(h.ink, size: 20, weight: FontWeight.w800, tracking: -.02)),
            const SizedBox(height: 6),
            Text(errorMessage, textAlign: TextAlign.center, style: HalftoneType.body(h.mute, size: 14, height: 1.5)),
            const SizedBox(height: 20),
            Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 12, children: [
              if (showBackButton)
                OutlinedButton(
                  child: Text(L10n.of(context).back),
                  onPressed: () {
                    // Check if we can actually pop the last route, as we might have opened here directly from another app
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                      return;
                    }

                    // If we're running on Android, close the app gracefully. Otherwise, return to the home screen
                    if (Platform.isAndroid) {
                      SystemNavigator.pop();
                    } else {
                      Navigator.pushReplacementNamed(context, routeHome);
                    }
                  },
                ),
              if (onRetry != null)
                AsyncButtonBuilder(
                  showError: false,
                  showSuccess: false,
                  builder: (context, child, callback, buttonState) {
                    return FilledButton(
                      onPressed: callback,
                      child: child,
                    );
                  },
                  child: Text(retryText ?? L10n.current.retry),
                  onPressed: () => onRetry(),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}

/// Opens the X login flow to add another account.
void openAddAccount(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => const TwitterLoginWebview()));

class InlineErrorWidget extends FritterErrorWidget {
  final Object? error;

  const InlineErrorWidget({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: HalftoneIcon(Icons.error_outline, color: Halftone.of(context).accent),
          ),
          Flexible(
            child: Text('$error', style: HalftoneType.mono(Halftone.of(context).mute, size: 12.5)),
          ),
        ],
      ),
    );
  }
}

class AlertErrorWidget extends FritterErrorWidget {
  final Object? error;
  final StackTrace? stackTrace;
  final ErrorPrefix prefix;

  const AlertErrorWidget({super.key, required this.error, required this.stackTrace, required this.prefix});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: FullPageErrorWidget(error: error, prefix: prefix, stackTrace: stackTrace),
    );
  }
}

class ScaffoldErrorWidget extends FritterErrorWidget {
  final Object? error;
  final StackTrace? stackTrace;
  final ErrorPrefix prefix;
  final Function? onRetry;
  final String? retryText;

  const ScaffoldErrorWidget(
      {super.key, required this.error, required this.stackTrace, required this.prefix, this.onRetry, this.retryText});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const HalftoneAppBar(),
      body: FullPageErrorWidget(
          error: error, prefix: prefix, stackTrace: stackTrace, onRetry: onRetry, retryText: retryText),
    );
  }
}

class FullPageErrorWidget extends FritterErrorWidget {
  final Object? error;
  final StackTrace? stackTrace;
  final ErrorPrefix prefix;
  final Function? onRetry;
  final String? retryText;

  /// Profile the error is about, mentioned in bug reports
  final String? screenName;

  const FullPageErrorWidget(
      {super.key,
      required this.error,
      required this.stackTrace,
      required this.prefix,
      this.onRetry,
      this.retryText,
      this.screenName});

  /// The connection is down or too slow, rather than X refusing or the app failing.
  bool get offline => error is SocketException || error is TimeoutException || error is HandshakeException;

  @override
  Widget build(BuildContext context) {
    final card = SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ErrorCard(
            error: error,
            stackTrace: stackTrace,
            prefix: prefix,
            onRetry: onRetry,
            retryText: retryText,
            screenName: screenName),
        // Round 9: a drawing under the whole-page error (the card keeps the top, where the content it replaces was):
        // the mast losing its signal when offline, a misregistered dot screen for the rest
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 24),
          child: Center(
            child: offline
                ? HalftoneOfflineArt(key: const ValueKey('offline-art'), width: 112)
                : HalftoneGlitchArt(key: const ValueKey('glitch-art'), width: 112),
          ),
        ),
      ]),
    );
    // Outside a scroll view, the error stands for a whole screen and must avoid the system bars itself. Inside one,
    // it sits below content that already does, such as a collapsing app bar, which leaves the padding in place
    return Scrollable.maybeOf(context) == null ? SafeArea(child: card) : card;
  }
}

/// Opens a GitHub issue prefilled with the error, the [screenName] of the profile it is about and the app version
Future<void> reportBug(BuildContext context,
    {required ErrorPrefix prefix, required Object? error, required StackTrace? stackTrace, String? screenName}) async {
  // In English whatever the language of the app, so that every report can be read
  final l10n = L10n.of(context);
  final englishPrefix = Intl.withLocale('en', () => prefix(l10n));
  final version = (await PackageInfo.fromPlatform()).version;
  if (!context.mounted) return;
  final uri = bugReportUri(englishPrefix, error, stackTrace, version: version, screenName: screenName);
  await openUri(context, uri.toString());
}

enum _PrimaryAction { report, addAccount, logIn, retry }

typedef _CardContent = ({IconData icon, String title, String details, _PrimaryAction? primary});

/// Card explaining an error, with the action most likely to fix it. Used alone inside lists, and by
/// [FullPageErrorWidget] when there is nothing else to show
class ErrorCard extends StatelessWidget {
  final Object? error;
  final StackTrace? stackTrace;
  final ErrorPrefix prefix;
  final Function? onRetry;
  final String? retryText;

  /// Profile the error is about, mentioned in bug reports
  final String? screenName;

  const ErrorCard(
      {super.key,
      required this.error,
      required this.stackTrace,
      required this.prefix,
      this.onRetry,
      this.retryText,
      this.screenName});

  _CardContent _content(L10n l10n) {
    final error = this.error;
    return switch (error) {
      SocketException(:final message) => (
          icon: Icons.wifi_off,
          title: l10n.could_not_contact_twitter,
          details: l10n.please_check_your_internet_connection_error_message(message),
          primary: null,
        ),
      NoAccountAvailableException() => (
          icon: Icons.key,
          title: l10n.no_account_available_title,
          details: l10n.no_account_available_message,
          primary: _PrimaryAction.addAccount,
        ),
      SessionRejectedException(:final screenName) => (
          icon: Icons.key_off,
          title: l10n.session_rejected_title(screenName == null ? l10n.unknown_username : '@$screenName'),
          details: l10n.session_rejected_message,
          primary: _PrimaryAction.logIn,
        ),
      FeedRateLimitedException(:final availableAt, :final loaded, :final total) => (
          icon: Icons.hourglass_empty,
          title: l10n.feed_rate_limited_title,
          details: availableAt == null
              ? l10n.feed_rate_limited_message(loaded.toString(), total.toString())
              : l10n.feed_rate_limited_until_message(_time(availableAt), loaded.toString(), total.toString()),
          primary: _PrimaryAction.addAccount,
        ),
      RateLimitedException(:final availableAt) => (
          icon: Icons.hourglass_empty,
          title: availableAt == null ? l10n.rate_limited_title : l10n.rate_limited_until_title(_time(availableAt)),
          details: l10n.rate_limited_message,
          primary: _PrimaryAction.addAccount,
        ),
      NotFoundException() => (
          icon: Icons.search_off,
          title: l10n.not_found_title,
          details: l10n.not_found_message,
          primary: _PrimaryAction.retry,
        ),
      RejectedSearchException() => (
          icon: Icons.search_off,
          title: l10n.search_rejected_title,
          details: l10n.search_rejected_message,
          primary: null,
        ),
      XApiError(:final message) => (
          icon: Icons.error_outline,
          title: l10n.x_returned_an_error,
          details: message,
          primary: _PrimaryAction.report,
        ),
      TwitterError() => (
          icon: Icons.error_outline,
          title: twitterErrorMessage(error),
          details: error.message,
          primary: null,
        ),
      TimeoutException() => (
          icon: Icons.timer_off,
          title: l10n.timed_out,
          details: l10n.this_took_too_long_to_load_please_check_your_network_connection,
          primary: null,
        ),
      _ => (icon: Icons.error_outline, title: prefix(l10n), details: '$error', primary: _PrimaryAction.report),
    };
  }

  String _time(DateTime dateTime) => DateFormat.jm(formattingLocale()).format(dateTime.toLocal());

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final content = _content(l10n);
    final onRetry = this.onRetry;
    final primary = content.primary == _PrimaryAction.retry && onRetry == null ? null : content.primary;

    return StatusCard(icon: content.icon, title: content.title, details: content.details, actions: [
      if (onRetry != null && primary != _PrimaryAction.retry)
        TextButton(
          onPressed: () => onRetry(),
          child: Text(retryText ?? l10n.retry),
        ),
      if (primary != null) _primaryButton(context, primary),
    ]);
  }

  Widget _primaryButton(BuildContext context, _PrimaryAction action) {
    final l10n = L10n.of(context);
    return switch (action) {
      _PrimaryAction.report => FilledButton(
          onPressed: () =>
              reportBug(context, prefix: prefix, error: error, stackTrace: stackTrace, screenName: screenName),
          child: Text(l10n.report),
        ),
      _PrimaryAction.addAccount => FilledButton(
          onPressed: () => openAddAccount(context),
          child: Text(l10n.add_account),
        ),
      _PrimaryAction.logIn => FilledButton(
          onPressed: () => openAddAccount(context),
          child: Text(l10n.log_in_again),
        ),
      _PrimaryAction.retry => FilledButton(
          onPressed: () => onRetry?.call(),
          child: Text(retryText ?? l10n.retry),
        ),
    };
  }
}

/// How serious a [StatusCard] is, told by the color of its icon
enum StatusLevel {
  error,
  warning,
  info;

  Color iconColor(ColorScheme colors) => switch (this) {
        error => Colors.red.harmonizeWith(colors.primary),
        warning => Colors.amber.harmonizeWith(colors.primary),
        info => colors.primary,
      };
}

/// Card with an icon colored by its [level], a title, details and actions, shared by errors, unavailable posts and
/// notices
class StatusCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String details;
  final List<Widget> actions;
  final EdgeInsetsGeometry margin;
  final StatusLevel level;

  const StatusCard(
      {super.key,
      required this.icon,
      required this.title,
      required this.details,
      required this.actions,
      this.margin = const EdgeInsets.all(12),
      this.level = StatusLevel.error});

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final hairline = BorderSide(color: h.line);
    return Card(
      color: tweetCardColor(context),
      margin: margin,
      // A 2px rule in the level's colour on top of the hairline box, as the space cards have
      shape: Border(
          top: BorderSide(color: level.iconColor(Theme.of(context).colorScheme), width: 2),
          left: hairline,
          right: hairline,
          bottom: hairline),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _texts(context),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 16),
              OverflowBar(alignment: MainAxisAlignment.end, spacing: 4, children: actions),
            ],
          ],
        ),
      ),
    );
  }

  Widget _texts(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      HalftoneIcon(icon, size: 32, color: level.iconColor(colors)),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: HalftoneType.title(Halftone.of(context).ink, size: 16, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          _ExpandableDetails(text: details, style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
        ]),
      ),
    ]);
  }
}

/// Error details clamped to a few lines, which unfold with an animation when tapped
class _ExpandableDetails extends StatefulWidget {
  final String text;
  final TextStyle? style;

  const _ExpandableDetails({required this.text, required this.style});

  @override
  State<_ExpandableDetails> createState() => _ExpandableDetailsState();
}

class _ExpandableDetailsState extends State<_ExpandableDetails> {
  static const _collapsedLines = 2;

  final _textKey = GlobalKey();
  bool _expanded = false;
  bool _overflows = false;

  void _checkOverflow(Duration _) {
    final paragraph = _textKey.currentContext?.findRenderObject();
    if (!mounted || _expanded || paragraph is! RenderParagraph) return;
    if (paragraph.didExceedMaxLines != _overflows) {
      setState(() => _overflows = paragraph.didExceedMaxLines);
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback(_checkOverflow);
    final text = Text(widget.text,
        key: _textKey,
        maxLines: _expanded ? null : _collapsedLines,
        overflow: _expanded ? null : TextOverflow.ellipsis,
        style: widget.style);
    if (!_overflows) return text;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _expanded = !_expanded),
      child: AnimatedSize(
        duration: Halftone.duration(context, HalftoneDurations.expand),
        curve: kHalftoneEase,
        alignment: Alignment.topCenter,
        child: text,
      ),
    );
  }
}
