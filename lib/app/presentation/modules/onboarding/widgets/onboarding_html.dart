import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Local presentation. Only the Flutter controller can persist or finish it.
class OnboardingHtml extends StatefulWidget {
  const OnboardingHtml({
    super.key,
    required this.greeting,
    required this.initialStage,
    required this.reduceMotion,
    required this.onStage,
    required this.onStart,
    required this.onFailure,
  });

  final String greeting;
  final int initialStage;
  final bool reduceMotion;
  final ValueChanged<int> onStage;
  final Future<void> Function() onStart;
  final VoidCallback onFailure;

  @override
  State<OnboardingHtml> createState() => _OnboardingHtmlState();
}

class _OnboardingHtmlState extends State<OnboardingHtml> {
  static const _asset = 'assets/welcome/index.html';
  WebViewController? _web;
  late final AppLifecycleListener _lifecycle;
  Timer? _timeout;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: () {
        if (_ready) unawaited(_run('window.welcome.pause()'));
      },
    );
    _timeout = Timer(const Duration(seconds: 8), _fail);
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final web = WebViewController();
      await web.setBackgroundColor(const Color(0xff071124));
      await web.setJavaScriptMode(JavaScriptMode.unrestricted);
      await web.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) =>
              request.url == 'file:///android_asset/flutter_assets/$_asset'
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          onWebResourceError: (error) {
            if (error.isForMainFrame == true) _fail();
          },
        ),
      );
      await web.addJavaScriptChannel(
        'Direcao',
        onMessageReceived: (event) {
          if (mounted && !_failed) unawaited(_message(event.message));
        },
      );
      if (!mounted || _failed) return;
      setState(() => _web = web);
      await web.loadFlutterAsset(_asset);
    } catch (error) {
      debugPrint('Falha ao carregar a apresentação HTML: $error');
      _fail();
    }
  }

  void _fail() {
    if (!mounted || _failed) return;
    _failed = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onFailure();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  Future<void> _message(String message) async {
    if (message == 'ready') {
      await _run(
        'window.welcome.configure(${jsonEncode(widget.greeting)},'
        '${widget.reduceMotion},${widget.initialStage})',
      );
      if (!mounted || _failed) return;
      _timeout?.cancel();
      setState(() => _ready = true);
    } else if (message == 'start' && _ready) {
      await widget.onStart();
      if (mounted) await _run('window.welcome.unlock()');
    } else if (const {'stage:0', 'stage:1', 'stage:2'}.contains(message)) {
      widget.onStage(int.parse(message[6]));
    }
  }

  Future<void> _run(String script) async {
    try {
      await _web?.runJavaScript(script);
    } catch (_) {
      _fail();
    }
  }

  @override
  void didUpdateWidget(OnboardingHtml oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_ready && widget.reduceMotion != oldWidget.reduceMotion) {
      unawaited(_run('setMotion(${widget.reduceMotion})'));
    }
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _lifecycle.dispose();
    _web?.removeJavaScriptChannel('Direcao');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (_web != null) WebViewWidget(controller: _web!),
      if (!_ready)
        const ColoredBox(
          color: Color(0xff071124),
          child: Center(child: CircularProgressIndicator()),
        ),
    ],
  );
}
