import 'package:quax/halftone/states.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/settings.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:flutter_triple/flutter_triple.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/home/home_model.dart';
import 'package:quax/ui/errors.dart';
import 'package:provider/provider.dart';

class SettingsHomeFragment extends StatelessWidget {
  const SettingsHomeFragment({super.key});

  @override
  Widget build(BuildContext context) {
    var model = context.read<HomeModel>();

    return Scaffold(
      appBar: HalftoneAppBar(
        title: L10n.current.home,
        actions: [
          IconButton(
              icon: const HalftoneIcon(Icons.restart_alt),
              tooltip: L10n.current.reset_home_pages,
              onPressed: () async => await model.resetPages()),
          const SizedBox(width: 4),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.zero,
        child: ScopedBuilder<HomeModel, List<HomePage>>.transition(
          store: model,
          onError: (_, e) => ScaffoldErrorWidget(
            prefix: (l10n) => l10n.unable_to_load_home_pages,
            error: e,
            stackTrace: null,
            onRetry: () async => await model.resetPages(),
            retryText: L10n.current.reset_home_pages,
          ),
          onLoading: (_) => HalftoneLoading.page(),
          onState: (_, data) {
            return ReorderableListView.builder(
              header: HalftoneSettingsGroup(
                  number: 1, rule: false, title: halftoneSettingsLabel(context, HalftoneSettingsLabel.reading), children: const []),
              footer: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: 16),
                HalftoneSettingsGroup(
                  number: 2,
                  title: L10n.of(context).reset_home_pages,
                  children: [
                    HalftoneSettingsTile(
                      glyph: LucideGlyphs.lRotateCcw,
                      destructive: true,
                      title: Text(L10n.of(context).reset_home_pages),
                      onTap: () async => await model.resetPages(),
                    ),
                  ],
                ),
                SizedBox(height: MediaQuery.of(context).padding.bottom),
              ]),
              itemCount: data.length,
              itemBuilder: (context, index) {
                var page = data[index];

                return CheckboxListTile(
                  key: Key(page.id),
                  shape: Border(bottom: BorderSide(color: Halftone.of(context).line)),
                  secondary: const HalftoneIcon(Icons.drag_handle),
                  title: Text(page.page.titleBuilder(context)),
                  value: page.selected,
                  onChanged: (value) async {
                    var selected = value ?? false;
                    if (selected == false && data.where((e) => e.selected).length == 2) {
                      showSnackBar(context,
                          icon: '🙊', message: L10n.current.you_must_have_at_least_2_home_screen_pages);
                      return;
                    }

                    await model.selectPage(page.id, value ?? false);
                    await model.save();
                  },
                );
              },
              onReorderItem: (oldIndex, newIndex) async {
                await model.movePage(oldIndex, newIndex);
                await model.save();
              },
            );
          },
        ),
      ),
    );
  }
}
