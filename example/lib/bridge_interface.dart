import 'package:mariner_module/mariner_config.dart';
import 'package:mariner_module/mariner_interface.dart';
import 'package:mariner_module/mariner_message.dart';

// Web → Native
enum BridgeAction { event_2_1, event_2_2, event_2_3 }

class BridgeInterface extends MarinerInterface<BridgeAction> {
  BridgeInterface({required this.onLog}) : super(BridgeAction.values);

  final void Function(String) onLog;

  @override
  String get name => 'Bridge';

  // ── Web → Native ───────────────────────────────────────────────

  @override
  Future<void> onReceived(BridgeAction action, MarinerMessage message) async {
    switch (action) {
      case BridgeAction.event_2_1:
        onLog('[Native] ← Web [event_2_1]: ${message.toJson()}');

      case BridgeAction.event_2_2:
        onLog('[Native] ← Web [event_2_2]: ${message.toJson()}');

      case BridgeAction.event_2_3:
        onLog('[Native] ← Web [event_2_3]: ${message.toJson()}');
        onLog('[Native] will respond in 3s...');
        Future.delayed(const Duration(seconds: 3), () async {
          await successCallback(message, {'value': 'Native value after 3s'});
          onLog('[Native] → Web [response to event_2_3]: sent (3s later)');
        });
    }
  }

  // ── Native → Web ───────────────────────────────────────────────

  // event_1_1: 단방향, 응답 없음
  Future<void> event1_1() async {
    final request = MarinerMessage(
      type: MarinerMessageType.request,
      action: 'event_1_1',
      data: {'message': 'Hello from native [event_1_1]'},
    );
    onLog('[Native] → Web [event_1_1]: ${request.toJson()}');
    await controller.send(request);
  }

  // event_1_2: 웹이 즉시 응답
  Future<void> event1_2() async {
    final request = MarinerMessage(
      type: MarinerMessageType.request,
      action: 'event_1_2',
      data: {'message': 'Hello from native [event_1_2]'},
    );
    onLog('[Native] → Web [event_1_2]: ${request.toJson()}');
    final response = await controller.sendAsync(request);
    onLog('[Native] ← Web [response]: ${response.toJson()}');
  }

  // event_1_3: 웹이 3초 후 응답
  Future<void> event1_3() async {
    final request = MarinerMessage(
      type: MarinerMessageType.request,
      action: 'event_1_3',
      data: {'message': 'Hello from native [event_1_3]'},
    );
    onLog('[Native] → Web [event_1_3] (waiting 3s...): ${request.toJson()}');
    final response = await controller.sendAsync(request);
    onLog('[Native] ← Web [response (3s later)]: ${response.toJson()}');
  }
}
