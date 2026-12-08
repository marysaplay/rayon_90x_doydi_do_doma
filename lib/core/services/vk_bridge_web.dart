import 'dart:convert';
import 'dart:js_interop';

@JS('vkBridgeHelper.send')
external JSPromise<JSString> _jsVkBridgeSend(JSString method, JSString paramsJson);

@JS('window.open')
external JSAny? _jsWindowOpen(JSString url, JSString target);

Future<Map<String, dynamic>> sendVkBridgeMethod(
  String method, [
  Map<String, dynamic>? params,
]) async {
  final jsonParams = jsonEncode(params ?? {});
  final jsResult = await _jsVkBridgeSend(method.toJS, jsonParams.toJS).toDart;
  final raw = jsResult.toDart;
  if (raw.isEmpty) return {};
  return jsonDecode(raw) as Map<String, dynamic>;
}

/// Мгновенный переход в группу ВК в верхнем фрейме (_top).
/// Решает проблему блокировки ссылок в iOS Safari внутри iframe ВКонтакте.
void openVkGroupUrl(String url) {
  _jsWindowOpen(url.toJS, '_top'.toJS);
}
