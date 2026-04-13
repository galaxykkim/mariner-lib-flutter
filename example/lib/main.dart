import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mariner_module/mariner_webview.dart';
import 'package:mariner_module/mariner_webview_controller.dart';

import 'bridge_interface.dart';

// ──────────────────────────────────────────────────────────────
// 앱 진입점
// ──────────────────────────────────────────────────────────────
void main() {
  runApp(const MaterialApp(
    title: 'Mariner Module Example',
    home: ExampleScreen(),
  ));
}

// ──────────────────────────────────────────────────────────────
// 예제 화면
//
// [상단] 로그 영역  - 네이티브/웹 양쪽 메시지 흐름을 텍스트로 표시
// [중간] 웹뷰 영역  - 웹뷰 안에도 로그 + 버튼 3개 포함
// [하단] 버튼 영역  - 네이티브 → 웹뷰 메시지 전송 버튼 3개
// ──────────────────────────────────────────────────────────────
class ExampleScreen extends StatefulWidget {
  const ExampleScreen({super.key});

  @override
  State<ExampleScreen> createState() => _ExampleScreenState();
}

class _ExampleScreenState extends State<ExampleScreen> {
  // 로그
  final List<String> _logs = [];
  final ScrollController _logScroll = ScrollController();

  // 웹뷰 컨트롤러 (onControllerReady 콜백에서 할당)
  MarinerWebViewController? _ctrl;

  // 웹뷰 → 네이티브 메시지 처리 인터페이스
  late final BridgeInterface _bridge = BridgeInterface(onLog: _log);

  String? _htmlSource;

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/web.html').then((html) {
      setState(() => _htmlSource = html);
    });
  }

  @override
  void dispose() {
    _logScroll.dispose();
    super.dispose();
  }

  // 로그 추가 + 스크롤을 맨 아래로
  void _log(String message) {
    if (!mounted) return;
    final now = DateTime.now();
    final ts = '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:'
        '${now.second.toString().padLeft(2, '0')}';
    setState(() => _logs.add('[$ts] $message'));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_logScroll.hasClients) {
        _logScroll.animateTo(
          _logScroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ── UI ────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mariner Module Example'),
        backgroundColor: Colors.indigo.shade100,
      ),
      body: SafeArea(
        child: Column(
        children: [
          // ── 로그 영역 ──
          Container(
            height: 200,
            width: double.infinity,
            color: Colors.grey.shade900,
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Log',
                        style: TextStyle(
                            color: Colors.green.shade400,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                    GestureDetector(
                      onTap: () => setState(() => _logs.clear()),
                      child: Text('clear',
                          style: TextStyle(
                              color: Colors.grey.shade500, fontSize: 11)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: ListView.builder(
                    controller: _logScroll,
                    itemCount: _logs.length,
                    itemBuilder: (_, i) => Text(
                      _logs[i],
                      style: const TextStyle(
                          color: Colors.greenAccent,
                          fontSize: 11,
                          fontFamily: 'monospace'),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── 웹뷰 영역 ──
          Expanded(
            child: _htmlSource == null
                ? const SizedBox.shrink()
                : MarinerWebView(
                    htmlSource: _htmlSource,
                    interfaces: [_bridge],
                    onControllerReady: (controller) {
                      _ctrl = controller;
                      _log('[System] WebView ready');
                    },
                  ),
          ),

          // ── 네이티브 버튼 영역 ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              border: Border(top: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Native → WebView',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey)),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ElevatedButton(
                          onPressed: _ctrl == null ? null : _bridge.event1_1,
                          child: const Text('event_1_1')),
                      const SizedBox(width: 8),
                      ElevatedButton(
                          onPressed: _ctrl == null ? null : _bridge.event1_2,
                          child: const Text('event_1_2')),
                      const SizedBox(width: 8),
                      ElevatedButton(
                          onPressed: _ctrl == null ? null : _bridge.event1_3,
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange.shade200),
                          child: const Text('event_1_3')),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }
}
