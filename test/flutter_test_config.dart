import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';

import 'support/fake_favorites_source.dart';
import 'support/fake_recommendation_source.dart';

/// Every test starts with an empty, in-memory set of favorites and an empty
/// recommendation source, so no widget that shows a heart or a recommendation
/// block reaches for the network. A test that needs its own passes it to the
/// widget, or sets the matching [AppDependencies] field itself.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() {
    AppDependencies.favorites = FakeFavoritesSource();
    AppDependencies.recommendations = FakeRecommendationSource();
  });
  await testMain();
}
