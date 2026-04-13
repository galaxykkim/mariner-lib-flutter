import 'dart:convert';

import 'package:mariner_module/mariner_config.dart';

class MarinerMessage {
  final MarinerMessageType type;
  final String action;
  final String? callbackId;
  final Map<String, dynamic> data;
  final bool? success;
  final String? error;

  MarinerMessage({
    required this.type,
    required this.action,
    this.callbackId,
    this.data = const {},
    this.success,
    this.error,
  });

  factory MarinerMessage.fromJson(String jsonString) {
    final Map<String, dynamic> map = jsonDecode(jsonString);
    return MarinerMessage(
      type: MarinerMessageType.fromString(map[MarinerMessageKey.type] ?? ''),
      action: map[MarinerMessageKey.action] ?? '',
      callbackId: map[MarinerMessageKey.callbackId],
      data: map[MarinerMessageKey.data] ?? {},
      success: map[MarinerMessageKey.success],
      error: map[MarinerMessageKey.error],
    );
  }

  String toJson() {
    return jsonEncode({
      MarinerMessageKey.type: type.name,
      MarinerMessageKey.action: action,
      if (callbackId != null) MarinerMessageKey.callbackId: callbackId,
      MarinerMessageKey.data: data,
      if (success != null) MarinerMessageKey.success: success,
      if (error != null) MarinerMessageKey.error: error,
    });
  }
}