Future<Map<String, dynamic>> sendVkBridgeMethod(
  String method, [
  Map<String, dynamic>? params,
]) async {
  throw UnsupportedError('VK Bridge доступен только в Web-сборке');
}

void openVkGroupUrl(String url) {
  throw UnsupportedError('openVkGroupUrl доступен только в Web-сборке');
}
