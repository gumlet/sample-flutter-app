# Gumlet Video Player — Flutter Integration Demo

A standalone sample app showing how to integrate the **[gumlet_video_player](https://pub.dev/packages/gumlet_video_player)** plugin: streaming, DRM, and **offline downloads with offline DRM playback**.

## What this demo covers

| | |
| --- | --- |
| **Streaming** | HLS, DASH and MP4 through the native players |
| **DRM** | Widevine on Android, FairPlay on iOS |
| **Offline downloads** | Progress, pause, resume, delete |
| **Offline playback** | Including DRM content with no network connection |

## Installation

```bash
flutter pub add gumlet_video_player
```

The plugin wraps the native AVPlayer and ExoPlayer SDKs, so both platforms have minimum targets:

**iOS** — set the deployment target in `ios/Podfile`:
```ruby
platform :ios, '13.0'
```

**Android** — set `minSdkVersion` in `android/app/build.gradle`:
```gradle
defaultConfig {
    ...
    minSdkVersion 24
}
```

Everything else is automatic: the Android download service and its permissions merge into your manifest, and the iOS XCFramework is vendored by the plugin.

## Playback

```dart
import 'package:gumlet_video_player/gumlet_video_player.dart';

GumletPlayer(
  videoUrl: 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8',
  showControls: true,
  autoPlay: true,
)
```

## DRM

```dart
GumletPlayer(
  videoUrl: 'https://video.gumlet.io/123XYZ/main.m3u8',

  // Widevine on Android, FairPlay on iOS.
  drmLicenseUrl: 'https://fairplay.gumlet.com/licence/123XYZ...',

  // Apple FairPlay only — Widevine needs no application certificate,
  // and Android ignores this property.
  certificateUrl: 'https://fairplay.gumlet.com/certificate/123XYZ...',
)
```

> **Do not put a trailing slash on the certificate URL.** Gumlet returns HTTP 400 (`"Organization id is not valid"`) for `.../certificate/<id>/`, and AVFoundation reports that as an opaque "Cannot Open" failure.

> **FairPlay does not work on the iOS Simulator.** Apple requires a hardware Secure Enclave, so DRM playback and offline DRM downloads must be tested on a physical iPhone; the Simulator fails with `Failed to get CKC`. Widevine runs fine on Android emulators.

## Offline downloads

```dart
final downloads = GumletDownloadManager.instance;

// Android 13+ posts a progress notification from a foreground service.
// Without this permission downloads will not progress.
await downloads.requestNotificationPermission();

await downloads.downloadVideo(
  videoId: 'my-stable-video-id',   // how the file is located later
  videoUrl: 'https://video.gumlet.io/123XYZ/main.m3u8',
  drmLicenseUrl: '...',            // optional
  certificateUrl: '...',           // iOS FairPlay only
);
```

Then play it back offline by passing the same id:

```dart
GumletPlayer(
  videoUrl: streamUrl,             // online fallback
  videoId: 'my-stable-video-id',
  enableOfflinePlayback: true,
)
```

Other operations: `pauseDownload`, `resumeDownload`, `removeDownload`, `getDownloadState`, `getAllDownloads`, `hasOfflineDrmKey`.

### Tracking progress

Subscribe to `events` for state changes **and poll while downloads are active**:

```dart
_subscription = downloads.events.listen((event) => _refresh());

// Android reports through ExoPlayer's onDownloadChanged, which fires on state
// transitions — not continuously. Without polling, a progress bar freezes after
// the first update and a healthy download looks stuck.
_timer = Timer.periodic(const Duration(seconds: 1), (_) => _refresh());
```

`lib/downloads_screen.dart` has the complete implementation, including cancelling the timer once nothing is active.

A DRM HLS download fetches **every rendition** (360p/480p/540p/720p plus audio), so early progress is a fraction of a percent — render at least two decimals below 10% or it reads as `0%`.

### Offline DRM needs duration parameters

A downloaded DRM video only plays with **no network** if the license server issued a *persistable* key, and that has to be requested in the license URL:

| Platform | Parameters |
| --- | --- |
| iOS (FairPlay) | `storage_duration`, `playback_duration` |
| Android (Widevine) | `rental_duration`, `playback_duration` |

```
https://fairplay.gumlet.com/licence/<org_id>/<asset_id>
    ?expires=<ms_timestamp>
    &storage_duration=2592000
    &playback_duration=86400
    &token=<signature>
```

They must appear in **both** the final URL **and** the string your backend signs, in the same order — otherwise Gumlet returns `401 token signature does not match`.

Without them the download still succeeds, but playback falls back to fetching a license over the network. Use `hasOfflineDrmKey(videoId)` to check; this demo shows a green **🔒 Offline key** badge when one is stored.

### iOS background downloads

Forward the background session callback in `ios/Runner/AppDelegate.swift` so downloads that finish while the app is suspended are committed:

```swift
import gumlet_video_player

override func application(
  _ application: UIApplication,
  handleEventsForBackgroundURLSession identifier: String,
  completionHandler: @escaping () -> Void
) {
  FluttersdkPlugin.handleBackgroundSessionEvents(identifier, completionHandler)
}
```

## Running this demo

```bash
git clone https://github.com/gumlet/sample-flutter-app.git
cd sample-flutter-app
flutter pub get
flutter run
```

Use a **physical device** for anything DRM-related.

### Try the offline flow

1. Enter a video URL. For DRM, switch **Enable DRM** on and add the license URL (plus certificate URL on iOS).
2. Tap **⬇ Download for Offline** and grant the notification prompt on Android.
3. Open **📁 My Downloads** and wait for **✓ Downloaded**.
4. Check for the green **🔒 Offline key** badge — without it, playback still needs the network.
5. Turn on **Airplane Mode** and tap **▶ Play**.

Step 5 matters: on Wi-Fi the SDK silently falls back to streaming, so a broken offline setup looks like success.

## Project layout

| File | Purpose |
| --- | --- |
| `lib/main.dart` | Configuration screen and player |
| `lib/downloads_screen.dart` | Downloads list — progress, pause/resume, delete, offline playback |
| `ios/Runner/AppDelegate.swift` | Background download session forwarding |
