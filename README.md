# Gumlet Video Player - Flutter Demo Application

This acts as the official example and demo application utilizing the Open-Source [**gumlet_video_player**](https://pub.dev/packages/gumlet_video_player) Flutter SDK.

## Features Displayed
-   Native HLS `.m3u8` continuous streaming parameters.
-   Apple FairPlay native playback setup via HTTP passing of `licenseUrl` and `certificateUrl`.
-   Android Widevine setup mapping DRM.
-   Direct seamless playback mirroring the exact specifications from our native Swift/Kotlin interfaces.

## Running Locally

1. **Clone the Example repository**
```bash
git clone https://github.com/gumlet/flutter-video-player-demo.git
cd flutter-video-player-demo
```

2. **Fetch Dependencies**
```bash
flutter pub get
```

3. **Deploy to your IDE/Simulator natively**
```bash
flutter run
```

### Pre-configured Minimum Environments
This application explicitly defines these required boundaries found in the integration guide:
*   `ios/Podfile`: `platform :ios, '13.0'`
*   `android/app/build.gradle`: `minSdkVersion 24`
