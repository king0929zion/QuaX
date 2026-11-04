import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/icons.dart';
import 'package:quax/client/client_regular_account.dart';
import 'package:quax/client/login_webview.dart';
import 'package:quax/database/entities.dart';
import 'package:quax/generated/l10n.dart';
import 'package:quax/client/accounts.dart';
import 'package:quax/halftone/widgets.dart';

void openAccountSettings(BuildContext context, {Key key = const Key('Settings')}) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsAccountFragment(key: key)));

class SettingsAccountFragment extends StatefulWidget {
  const SettingsAccountFragment({super.key});

  @override
  State<SettingsAccountFragment> createState() => _SettingsAccountFragment();
}

class _SettingsAccountFragment extends State<SettingsAccountFragment> {
  @override
  Widget build(BuildContext context) {
    var model = XRegularAccount();
    return Scaffold(
      appBar: HalftoneAppBar(
        title: L10n.current.account,
        actions: [
          IconButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TwitterLoginWebview())),
              icon: HalftoneIcon(Icons.add, semanticLabel: L10n.of(context).add_account)),
          const SizedBox(width: 4),
        ],
      ),
      body: FutureBuilder(
          future: getAccounts(),
          builder: (BuildContext listContext, AsyncSnapshot snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LinearProgressIndicator();
            } else {
              List<Account> data = snapshot.data;
              if (data.isEmpty) {
                return HalftoneEmpty(
                  title: L10n.of(context).account,
                  action: FilledButton(
                      onPressed: () =>
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const TwitterLoginWebview())),
                      child: Text(L10n.of(context).add_account)),
                );
              }
              return ListView.builder(
                  itemCount: data.length,
                  itemBuilder: (BuildContext itemContext, int index) {
                    return Dismissible(
                        key: widget.key!,
                        background: Container(color: Halftone.of(context).accent),
                        onDismissed: (DismissDirection direction) async {
                          await model.deleteAccount(data[index].id.toString());
                          setState(() {});
                        },
                        child: HalftoneRow(
                          index: index,
                          leading: Text((index + 1).toString().padLeft(2, '0'),
                              style: HalftoneType.mono(Halftone.of(context).accent, size: 13, weight: FontWeight.w600)),
                          title: data[index].screenName == null
                              ? L10n.of(context).unknown_username
                              : '@${data[index].screenName}',
                          trailing: HalftoneIcon(Icons.swipe_left_alt, color: Halftone.of(context).mute, size: 18),
                        ));
                  });
            }
          }),
    );
  }
}
