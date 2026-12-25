import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../theme.dart';

class AnatomyViewportController {
  WebViewController? _web;
  bool _ready = false;
  Map<String, dynamic>? _pendingState;

  void _attach(WebViewController c) {
    _web = c;
  }

  void _markReady() {
    _ready = true;
    if (_pendingState != null) {
      updateState(_pendingState!);
      _pendingState = null;
    }
  }

  Future<void> updateState(Map<String, dynamic> state) async {
    if (!_ready || _web == null) {
      _pendingState = state;
      return;
    }
    final encoded = jsonEncode(state);
    try {
      await _web!.runJavaScript('window.SoloBridge && window.SoloBridge.setState($encoded);');
    } catch (_) {}
  }

  Future<void> snapAngle(String side) async {
    if (!_ready || _web == null) return;
    try {
      await _web!.runJavaScript('window.SoloBridge && window.SoloBridge.snapAngle("$side");');
    } catch (_) {}
  }
}

/// Hardware-accelerated offline WebGL 3D Sculpted Anatomy + GPU Skinning viewport.
/// Gracefully displays a placeholder when running headless widget tests on desktop hosts.
class AnatomyViewport extends StatefulWidget {
  const AnatomyViewport({
    super.key,
    required this.controller,
    required this.initialState,
    this.onMuscleTap,
    this.onPhotoProportions,
  });

  final AnatomyViewportController controller;
  final Map<String, dynamic> initialState;
  final void Function(String muscleKey)? onMuscleTap;
  final void Function(double shoulderScale, double waistScale)? onPhotoProportions;

  @override
  State<AnatomyViewport> createState() => _AnatomyViewportState();
}

class _AnatomyViewportState extends State<AnatomyViewport> {
  WebViewController? _webController;
  bool _supportedPlatform = false;

  @override
  void initState() {
    super.initState();
    _supportedPlatform = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS) &&
        WebViewPlatform.instance != null;

    if (_supportedPlatform) {
      final ctrl = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.transparent)
        ..addJavaScriptChannel(
          'SoloChannel',
          onMessageReceived: (JavaScriptMessage msg) {
            try {
              final data = jsonDecode(msg.message) as Map<String, dynamic>;
              if (data['type'] == 'ready') {
                widget.controller._markReady();
                widget.controller.updateState(widget.initialState);
              } else if (data['type'] == 'muscleTap' && widget.onMuscleTap != null) {
                HapticFeedback.selectionClick();
                widget.onMuscleTap!(data['muscle'].toString());
              } else if (data['type'] == 'photoProportions' && widget.onPhotoProportions != null) {
                final sh = (data['shoulderScale'] as num?)?.toDouble();
                final wa = (data['waistScale'] as num?)?.toDouble();
                if (sh != null && wa != null) {
                  widget.onPhotoProportions!(sh, wa);
                }
              }
            } catch (_) {}
          },
        )
        ..loadFlutterAsset('assets/viewer/anatomy.html');
      _webController = ctrl;
      widget.controller._attach(ctrl);
    }
  }

  @override
  void didUpdateWidget(covariant AnatomyViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_supportedPlatform) {
      widget.controller.updateState(widget.initialState);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_supportedPlatform || _webController == null) {
      return Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [
              SoloColors.cyan.withValues(alpha: 0.14),
              SoloColors.voidBg,
            ],
          ),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.accessibility_new_rounded, size: 64, color: SoloColors.cyan),
            SizedBox(height: 8),
            Text(
              '3D SCULPTED ANATOMY VIEWPORT',
              style: TextStyle(
                color: SoloColors.cyan,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
      );
    }

    return WebViewWidget(controller: _webController!);
  }
}
