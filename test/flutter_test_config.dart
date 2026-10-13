import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';

import 'support/fake_favorites_source.dart';

/// Every test starts with an empty, in-memory set of favorites, so no widget
/// that shows a heart reaches for the network. A test that needs its own
/// passes it to the widget, or sets [AppDependencies.favorites] itself.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() => AppDependencies.favorites = FakeFavoritesSource());
  await testMain();
}
