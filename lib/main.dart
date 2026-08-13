import 'package:flutter/material.dart';
import 'package:gumlet_video_player/gumlet_video_player.dart';

import 'downloads_screen.dart';

const kPrimary = Color.fromRGBO(102, 51, 153, 1.0);
const kBackground = Color.fromRGBO(245, 245, 247, 1.0);
const kFieldBackground = Color.fromRGBO(240, 240, 245, 1.0);

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gumlet Video Player',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: kPrimary),
        useMaterial3: true,
      ),
      home: const ConfigurationScreen(),
    );
  }
}

class ConfigurationScreen extends StatefulWidget {
  const ConfigurationScreen({super.key});

  @override
  State<ConfigurationScreen> createState() => _ConfigurationScreenState();
}

class _ConfigurationScreenState extends State<ConfigurationScreen> {
  final _videoUrlController = TextEditingController(
      text: 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8');
  final _drmUrlController = TextEditingController();
  final _certUrlController = TextEditingController();

  bool _useDrm = false;
  bool _showControls = true;

  @override
  void dispose() {
    _videoUrlController.dispose();
    _drmUrlController.dispose();
    _certUrlController.dispose();
    super.dispose();
  }

  bool get _isApple => Theme.of(context).platform != TargetPlatform.android;

  String get _videoUrl => _videoUrlController.text.trim();

  /// Trims whitespace and any trailing "/".
  ///
  /// Gumlet's certificate and license endpoints return HTTP 400 for a trailing
  /// slash, which the player then reports as an opaque failure — worth guarding
  /// against since the URLs are usually pasted by hand.
  String? _cleaned(TextEditingController controller) {
    var value = controller.text.trim();
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value.isEmpty ? null : value;
  }

  String? get _drmUrl => _useDrm ? _cleaned(_drmUrlController) : null;
  String? get _certUrl => _useDrm ? _cleaned(_certUrlController) : null;

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ));
  }

  void _playOnline() {
    if (_videoUrl.isEmpty) {
      _toast('Enter a Video URL');
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(
        videoUrl: _videoUrl,
        drmUrl: _drmUrl,
        certUrl: _certUrl,
        showControls: _showControls,
      ),
    ));
  }

  Future<void> _startDownload() async {
    if (_videoUrl.isEmpty) {
      _toast('Enter a Video URL');
      return;
    }
    if (_useDrm && _drmUrl == null) {
      _toast('DRM is on — a License URL is required');
      return;
    }

    // Android downloads run in a foreground service that posts a progress
    // notification. On Android 13+ they will not progress without this
    // permission. No-op returning true on iOS and older Android.
    final granted =
        await GumletDownloadManager.instance.requestNotificationPermission();
    if (!granted) {
      _toast('Notification permission is required for downloads on Android');
      return;
    }

    // Using the URL as the videoId keeps this demo simple. In a real app use
    // your own stable identifier — it must match the id passed to GumletPlayer.
    final videoId = _videoUrl;

    final existing =
        await GumletDownloadManager.instance.getDownloadState(videoId);

    if (existing.isInProgress) {
      _toast('Already downloading — open My Downloads');
      return;
    }

    if (existing.isCompleted) {
      // HLS segments download fine with no DRM key attached, so a video first
      // fetched without DRM leaves a completed entry that blocks the key flow
      // from ever running. Surface that instead of a generic "already done".
      final hasKey =
          await GumletDownloadManager.instance.hasOfflineDrmKey(videoId);
      _toast(_useDrm && !hasKey
          ? 'Downloaded without a DRM key — delete it, then download again'
          : 'Already downloaded — open My Downloads');
      return;
    }

    await GumletDownloadManager.instance.downloadVideo(
      videoId: videoId,
      videoUrl: _videoUrl,
      drmLicenseUrl: _drmUrl,
      certificateUrl: _certUrl,
    );
    _toast('Download started — open My Downloads');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: const Text('Gumlet Video Player'),
        centerTitle: false,
        backgroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _configurationCard(),
            const SizedBox(height: 24),
            _filledButton('▶  Play Online', _playOnline),
            const SizedBox(height: 8),
            _outlinedButton('⬇  Download for Offline', _startDownload),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DownloadsScreen()),
              ),
              child: const Text(
                '📁  My Downloads',
                style: TextStyle(
                    color: kPrimary, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 32),
            const Center(
              child: Text('Powered by Gumlet',
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _configurationCard() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Configuration',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          _textField('Video URL', _videoUrlController),
          const SizedBox(height: 4),
          SwitchListTile(
            title: const Text('Enable DRM'),
            value: _useDrm,
            onChanged: (value) => setState(() => _useDrm = value),
            contentPadding: EdgeInsets.zero,
          ),
          // Gating the DRM fields behind the toggle keeps a license URL left
          // over from an earlier test from silently applying to plain playback.
          if (_useDrm) ...[
            _textField('DRM License URL', _drmUrlController),
            // Widevine needs no application certificate, so the field is only
            // meaningful on Apple platforms.
            if (_isApple) ...[
              const SizedBox(height: 12),
              _textField(
                  'Certificate URL (Apple FairPlay)', _certUrlController),
            ],
            const SizedBox(height: 8),
            const Text(
              'For offline DRM the license URL also needs duration parameters '
              '— storage_duration on iOS, rental_duration on Android — and '
              'they must be included in the signed token.',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
          SwitchListTile(
            title: const Text('Show Player Controls'),
            value: _showControls,
            onChanged: (value) => setState(() => _showControls = value),
            contentPadding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  Widget _textField(String label, TextEditingController controller) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kFieldBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filledButton(String label, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      child: Text(label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    );
  }

  Widget _outlinedButton(String label, VoidCallback onPressed) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: kPrimary,
        side: const BorderSide(color: kPrimary, width: 1.5),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      child: Text(label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    );
  }
}

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({
    super.key,
    required this.videoUrl,
    this.drmUrl,
    this.certUrl,
    required this.showControls,
    this.videoId,
    this.enableOfflinePlayback = false,
  });

  final String videoUrl;
  final String? drmUrl;
  final String? certUrl;
  final bool showControls;

  /// Stable id of a downloaded video. Required when [enableOfflinePlayback].
  final String? videoId;

  /// Play from local storage when a completed download exists for [videoId],
  /// falling back to streaming [videoUrl] otherwise.
  final bool enableOfflinePlayback;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(enableOfflinePlayback ? 'Player (Offline)' : 'Player'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: GumletPlayer(
        videoUrl: videoUrl,
        drmLicenseUrl: drmUrl,
        certificateUrl: certUrl,
        showControls: showControls,
        videoId: videoId,
        enableOfflinePlayback: enableOfflinePlayback,
      ),
    );
  }
}
