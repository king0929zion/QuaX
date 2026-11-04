import 'package:material_ui/material_ui.dart';
import 'package:quax/constants.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/search/search.dart';
import 'package:quax/search/search_filter_labels.dart';
import 'package:quax/search/search_filters.dart';
import 'package:quax/search/search_filters_button.dart';
import 'package:quax/search/search_filters_screen.dart';
import 'package:quax/search/search_query.dart';
import 'package:quax/trends/_list.dart';
import 'package:quax/trends/_settings.dart';
import 'package:quax/trends/_tabs.dart';

class TrendsScreen extends StatefulWidget {
  final ScrollController scrollController;
  final FocusNode focusNode;

  const TrendsScreen({super.key, required this.scrollController, required this.focusNode});

  @override
  State<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends State<TrendsScreen> with AutomaticKeepAliveClientMixin<TrendsScreen> {
  @override
  bool get wantKeepAlive => true;
  final TextEditingController _queryController = TextEditingController();

  void _openResults(String query, [SearchFilters filters = SearchFilters.none]) {
    Navigator.pushNamed(
      context,
      routeSearch,
      arguments: SearchArguments(SearchTab.top, focusInputOnOpen: false, query: query, filters: filters),
    );
  }

  /// Opens the filters with the operators typed in the bar, then the results once they are set.
  Future<void> _openFilters() async {
    final typed = SearchQuery.parse(_queryController.text, appSearchLanguage());
    final filters = await SearchFiltersScreen.open(context, typed.filters);
    if (filters != null && mounted) {
      _openResults(typed.text, filters);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final h = Halftone.of(context);
    return Scaffold(
      body: HalftoneLargeTitlePage(
        title: L10n.of(context).search,
        meta: HalftoneMeta(text: L10n.of(context).trends),
        actions: [
          IconButton(
            icon: HalftoneIcon(Icons.add_location_alt_outlined, size: 22, semanticLabel: L10n.of(context).add_location),
            onPressed: _openLocations,
          ),
        ],
        // `.field`: a soft plane with the search glyph; 2px ink frame when focused
        below: Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
          child: SearchBar(
            controller: _queryController,
            focusNode: widget.focusNode,
            textInputAction: TextInputAction.search,
            hintText: L10n.of(context).search,
            leading: HIcon(HIcons.search, size: 20, color: h.mute),
            onSubmitted: _openResults,
            trailing: [SearchFiltersButton(count: 0, onPressed: _openFilters)],
          ),
        ),
        bottom: DecoratedBox(
          decoration: BoxDecoration(border: Border(top: BorderSide(color: h.ink, width: 2))),
          child: const TrendsTabBar(),
        ),
        body: TrendsList(
          scrollController: widget.scrollController,
        ),
      ),
    );
  }

  Future<void> _openLocations() async => showHalftoneSheet(
        context: context,
        builder: (context) => const TrendsSettings(),
      );
}
