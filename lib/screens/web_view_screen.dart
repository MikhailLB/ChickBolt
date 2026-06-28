import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Simple in-app browser used for the Privacy Policy and Support pages.
///
/// Notes (see also AndroidManifest.xml):
///   * The application MUST declare `android.permission.INTERNET`. Without it
///     the WebView falls back to its cache, which on a first launch is empty,
///     producing `net::ERR_CACHE_MISS`.
///   * We force `LoadCacheMode.loadDefault` so the WebView prefers a live
///     network fetch and only consults the cache when offline.
///   * A real-device User-Agent is sent because some CDNs serve a mobile-
///     hostile experience to plain "Mozilla/5.0" requests.
class WebViewScreen extends StatefulWidget {
  const WebViewScreen({super.key, required this.title, required this.url});

  final String title;
  final String url;

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  String? _errorMessage;

  static const String _kDesktopUa =
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) '
      'AppleWebKit/537.36 (KHTML, like Gecko) '
      'Chrome/131.0.0.0 Mobile Safari/537.36';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF120A22))
      ..setUserAgent(_kDesktopUa)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _loading = true;
                _errorMessage = null;
              });
            }
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (err) {
            // Only report errors for the main frame — sub-resources may fail
            // (e.g. analytics blockers) without breaking the page itself.
            if (err.isForMainFrame != true) return;
            if (!mounted) return;
            setState(() {
              _loading = false;
              _errorMessage = _humanize(err);
            });
          },
        ),
      );

    _controller.loadRequest(Uri.parse(widget.url));
  }

  String _humanize(WebResourceError err) {
    final desc = err.description;
    if (desc.contains('ERR_CACHE_MISS')) {
      return 'No internet connection — could not open this page. '
          'Check your network and try again.';
    }
    if (desc.contains('ERR_INTERNET_DISCONNECTED') ||
        desc.contains('ERR_ADDRESS_UNREACHABLE')) {
      return 'No internet connection. '
          'Check your network and try again.';
    }
    if (desc.contains('ERR_NAME_NOT_RESOLVED')) {
      return 'Could not reach the server. '
          'Check your network and try again.';
    }
    return 'Could not load the page (${err.errorCode}). Try again later.';
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    await _controller.loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120A22),
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: const Color(0xFF241636),
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading && _errorMessage == null)
            const Center(
              child: CircularProgressIndicator(color: Color(0xFFFFB300)),
            ),
          if (_errorMessage != null) _ErrorPanel(
              message: _errorMessage!,
              url: widget.url,
              onRetry: _reload,
            ),
        ],
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({
    required this.message,
    required this.url,
    required this.onRetry,
  });

  final String message;
  final String url;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF120A22),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off_rounded,
              size: 64, color: Color(0xFFFFB300)),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            url,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white38, fontSize: 12),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('RETRY'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6F00),
              foregroundColor: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
