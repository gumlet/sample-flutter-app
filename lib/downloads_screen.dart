import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gumlet_video_player/gumlet_video_player.dart';

import 'main.dart';

/// Lists downloaded videos with status, progress, and play / pause / resume /
/// delete actions.
///
/// Shows the recommended way to track downloads: subscribe to
/// [GumletDownloadManager.events] for state changes, *and* poll while anything
/// is active so progress keeps moving on Android (see [_syncPolling]).
class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  final _manager = GumletDownloadManager.instance;

  Map<String, GumletDownloadState> _downloads = {};
  Map<String, bool> _offlineKeys = {};
  StreamSubscription<GumletDownloadEvent>? _subscription;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _refresh();
    _subscription = _manager.events.listen((_) => _refresh());
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final downloads = await _manager.getAllDownloads();

    // A stored persistent key is what makes airplane-mode playback possible,
    // so surface it per row.
    final keys = <String, bool>{};
    for (final entry in downloads.entries) {
      if (entry.value.isCompleted) {
        keys[entry.key] = await _manager.hasOfflineDrmKey(entry.key);
      }
    }

    if (!mounted) return;
    setState(() {
      _downloads = downloads;
      _offlineKeys = keys;
    });

    _syncPolling();
  }

  /// Polls once a second while any download is active.
  ///
  /// The event stream alone is not sufficient on Android: ExoPlayer reports
  /// through `DownloadManager.Listener.onDownloadChanged`, which fires on
  /// *state transitions* rather than continuously. After the initial
  /// `queued → downloading` change no further events arrive until the download
  /// finishes, so a progress bar driven only by the stream freezes and a
  /// perfectly healthy download looks stuck. iOS pushes real progress, so this
  /// is just a harmless extra refresh there.
  void _syncPolling() {
    final hasActive = _downloads.values.any((state) =>
        state.isInProgress || state.status == GumletDownloadStatus.removing);

    if (hasActive) {
      _pollTimer ??=
          Timer.periodic(const Duration(seconds: 1), (_) => _refresh());
    } else {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  Future<void> _confirmDelete(String videoId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this download?'),
        content: const Text(
            'The downloaded video and its offline DRM key will be removed '
            'from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _manager.removeDownload(videoId);
      await _refresh();
    }
  }

  void _playOffline(String videoId) {
    // This demo uses the source URL as the videoId, so it doubles as the online
    // fallback. With enableOfflinePlayback on, the SDK resolves the local file
    // by videoId and only touches the network if nothing is stored.
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlayerScreen(
        videoUrl: videoId,
        videoId: videoId,
        enableOfflinePlayback: true,
        showControls: true,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final entries = _downloads.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: const Text('My Downloads'),
        backgroundColor: Colors.white,
      ),
      body: entries.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No downloads yet.\nGo back and tap ⬇ Download for Offline.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _refresh,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: entries.length,
                itemBuilder: (context, index) => _downloadRow(entries[index]),
              ),
            ),
    );
  }

  Widget _downloadRow(MapEntry<String, GumletDownloadState> entry) {
    final videoId = entry.key;
    final state = entry.value;
    final hasOfflineKey = _offlineKeys[videoId] ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            videoId,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(_statusText(state),
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
              if (state.isCompleted && hasOfflineKey) ...[
                const SizedBox(width: 8),
                const Icon(Icons.lock, size: 12, color: Colors.green),
                const Text(' Offline key',
                    style: TextStyle(fontSize: 11, color: Colors.green)),
              ],
            ],
          ),
          if (state.status == GumletDownloadStatus.downloading) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: state.percentDownloaded / 100.0,
              color: kPrimary,
            ),
          ] else if (state.status == GumletDownloadStatus.queued ||
              state.status == GumletDownloadStatus.removing) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(color: kPrimary),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed:
                      state.isCompleted ? () => _playOffline(videoId) : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                  ),
                  child: const Text('▶ Play'),
                ),
              ),
              if (state.isInProgress)
                TextButton(
                  onPressed: () => _manager.pauseDownload(videoId),
                  child: const Text('⏸ Pause'),
                )
              else if (state.status == GumletDownloadStatus.stopped)
                TextButton(
                  onPressed: () => _manager.resumeDownload(videoId),
                  child: const Text('▶ Resume'),
                ),
              IconButton(
                onPressed: () => _confirmDelete(videoId),
                icon: const Icon(Icons.delete_outline, color: Colors.red),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _statusText(GumletDownloadState state) {
    switch (state.status) {
      case GumletDownloadStatus.queued:
        return 'Queued…';
      case GumletDownloadStatus.downloading:
        // A DRM HLS download fetches every rendition, so early progress is a
        // fraction of a percent — rounding to "0%" makes it look frozen.
        final percent = state.percentDownloaded;
        final text = percent < 10
            ? percent.toStringAsFixed(2)
            : percent.toStringAsFixed(0);
        return 'Downloading… $text%';
      case GumletDownloadStatus.completed:
        return '✓ Downloaded';
      case GumletDownloadStatus.failed:
        return 'Failed: ${state.reason ?? 'unknown error'}';
      case GumletDownloadStatus.removing:
        return 'Removing…';
      case GumletDownloadStatus.stopped:
        return 'Paused';
      case GumletDownloadStatus.notDownloaded:
        return '';
    }
  }
}
