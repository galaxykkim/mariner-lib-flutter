import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:mariner_module/mariner_config.dart';
import 'package:mariner_module/mariner_message.dart';
import 'package:mariner_module/mariner_webview_controller.dart';

abstract class MarinerInterface<T extends Enum> {
  /// 서브클래스 생성자에서 `super(T.values)` 형태로 전달.
  MarinerInterface(this._actions);

  final List<T> _actions;

  String get name;
  late MarinerWebViewController controller;

  /// action 문자열 → enum 변환. 알 수 없는 action이면 null 반환.
  T? parseAction(String action) =>
      _actions.firstWhereOrNull((e) => e.name == action);

  /// enum으로 dispatch되는 실제 처리 메서드.
  Future<void> onReceived(T action, MarinerMessage message);

  // 웹뷰 --> 네이티브 데이터 수신
  Future<void> onMessageReceived(MarinerMessage message) async {
    final action = parseAction(message.action);
    if (action == null) {
      debugPrint('[MarinerInterface][$name] Unknown action: ${message.action}');
      return;
    }
    await onReceived(action, message);
  }

  // 네이티브 --> 웹뷰 : 성공 응답
  Future<void> successCallback(MarinerMessage request, Map<String, dynamic> data) async {
    if (request.callbackId == null) return;

    final response = MarinerMessage(
      type: MarinerMessageType.response,
      action: request.action,
      callbackId: request.callbackId,
      success: true,
      data: data,
    );
    controller.sendResponse(response);
  }

  // 네이티브 --> 웹뷰 : 실패 응답
  Future<void> failedCallback(MarinerMessage request, String error) async {
    if (request.callbackId == null) return;

    final response = MarinerMessage(
      type: MarinerMessageType.response,
      action: request.action,
      callbackId: request.callbackId,
      success: false,
      error: error,
    );
    controller.sendResponse(response);
  }
}