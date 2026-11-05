import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// One artwork behind the entire non-map page, including its app bar and dock.
/// Do not place this around map canvases or photo viewers.
class ContinuousPageBackground extends StatelessWidget {
  const ContinuousPageBackground({super.key, required this.child});
  final Widget child;
  static bool active(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_ContinuousBackgroundScope>() !=
      null;

  @override
  Widget build(BuildContext context) {
    if (active(context)) return child;
    final theme = Theme.of(context);
    return _ContinuousBackgroundScope(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: WayFloTokens.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemStatusBarContrastEnforced: false,
          systemNavigationBarColor: WayFloTokens.transparent,
          systemNavigationBarIconBrightness: Brightness.dark,
          systemNavigationBarContrastEnforced: false,
        ),
        child: Theme(
          data: theme.copyWith(
            scaffoldBackgroundColor: WayFloTokens.transparent,
            appBarTheme: theme.appBarTheme.copyWith(
              backgroundColor: WayFloTokens.transparent,
              surfaceTintColor: WayFloTokens.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              systemOverlayStyle: const SystemUiOverlayStyle(
                statusBarColor: WayFloTokens.transparent,
                statusBarIconBrightness: Brightness.dark,
                statusBarBrightness: Brightness.light,
                systemStatusBarContrastEnforced: false,
              ),
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const Positioned.fill(
                child: ColoredBox(color: WayFloTokens.bgSecondary),
              ),
              Positioned.fill(
                child: ExcludeSemantics(
                  child: Image.asset(
                    'assets/backgrounds/entry/app-soft-blue-portrait.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _ContinuousBackgroundScope extends InheritedWidget {
  const _ContinuousBackgroundScope({required super.child});
  @override
  bool updateShouldNotify(_ContinuousBackgroundScope oldWidget) => false;
}

class ContinuousPageScaffold extends StatelessWidget {
  const ContinuousPageScaffold({
    super.key,
    this.appBar,
    this.body,
    this.bottomNavigationBar,
    this.backgroundColor,
    this.resizeToAvoidBottomInset,
  });
  final PreferredSizeWidget? appBar;
  final Widget? body, bottomNavigationBar;
  // Retains compatibility with existing callers; artwork owns the canvas color.
  final Color? backgroundColor;
  final bool? resizeToAvoidBottomInset;
  @override
  Widget build(BuildContext context) => ContinuousPageBackground(
    child: Scaffold(
      backgroundColor: WayFloTokens.transparent,
      appBar: appBar,
      body: body,
      bottomNavigationBar: bottomNavigationBar,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    ),
  );
}
