import 'package:flutter/widgets.dart';

abstract interface class OwnerWebSceneBridge {
  Widget buildView();
  Future<void> eval(String script);
  Future<Object?> evalResult(String script);
  void dispose();
}

OwnerWebSceneBridge? createOwnerWebSceneBridge({
  required ValueChanged<String> onMessage,
  required VoidCallback onLoaded,
  required VoidCallback onError,
}) => null;

