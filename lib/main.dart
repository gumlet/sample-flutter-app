import 'package:flutter/material.dart';
import 'package:gumlet_video_player/gumlet_video_player.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gumlet Video Player',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color.fromRGBO(102, 51, 153, 1.0)),
        useMaterial3: true,
      ),
      home: const ConfigurationScreen(),
    );
  }
}

class ConfigurationScreen extends StatefulWidget {
  const ConfigurationScreen({Key? key}) : super(key: key);

  @override
  State<ConfigurationScreen> createState() => _ConfigurationScreenState();
}

class _ConfigurationScreenState extends State<ConfigurationScreen> {
  final TextEditingController _videoUrlController = TextEditingController(text: 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8');
  final TextEditingController _drmUrlController = TextEditingController();
  final TextEditingController _certUrlController = TextEditingController();
  bool _showControls = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromRGBO(245, 245, 247, 1.0),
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
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Configuration', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  _buildTextField('Video URL', _videoUrlController),
                  const SizedBox(height: 12),
                  _buildTextField('DRM License URL (Optional)', _drmUrlController),
                  const SizedBox(height: 12),
                  _buildTextField('Certificate URL (Required for DRM)', _certUrlController),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Show Player Controls'),
                    value: _showControls,
                    onChanged: (val) => setState(() => _showControls = val),
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (context) => PlayerScreen(
                    videoUrl: _videoUrlController.text.trim(),
                    drmUrl: _drmUrlController.text.trim().isEmpty ? null : _drmUrlController.text.trim(),
                    certUrl: _certUrlController.text.trim().isEmpty ? null : _certUrlController.text.trim(),
                    showControls: _showControls,
                  ),
                ));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromRGBO(102, 51, 153, 1.0),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
              ),
              child: const Text('Play Video', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 32),
            const Center(
              child: Text('Powered by Gumlet', style: TextStyle(color: Colors.grey, fontSize: 12)),
            ),
            Center(
              child: TextButton(
                onPressed: () {
                  // Show debug logs stub
                },
                child: const Text('Show Debug Logs', style: TextStyle(color: Colors.grey, fontSize: 12)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(240, 240, 245, 1.0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            decoration: const InputDecoration(isDense: true, border: InputBorder.none, contentPadding: EdgeInsets.zero),
          ),
        ],
      ),
    );
  }
}

class PlayerScreen extends StatelessWidget {
  final String videoUrl;
  final String? drmUrl;
  final String? certUrl;
  final bool showControls;

  const PlayerScreen({
    Key? key,
    required this.videoUrl,
    this.drmUrl,
    this.certUrl,
    required this.showControls,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Player'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: GumletPlayer(
        videoUrl: videoUrl,
        drmLicenseUrl: drmUrl,
        certificateUrl: certUrl,
        showControls: showControls,
      ),
    );
  }
}
