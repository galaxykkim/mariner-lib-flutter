# mariner-lib-flutter

Flutter WebView와 JavaScript 사이의 양방향 메시지 브릿지를 손쉽게 구현하는 Flutter 패키지입니다.

## 특징

- **양방향 통신**: Native → Web, Web → Native 양방향 메시지 전송 지원
- **비동기 요청/응답**: `callbackId` 기반의 Promise 방식 비동기 통신 지원
- **Enum 기반 액션 라우팅**: `MarinerInterface<T>`를 통한 타입 안전한 액션 디스패치
- **JSON 직렬화**: `MarinerMessage`의 `toJson()` / `fromJson()` 자동 처리

## 요구 사항

| 항목 | 버전 |
|------|------|
| Dart SDK | `^3.5.0` |
| Flutter | `>=3.10.0` |
| webview_flutter | `^4.10.0` |

## 설치

`pubspec.yaml`에 의존성을 추가합니다.

```yaml
dependencies:
  mariner_module:
    path: ../mariner_module  # 로컬 경로 또는 pub.dev 버전 지정
```

## 구성 요소

### `MarinerWebView`

JS 브릿지가 내장된 Flutter WebView 위젯입니다.

| 파라미터 | 타입 | 설명 |
|----------|------|------|
| `url` | `String?` | 로드할 URL |
| `htmlSource` | `String?` | 직접 렌더링할 HTML 문자열 |
| `interfaces` | `List<MarinerInterface>` | 등록할 JS 브릿지 인터페이스 목록 |
| `navigationDelegate` | `NavigationDelegate?` | 페이지 로드 이벤트 핸들러 |
| `onControllerReady` | `void Function(MarinerWebViewController)?` | 컨트롤러 준비 완료 콜백 |

> `url`과 `htmlSource` 중 하나는 반드시 전달해야 합니다.

---

### `MarinerWebViewController`

Native ↔ Web 간 메시지 전송을 담당하는 컨트롤러입니다.

| 메서드 | 설명 |
|--------|------|
| `send(message)` | Native → Web 단방향 메시지 전송 |
| `sendAsync(message)` | Native → Web 비동기 요청 (Web의 응답을 `Future`로 반환) |
| `sendResponse(message)` | Web → Native 요청에 대한 응답 전송 |
| `loadUrl(url)` | 새 URL 로드 |
| `runJavaScript(js)` | 임의의 JavaScript 실행 |
| `reload()` | 페이지 새로고침 |
| `canGoBack()` / `goBack()` | 뒤로 가기 지원 |

---

### `MarinerInterface<T extends Enum>`

Web → Native 메시지를 수신하고 Enum 기반으로 라우팅하는 추상 클래스입니다.

```dart
abstract class MarinerInterface<T extends Enum> {
  String get name;                                          // JS 채널명
  Future<void> onReceived(T action, MarinerMessage message); // 액션 처리
}
```

서브클래스에서는 `successCallback()` / `failedCallback()`으로 Web에 응답할 수 있습니다.

---

### `MarinerMessage`

Native ↔ Web 간 전달되는 메시지 모델입니다.

| 필드 | 타입 | 설명 |
|------|------|------|
| `type` | `MarinerMessageType` | `request` / `response` / `unknown` |
| `action` | `String` | 수행할 액션 이름 |
| `callbackId` | `String?` | 비동기 요청 식별자 (응답 매칭에 사용) |
| `data` | `Map<String, dynamic>` | 전달 데이터 |
| `success` | `bool?` | 응답 성공 여부 |
| `error` | `String?` | 오류 메시지 |

## 사용 방법

### 1. 인터페이스 정의

Web → Native로 수신할 액션을 Enum으로 정의하고, `MarinerInterface<T>`를 구현합니다.

```dart
// Web → Native 액션 정의
enum BridgeAction { getUserInfo, showAlert, fetchData }

class BridgeInterface extends MarinerInterface<BridgeAction> {
  BridgeInterface() : super(BridgeAction.values);

  @override
  String get name => 'Bridge'; // JavaScript 채널명: window.Bridge.postMessage(...)

  @override
  Future<void> onReceived(BridgeAction action, MarinerMessage message) async {
    switch (action) {
      case BridgeAction.getUserInfo:
        // 비동기 응답이 필요한 경우
        await successCallback(message, {'userId': '123', 'name': 'Flutter User'});

      case BridgeAction.showAlert:
        // 단방향 수신 처리
        print('Alert from Web: ${message.data['text']}');

      case BridgeAction.fetchData:
        // 실패 응답
        await failedCallback(message, 'Network error');
    }
  }
}
```

### 2. `MarinerWebView` 위젯 사용

```dart
class MyScreen extends StatefulWidget {
  const MyScreen({super.key});

  @override
  State<MyScreen> createState() => _MyScreenState();
}

class _MyScreenState extends State<MyScreen> {
  MarinerWebViewController? _controller;
  late final BridgeInterface _bridge = BridgeInterface();

  @override
  Widget build(BuildContext context) {
    return MarinerWebView(
      url: 'https://example.com',
      interfaces: [_bridge],
      onControllerReady: (controller) {
        setState(() => _controller = controller);
      },
    );
  }
}
```

### 3. Native → Web 메시지 전송

```dart
// 단방향 전송 (응답 없음)
await _controller!.send(
  MarinerMessage(
    type: MarinerMessageType.request,
    action: 'updateTheme',
    data: {'theme': 'dark'},
  ),
);

// 비동기 요청 (Web의 응답 대기)
final response = await _controller!.sendAsync(
  MarinerMessage(
    type: MarinerMessageType.request,
    action: 'getToken',
    data: {},
  ),
);

if (response.success == true) {
  print('Token: ${response.data['token']}');
}
```

## JavaScript 연동 방법

### Web → Native 호출

```javascript
// 단방향 전송
Bridge.postMessage(JSON.stringify({
  type: 'request',
  action: 'showAlert',
  data: { text: 'Hello from Web!' }
}));

// 비동기 요청 (Native의 응답 대기)
function fetchUserInfo() {
  return new Promise((resolve, reject) => {
    const callbackId = 'cb_' + Date.now();

    // 응답 콜백 등록
    window._callbacks = window._callbacks || {};
    window._callbacks[callbackId] = { resolve, reject };

    Bridge.postMessage(JSON.stringify({
      type: 'request',
      action: 'getUserInfo',
      callbackId: callbackId,
      data: {}
    }));
  });
}
```

### Native → Web 수신

Native로부터 메시지를 수신하려면 `window.postMessage`를 구현합니다.

```javascript
// Native → Web 메시지 수신
window.postMessage = function(jsonString) {
  const message = JSON.parse(jsonString);
  console.log('Received from Native:', message);
  // message.action, message.data 처리
};

// Native의 sendAsync 요청에 대한 응답 수신
window.resolveCallback = function(jsonString) {
  const response = JSON.parse(jsonString);
  const cb = window._callbacks?.[response.callbackId];
  if (cb) {
    delete window._callbacks[response.callbackId];
    if (response.success) {
      cb.resolve(response.data);
    } else {
      cb.reject(response.error);
    }
  }
};
```

## 메시지 흐름

```
┌─────────────────────────────────────────────────────────────────┐
│                        통신 방향                                 │
├───────────────────────┬─────────────────────────────────────────┤
│  Native → Web (단방향) │ controller.send()                       │
│                       │ → window.postMessage(json)              │
├───────────────────────┼─────────────────────────────────────────┤
│  Native → Web (비동기) │ controller.sendAsync()                  │
│                       │ → window.postMessage(json + callbackId) │
│                       │ ← window.resolveCallback(response)      │
├───────────────────────┼─────────────────────────────────────────┤
│  Web → Native         │ Bridge.postMessage(json)                │
│                       │ → MarinerInterface.onReceived()         │
│                       │ ← successCallback() / failedCallback()  │
└───────────────────────┴─────────────────────────────────────────┘
```

## CHANGELOG

### 1.0.0 (2026-04-11)

- `MarinerWebView`: JS 브릿지가 내장된 Flutter WebView 위젯
- `MarinerWebViewController`: Native ↔ Web 메시지 전송 컨트롤러 (단방향/비동기 요청 지원)
- `MarinerInterface<T>`: Enum 기반 액션 라우팅 추상 클래스
- `MarinerMessage`: Native ↔ Web 메시지 모델 (JSON 직렬화 지원)
