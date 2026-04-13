import 'dart:async';
import 'dart:convert';

import 'package:mariner_module/mariner_config.dart';
import 'package:mariner_module/mariner_message.dart';
import 'package:webview_flutter/webview_flutter.dart';

class MarinerWebViewController {
  final WebViewController _controller;
  final Map<String, Completer<MarinerMessage>> _pendingRequests = {};
  int _callbackIdCounter = 0;

  MarinerWebViewController(this._controller);

  // CallbackId 생성
  String _generateCallbackId() => 'cb_${_callbackIdCounter++}';

  // 네이티브 --> 웹 요청
  Future<void> send(MarinerMessage request) async {
    final js = "window.${MarinerFunction.send}(${jsonEncode(request.toJson())})";
    await runJavaScript(js);
  }

  // 네이티브 --> 웹 요청 (Async)
  Future<MarinerMessage> sendAsync(MarinerMessage request) async {
    final callbackId = request.callbackId ?? _generateCallbackId();
    final completer = Completer<MarinerMessage>();
    _pendingRequests[callbackId] = completer;

    final message = MarinerMessage(
      type: MarinerMessageType.request,
      action: request.action,
      callbackId: callbackId,
      data: request.data,
    );
    final js = "window.${MarinerFunction.sendAsync}(${jsonEncode(message.toJson())})";
    await runJavaScript(js);

    return completer.future;
  }

  // 네이티브 --> 웹뷰 응답
  Future<void> sendResponse(MarinerMessage response) async {
    final js = "window.${MarinerFunction.sendResponse}(${jsonEncode(response.toJson())})";
    await runJavaScript(js);
  }

  // 웹뷰 --> 네이티브 응답 수신
  void onResponseMessageReceived(MarinerMessage response) {
    final callbackId = response.callbackId;
    if (callbackId == null) return;
    _pendingRequests.remove(callbackId)?.complete(response);
  }


  // 그외 WebViewController 기능

  Future<void> loadUrl(String url) =>
      _controller.loadRequest(Uri.parse(url));

  Future<void> runJavaScript(String js) =>
      _controller.runJavaScript(js);

  Future<String?> runJavaScriptReturningResult(String js) async {
    final result = await _controller.runJavaScriptReturningResult(js);
    return result.toString();
  }

  Future<void> reload() => _controller.reload();

  Future<bool> canGoBack() => _controller.canGoBack();

  Future<void> goBack() => _controller.goBack();
}