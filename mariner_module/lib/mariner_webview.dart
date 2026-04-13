import 'package:flutter/material.dart';
import 'package:mariner_module/mariner_config.dart';
import 'package:mariner_module/mariner_interface.dart';
import 'package:mariner_module/mariner_message.dart';
import 'package:mariner_module/mariner_webview_controller.dart';
import 'package:webview_flutter/webview_flutter.dart';

class MarinerWebView extends StatefulWidget {
  final String? url;
  final String? htmlSource;
  final List<MarinerInterface> interfaces;
  final NavigationDelegate? navigationDelegate;
  final void Function(MarinerWebViewController)? onControllerReady;

  const MarinerWebView({
    super.key,
    this.url,
    this.htmlSource,
    this.interfaces = const [],
    this.navigationDelegate,
    this.onControllerReady,
  });

  @override
  State<StatefulWidget> createState() => _JsWebViewState();
}

class _JsWebViewState extends State<MarinerWebView> {
  late final WebViewController _rawController;
  late final MarinerWebViewController _controller;

  @override
  void initState() {
    super.initState();

    if (widget.url == null && widget.htmlSource == null) {
      throw Exception("반드시 url 혹은 htmlSource를 전달해야 합니다.");
    }
    _initJsWebViewController();
  }

  @override
  void dispose() {
    for (final interface in widget.interfaces) {
      _rawController.removeJavaScriptChannel(interface.name);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: _rawController);
  }

  void _initJsWebViewController() {
    _rawController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (int progress) {
          debugPrint('>>> MarinerWebView [onProgress] $progress');
          widget.navigationDelegate?.onProgress?.call(progress);
        },
        onPageStarted: (String url) {
          debugPrint('>>> MarinerWebView [onPageStarted] $url');
          widget.navigationDelegate?.onPageStarted?.call(url);
        },
        onPageFinished: (String url) {
          debugPrint('>>> MarinerWebView [onPageFinished] $url');
          widget.navigationDelegate?.onPageFinished?.call(url);
        },
        onWebResourceError: (WebResourceError error) {
          debugPrint('>>> MarinerWebView [onWebResourceError] $error');
          widget.navigationDelegate?.onWebResourceError?.call(error);
        },
        onNavigationRequest: (NavigationRequest request) {
          debugPrint('>>> MarinerWebView [onNavigationRequest] $request');
          return NavigationDecision.navigate;
        },
      ));

    _controller = MarinerWebViewController(_rawController);

    for (final interface in widget.interfaces) {
      interface.controller = _controller;
      _rawController.addJavaScriptChannel(
        interface.name,
        onMessageReceived: (JavaScriptMessage message) {
          try {
            final jsMessage = MarinerMessage.fromJson(message.message);
            debugPrint('>>> MarinerWebView [${interface.name}][${jsMessage
                .action}]: ${jsMessage.toJson()}');
            if (jsMessage.type == MarinerMessageType.response &&
                jsMessage.callbackId != null) {
              _controller.onResponseMessageReceived(jsMessage);
            } else {
              interface.onMessageReceived(jsMessage);
            }
          } catch (error) {
            debugPrint('>>> MarinerWebView [${interface.name}][error]: $error');
          }
        },
      );
    }

    if (widget.url != null) {
      _rawController.loadRequest(Uri.parse(widget.url!));
    } else if (widget.htmlSource != null) {
      _rawController.loadHtmlString(widget.htmlSource!);
    }

    // initState() 내 동기 호출 시 부모의 빌드 도중 setState가 실행되는 것을 방지
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onControllerReady?.call(_controller);
    });
  }

}