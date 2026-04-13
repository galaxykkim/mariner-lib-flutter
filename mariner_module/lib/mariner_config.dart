enum MarinerMessageType {
  request,
  response,
  unknown;

  static MarinerMessageType fromString(String value) {
    return MarinerMessageType.values.firstWhere(
          (e) => e.name == value,
      orElse: () => MarinerMessageType.unknown,
    );
  }
}

// JSON 직렬화에 사용되는 키 상수 정의.
class MarinerMessageKey {
  MarinerMessageKey._();
  static const String callbackId = 'callbackId';
  static const String action = 'action';
  static const String data = 'data';
  static const String success = 'success';
  static const String error = 'error';
  static const String type = 'type';
}

// 네이티브 --> 웹뷰 데이터 전달을 위한 Javascript 함수명
class MarinerFunction {
  static String send = "postMessage";
  static String sendAsync = "postMessage";
  static String sendResponse = "resolveCallback";
}