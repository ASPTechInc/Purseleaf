import 'package:material_ui/material_ui.dart';
import 'package:purseleaf/app_info.dart';

/// Shows the logo for a moment when the application opens, then fades to
/// [child].
class Intro extends StatefulWidget {
  const Intro({super.key, required this.child});

  static const Duration duration = Duration(milliseconds: 1200);

  final Widget child;

  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: Intro.duration,
  );
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _animation
      ..addStatusListener((status) {
        if (status.isCompleted) setState(() => _done = true);
      })
      ..forward();
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 300),
    child: _done
        ? widget.child
        : Scaffold(
            body: Center(
              child: ScaleTransition(
                scale: CurvedAnimation(
                  parent: _animation,
                  curve: const Interval(0, 0.6, curve: Curves.easeOutBack),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(AppInfo.logo, height: 140),
                    const SizedBox(height: 16),
                    Text(
                      AppInfo.name,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                  ],
                ),
              ),
            ),
          ),
  );
}
