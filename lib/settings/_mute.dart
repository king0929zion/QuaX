import 'package:material_ui/material_ui.dart';
import 'package:pref/pref.dart';
import 'package:quax/constants.dart';
import 'package:quax/halftone/haptics.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/halftone/settings.dart';
import 'package:quax/halftone/strings.dart';
import 'package:quax/halftone/widgets.dart';
import 'package:quax/tweet/mute_filter.dart';

/// The row of the posts settings that opens the mute filter, with the number of rules as its value.
class MuteFilterTile extends StatelessWidget {
  const MuteFilterTile({super.key});

  @override
  Widget build(BuildContext context) {
    final s = HalftoneStrings.of(context);
    return HalftonePrefValue<String>(
      pref: optionMutedWords,
      builder: (context, words) => HalftonePrefValue<String>(
        pref: optionMutedAccounts,
        builder: (context, accounts) {
          final count = readMuteList(words).length + readMuteList(accounts).length;
          return HalftoneSettingsTile(
            glyph: HSettingIcons.mutedWords,
            title: Text(s.mutedTitle),
            subtitle: Text(s.mutedSubtitle),
            value: Text(count == 0 ? s.none : s.mutedCount(count)),
            chevron: true,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsMuteFragment())),
          );
        },
      ),
    );
  }
}

/// Muted words and accounts: an entry field per list, then its entries, each removable.
class SettingsMuteFragment extends StatelessWidget {
  const SettingsMuteFragment({super.key});

  @override
  Widget build(BuildContext context) {
    final s = HalftoneStrings.of(context);
    final h = Halftone.of(context);
    return Scaffold(
      appBar: HalftoneAppBar(title: s.mutedTitle),
      body: ListView(padding: EdgeInsets.only(bottom: 24 + MediaQuery.of(context).padding.bottom), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Text(s.mutedHowItWorks, style: HalftoneType.body(h.mute, size: 13, height: 1.5)),
        ),
        HalftoneSettingsGroup(
          number: 1,
          rule: false,
          title: s.mutedWords,
          children: [
            _MuteListEditor(
              pref: optionMutedWords,
              glyph: HSettingIcons.mutedWords,
              hint: s.mutedWordHint,
              empty: s.mutedWordsEmpty,
              normalize: (v) => v.trim(),
              display: (v) => v,
            ),
          ],
        ),
        HalftoneSettingsGroup(
          number: 2,
          title: s.mutedAccounts,
          children: [
            _MuteListEditor(
              pref: optionMutedAccounts,
              glyph: HSettingIcons.mutedAccounts,
              hint: s.mutedAccountHint,
              empty: s.mutedAccountsEmpty,
              normalize: normalizeMutedAccount,
              display: (v) => '@$v',
            ),
          ],
        ),
      ]),
    );
  }
}

class _MuteListEditor extends StatefulWidget {
  final String pref;
  final HalftoneGlyph glyph;
  final String hint;
  final String empty;
  final String Function(String) normalize;
  final String Function(String) display;

  const _MuteListEditor({
    required this.pref,
    required this.glyph,
    required this.hint,
    required this.empty,
    required this.normalize,
    required this.display,
  });

  @override
  State<_MuteListEditor> createState() => _MuteListEditorState();
}

class _MuteListEditorState extends State<_MuteListEditor> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  List<String> _entries(BasePrefService prefs) {
    try {
      return readMuteList(prefs.get<String>(widget.pref));
    } catch (_) {
      return const [];
    }
  }

  Future<void> _add() async {
    final value = widget.normalize(_text.text);
    if (value.isEmpty) return;
    final prefs = PrefService.of(context, listen: false);
    await prefs.set(widget.pref, writeMuteList([value, ..._entries(prefs)]));
    _text.clear();
    HalftoneHaptics.light();
    if (mounted) setState(() {});
  }

  Future<void> _remove(String value) async {
    final prefs = PrefService.of(context, listen: false);
    await prefs.set(widget.pref, writeMuteList(_entries(prefs).where((e) => e != value)));
    HalftoneHaptics.selection();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final h = Halftone.of(context);
    final s = HalftoneStrings.of(context);
    final entries = _entries(PrefService.of(context));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(children: [
          SizedBox(
            width: kHalftoneSettingsTextAxis - 16,
            child: Align(alignment: Alignment.centerLeft, child: HIcon(widget.glyph, size: 22, color: h.mute)),
          ),
          Expanded(
            child: TextField(
              controller: _text,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _add(),
              style: HalftoneType.body(h.ink, size: 15, height: 1.3),
              decoration: InputDecoration(
                hintText: widget.hint,
                isDense: true,
                border: UnderlineInputBorder(borderSide: BorderSide(color: h.line)),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: h.line)),
                focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: h.accent, width: 2)),
              ),
            ),
          ),
          const SizedBox(width: 4),
          ValueListenableBuilder(
            valueListenable: _text,
            builder: (context, value, _) => IconButton(
              tooltip: s.add,
              onPressed: value.text.trim().isEmpty ? null : _add,
              icon: HIcon(HIcons.plus, size: 22, color: value.text.trim().isEmpty ? h.mute.withValues(alpha: .5) : h.accent),
            ),
          ),
        ]),
      ),
      if (entries.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(kHalftoneSettingsTextAxis, 10, 16, 10),
          child: Text(widget.empty, style: HalftoneType.mono(h.mute, size: 12.5)),
        ),
      for (final entry in entries) ...[
        const HalftoneSettingsDivider(),
        Padding(
          padding: const EdgeInsets.only(left: kHalftoneSettingsTextAxis, right: 4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(children: [
              Expanded(
                child: Text(widget.display(entry),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: HalftoneType.body(h.ink, size: 15, height: 1.3)),
              ),
              IconButton(
                tooltip: '${s.remove} ${widget.display(entry)}',
                onPressed: () => _remove(entry),
                icon: HIcon(HIcons.close, size: 18, color: h.mute),
              ),
            ]),
          ),
        ),
      ],
    ]);
  }
}
