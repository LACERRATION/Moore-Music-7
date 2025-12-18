import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'dart:ui';

class LyricsPage extends StatefulWidget {
  const LyricsPage({super.key});

  @override
  State<LyricsPage> createState() => _LyricsPageState();
}

class _LyricsPageState extends State<LyricsPage> {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  String _lyrics = "Loading lyrics...";
  List<Map<String, String>> _songs = [];
  int _currentIndex = 0;

  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    _player.onDurationChanged.listen((d) => setState(() => _duration = d));
    _player.onPositionChanged.listen((p) => setState(() => _position = p));
    _player.onPlayerComplete.listen((_) {
      setState(() {
        _isPlaying = false;
        _position = Duration.zero;
      });
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    _songs = List<Map<String, String>>.from(args['songs']);
    _currentIndex = args['index'];
    _loadCurrentSong();
  }

  Future<void> _loadCurrentSong() async {
    await _stopMusic();
    final song = _songs[_currentIndex];
    await _loadLyrics(song['title'] ?? '');
    setState(() {
      _isPlaying = false;
      _position = Duration.zero;
    });

    final sourcePath = song['musicUrl']!.replaceFirst('assets/', '');
    await _player.play(AssetSource(sourcePath));
    setState(() => _isPlaying = true);
  }

  Future<void> _loadLyrics(String title) async {
    try {
      final filename = title.toLowerCase().replaceAll(" ", "_");
      final data = await rootBundle.loadString('assets/lyrics/$filename.txt');
      setState(() => _lyrics = data);
    } catch (e) {
      setState(() => _lyrics = "Lyrics not found for $title.");
    }
  }

  Future<void> _stopMusic() async {
    await _player.stop();
    setState(() => _isPlaying = false);
  }

  Future<void> _togglePlay() async {
    final song = _songs[_currentIndex];
    if (_isPlaying) {
      await _player.pause();
    } else {
      final sourcePath = song['musicUrl']!.replaceFirst('assets/', '');
      await _player.play(AssetSource(sourcePath));
    }
    setState(() => _isPlaying = !_isPlaying);
  }

  Future<void> _nextSong() async {
    if (_currentIndex < _songs.length - 1) {
      _currentIndex++;
      await _loadCurrentSong();
    }
  }

  Future<void> _previousSong() async {
    if (_currentIndex > 0) {
      _currentIndex--;
      await _loadCurrentSong();
    }
  }

  String _formatTime(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return "${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))}";
  }

  @override
  Widget build(BuildContext context) {
    final song = _songs[_currentIndex];
    final backgroundImage = song['imageUrl'] ?? 'assets/images/default.jpg';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          song['title'] ?? '',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        foregroundColor: Colors.white,
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // 🎨 Background Image
          Positioned.fill(
            child: Image.asset(
              backgroundImage,
              fit: BoxFit.cover,
            ),
          ),

          // 🌫️ Blur Effect Overlay
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(color: Colors.black.withOpacity(0.55)),
            ),
          ),

          // 🎶 Main Content
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 100, 16, 20),
            child: Column(
              children: [
                // 🎵 Album Art Box
                Container(
                  width: 230,
                  height: 230,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    image: DecorationImage(
                      image: AssetImage(backgroundImage),
                      fit: BoxFit.cover,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 🎶 Song Info
                Text(
                  song['title'] ?? '',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color.fromARGB(255, 105, 240, 174),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  song['artist'] ?? '',
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 15),

                // 📜 Lyrics Box (with translucent bg)
                Expanded(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SingleChildScrollView(
                      child: Text(
                        _lyrics,
                        style: const TextStyle(
                          fontSize: 17,
                          height: 1.5,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.left,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // 🎚️ Music Slider + Player Controls
                Column(
                  mainAxisSize: MainAxisSize.min, // shrink to content
                  children: [
                    // Slider
                    Slider(
                      activeColor: Colors.greenAccent,
                      inactiveColor: Colors.white24,
                      value: _position.inSeconds.toDouble().clamp(
                            0,
                            _duration.inSeconds.toDouble() > 0
                                ? _duration.inSeconds.toDouble()
                                : 1,
                          ),
                      max: _duration.inSeconds.toDouble() > 0
                          ? _duration.inSeconds.toDouble()
                          : 1,
                      onChanged: (value) async {
                        final newPos = Duration(seconds: value.toInt());
                        await _player.seek(newPos);
                      },
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_formatTime(_position),
                            style: const TextStyle(color: Colors.white70)),
                        Text(_formatTime(_duration),
                            style: const TextStyle(color: Colors.white70)),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // Player Controls
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          iconSize: 55,
                          color: Colors.white70,
                          onPressed: _previousSong,
                          icon: const Icon(Icons.skip_previous_rounded),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: _togglePlay,
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color.fromARGB(255, 105, 240, 174),
                            ),
                            child: Icon(
                              _isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: Colors.black,
                              size: 45,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        IconButton(
                          iconSize: 55,
                          color: Colors.white70,
                          onPressed: _nextSong,
                          icon: const Icon(Icons.skip_next_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
