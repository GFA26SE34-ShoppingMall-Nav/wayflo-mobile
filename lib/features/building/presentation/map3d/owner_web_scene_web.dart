import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'owner_web_scene_stub.dart';
export 'owner_web_scene_stub.dart' show OwnerWebSceneBridge;

int _nextViewId = 0;

OwnerWebSceneBridge? createOwnerWebSceneBridge({
  required ValueChanged<String> onMessage,
  required VoidCallback onLoaded,
  required VoidCallback onError,
}) => _IframeOwnerWebSceneBridge(
  onMessage: onMessage,
  onLoaded: onLoaded,
  onError: onError,
);

class _IframeOwnerWebSceneBridge implements OwnerWebSceneBridge {
  _IframeOwnerWebSceneBridge({
    required this.onMessage,
    required this.onLoaded,
    required this.onError,
  }) : _viewType = 'wayflo-owner-3d-${++_nextViewId}' {
    _iframe = web.HTMLIFrameElement()
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.display = 'block'
      ..allow = 'fullscreen';

    final base = Uri.base.resolve('assets/assets/owner_map3d/index.html');
    _iframe.src = base.toString();

    _iframe.addEventListener(
      'load',
      ((web.Event _) {
        _installChannel();
        onLoaded();
      }).toJS,
    );
    _iframe.addEventListener(
      'error',
      ((web.Event _) {
        onError();
      }).toJS,
    );

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int _) => _iframe,
    );

    // Install WayFloNative as early as possible as soon as contentWindow exists.
    _earlyTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      if (_installChannel()) {
        timer.cancel();
      }
    });
  }

  final ValueChanged<String> onMessage;
  final VoidCallback onLoaded;
  final VoidCallback onError;
  final String _viewType;
  late final web.HTMLIFrameElement _iframe;
  Timer? _earlyTimer;
  bool _disposed = false;

  JSFunction _buildInvoke() => ((JSString fn, JSString argJson) {
    final win = _iframe.contentWindow;
    if (win == null) return;
    final jsWin = win as JSObject;
    final map = jsWin['WayFloMap'];
    if (map == null || !map.isA<JSObject>()) return;
    final mapObj = map as JSObject;
    final name = fn.toDart;
    if (!mapObj.has(name)) return;
    final jsonGlobal = jsWin['JSON'] as JSObject;
    final parsed = jsonGlobal.callMethod('parse'.toJS, argJson);
    mapObj.callMethod(name.toJS, parsed);
  }).toJS;

  late final JSFunction _invokeHelper = _buildInvoke();

  bool _installChannel() {
    final win = _iframe.contentWindow;
    if (win == null) return false;
    try {
      final jsWin = win as JSObject;
      if (!jsWin.has('WayFloNative')) {
        final channel = JSObject();
        channel['postMessage'] = ((JSString raw) {
          if (!_disposed) onMessage(raw.toDart);
        }).toJS;
        jsWin['WayFloNative'] = channel;
      }
      if (jsWin.has('WayFloMap') && !jsWin.has('__wayfloReadySent')) {
        jsWin['__wayfloReadySent'] = true.toJS;
        Timer.run(() {
          if (!_disposed) onMessage('{"type":"ready"}');
        });
      }
      return jsWin.has('WayFloMap');
    } on Object {
      return false;
    }
  }

  @override
  Widget buildView() => HtmlElementView(viewType: _viewType);

  @override
  Future<void> eval(String script) async {
    if (_disposed) return;
    _installChannel();
    final win = _iframe.contentWindow;
    if (win == null) return;
    final jsWin = win as JSObject;
    // Direct CSP-safe invocations without eval().
    const setStatePrefix = 'window.WayFloMap.setState(';
    const addLogosPrefix = 'window.WayFloMap?.addPoiLogos(';
    const setRenderPrefix = 'window.WayFloMap?.setRenderingEnabled?.(';
    if (script.startsWith(setStatePrefix)) {
      final reqIdx = script.lastIndexOf(');requestAnimationFrame(');
      final endIdx = reqIdx >= 0 ? reqIdx : script.lastIndexOf(');');
      if (endIdx > setStatePrefix.length) {
        final jsonStr = script.substring(setStatePrefix.length, endIdx);
        _invokeHelper.callAsFunction(null, 'setState'.toJS, jsonStr.toJS);
        if (reqIdx >= 0) {
          final keyMatch = RegExp(r'key:("(?:[^"\\]|\\.)*")').firstMatch(
            script.substring(reqIdx),
          );
          if (keyMatch != null) {
            final keyJson = keyMatch.group(1)!;
            jsWin.callMethod(
              'requestAnimationFrame'.toJS,
              ((JSAny? _) {
                jsWin.callMethod(
                  'requestAnimationFrame'.toJS,
                  ((JSAny? _) {
                    if (!_disposed) {
                      onMessage('{"type":"presented","key":$keyJson}');
                    }
                  }).toJS,
                );
              }).toJS,
            );
          }
        }
      }
      return;
    }
    if (script.startsWith(addLogosPrefix)) {
      final endIdx = script.lastIndexOf(');');
      if (endIdx > addLogosPrefix.length) {
        final jsonStr = script.substring(addLogosPrefix.length, endIdx);
        _invokeHelper.callAsFunction(null, 'addPoiLogos'.toJS, jsonStr.toJS);
      }
      return;
    }
    if (script.startsWith(setRenderPrefix)) {
      final enabled = script.contains('true');
      final map = jsWin['WayFloMap'];
      if (map != null && map.isA<JSObject>()) {
        final mapObj = map as JSObject;
        if (mapObj.has('setRenderingEnabled')) {
          mapObj.callMethod('setRenderingEnabled'.toJS, enabled.toJS);
        }
      }
      return;
    }
    if (script.contains('dispose()')) {
      final map = jsWin['WayFloMap'];
      if (map != null && map.isA<JSObject>()) {
        final mapObj = map as JSObject;
        if (mapObj.has('dispose')) {
          mapObj.callMethod('dispose'.toJS);
        }
      }
    }
  }

  @override
  Future<Object?> evalResult(String script) async {
    if (_disposed) return null;
    _installChannel();
    final win = _iframe.contentWindow;
    if (win == null) return null;
    final jsWin = win as JSObject;
    final doc = _iframe.contentDocument;
    return '{"state":"${doc?.readyState ?? ''}","bridge":"${jsWin.has('WayFloMap') ? 'object' : 'undefined'}","native":"${jsWin.has('WayFloNative') ? 'object' : 'undefined'}"}';
  }

  @override
  void dispose() {
    _disposed = true;
    _earlyTimer?.cancel();
    try {
      final win = _iframe.contentWindow;
      if (win != null) {
        final map = (win as JSObject)['WayFloMap'];
        if (map != null && map.isA<JSObject>()) {
          final mapObj = map as JSObject;
          if (mapObj.has('dispose')) {
            mapObj.callMethod('dispose'.toJS);
          }
        }
      }
    } on Object {
      // Ignore teardown errors when iframe is already detached.
    }
  }
}
