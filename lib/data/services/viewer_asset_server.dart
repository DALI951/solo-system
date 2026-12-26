import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';

/// Tiny loopback-only static asset server for `assets/viewer/` so Android WebView
/// can natively `fetch()` offline Three.js modules, binary `.bin` rigs/clips, JSON
/// headers, and skin textures without file:// CORS blocks or base64 bloat.
class ViewerAssetServer {
  ViewerAssetServer._();

  static HttpServer? _server;
  static Future<String>? _bootFuture;

  static Future<String> ensureStarted() {
    if (_server != null) {
      return Future.value('http://127.0.0.1:${_server!.port}/anatomy.html');
    }
    _bootFuture ??= _start();
    return _bootFuture!;
  }

  static Future<String> _start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen(_handleRequest);
    return 'http://127.0.0.1:${server.port}/anatomy.html';
  }

  static Future<void> _handleRequest(HttpRequest req) async {
    try {
      var rel = Uri.decodeComponent(req.uri.path);
      if (rel.startsWith('/')) rel = rel.substring(1);
      if (rel.isEmpty) rel = 'anatomy.html';
      // Block path traversal strictly
      if (rel.contains('..') || rel.contains('\\')) {
        req.response.statusCode = HttpStatus.forbidden;
        await req.response.close();
        return;
      }

      final assetPath = 'assets/viewer/$rel';
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);

      req.response.headers.set('Content-Type', _mimeFor(rel));
      req.response.headers.set('Access-Control-Allow-Origin', '*');
      req.response.headers.set('Cache-Control', 'public, max-age=3600');
      req.response.add(bytes);
      await req.response.close();
    } catch (_) {
      req.response.statusCode = HttpStatus.notFound;
      await req.response.close();
    }
  }

  static String _mimeFor(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.html')) return 'text/html; charset=utf-8';
    if (lower.endsWith('.js') || lower.endsWith('.mjs')) return 'application/javascript; charset=utf-8';
    if (lower.endsWith('.json')) return 'application/json; charset=utf-8';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.svg')) return 'image/svg+xml';
    if (lower.endsWith('.css')) return 'text/css; charset=utf-8';
    if (lower.endsWith('.bin')) return 'application/octet-stream';
    return 'application/octet-stream';
  }
}
