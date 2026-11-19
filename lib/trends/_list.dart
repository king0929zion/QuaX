import 'package:quax/halftone/states.dart';
import 'package:dart_twitter_api/twitter_api.dart';
import 'package:quax/halftone/icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/refresh.dart';
import 'package:flutter_triple/flutter_triple.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/search/search.dart';
import 'package:quax/trends/trends_model.dart';
import 'package:quax/ui/errors.dart';
import 'package:intl/intl.dart';
import 'package:quax/ui/locale_fallback.dart';
import 'package:provider/provider.dart';

class TrendsList extends StatefulWidget {
  final ScrollController scrollController;

  const TrendsList({super.key, required this.scrollController});

  @override
  State<TrendsList> createState() => _TrendsListState();
}

class _TrendsListState extends State<TrendsList> {
  @override
  Widget build(BuildContext context) {
    var model = context.read<TrendsModel>();

    return ScopedBuilder<TrendsModel, List<Trends>>.transition(
      store: model,
      onError: (context, e) => TripleBuilder<UserTrendLocationModel, UserTrendLocations>(
        store: context.read<UserTrendLocationModel>(),
        builder: (context, triple) {
          return FullPageErrorWidget(
            error: e,
            stackTrace: null,
            prefix: (l10n) => l10n.unable_to_load_the_trends_for_widget_place_name(""),
            // triple.state.name!,
            onRetry: () => model.loadTrends(),
          );
        },
      ),
      onLoading: (context) => HalftoneLoading.page(),
      onState: (context, state) {
        if (state.isEmpty) {
          // TODO: Empty state
          return Container();
        }

        var trends = state[0].trends;
        if (trends == null) {
          return Text(
            L10n.of(context).there_were_no_trends_returned_this_is_unexpected_please_report_as_a_bug_if_possible,
          );
        }

        var numberFormat = NumberFormat.compact(locale: formattingLocale());

        return HalftoneRefresh(
            onRefresh: () async {
              model.loadTrends();
            },
            child: ListView.builder(
              controller: widget.scrollController,
              itemCount: trends.length,
              itemBuilder: (context, index) {
                var trend = trends[index];

                // `.row2`: accent mono rank, display title, muted volume, chevron, hairline
                final rank = ++index;
                return HRise(
                  index: rank - 1,
                  id: 'trend-${trend.name}-$rank',
                  step: const Duration(milliseconds: 45),
                  duration: const Duration(milliseconds: 500),
                  child: ListTile(
                    minLeadingWidth: 28,
                    shape: Border(bottom: BorderSide(color: Halftone.of(context).line)),
                    leading: SizedBox(width: 28, child: HalftoneRank(rank)),
                    trailing: HalftoneIcon(Icons.chevron_right, size: 20, color: Halftone.of(context).mute),
                    title: Text(trend.name!),
                    subtitle: trend.tweetVolume == null
                        ? null
                        : Text(
                            L10n.of(context).tweets_number(
                              trend.tweetVolume!,
                              numberFormat.format(trend.tweetVolume),
                            ),
                          ),
                    onTap: () => Navigator.pushNamed(context, routeSearch,
                        arguments: SearchArguments(SearchTab.top,
                            focusInputOnOpen: false, query: Uri.decodeQueryComponent(trend.query!)))),
                );
              },
            ));
      },
    );
  }
}
