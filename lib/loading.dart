import 'package:quax/halftone/states.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quax/halftone/tokens.dart';

class LoadingStack extends StatelessWidget {
  final bool loading;
  final Widget child;

  const LoadingStack({super.key, required this.loading, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.loose,
      children: [
        AnimatedOpacity(
          opacity: loading ? 0.0 : 1.0,
          duration: Halftone.duration(context, HalftoneDurations.fadeIn),
          curve: kHalftoneEase,
          child: child,
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(64),
            child: AnimatedOpacity(
              opacity: loading ? 1.0 : 0.0,
              duration: Halftone.duration(context, HalftoneDurations.snap),
              child: const HalftoneLoading(),
            ),
          ),
        ),
      ],
    );
  }
}
