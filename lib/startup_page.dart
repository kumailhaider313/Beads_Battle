import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'game_page.dart';
import 'online_lobby_page.dart';

class StartupPage extends StatefulWidget {
  const StartupPage({super.key});

  @override
  State<StartupPage> createState() => _StartupPageState();
}

class _StartupPageState extends State<StartupPage> {
  final TextEditingController _p1Controller = TextEditingController(text: "Player 1");
  final TextEditingController _p2Controller = TextEditingController(text: "Player 2");
  bool _playWithComputer = false;
  bool _showHints = true;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void dispose() {
    _audioPlayer.dispose();
    _p1Controller.dispose();
    _p2Controller.dispose();
    super.dispose();
  }

  void _playSound(String fileName) {
    _audioPlayer.play(AssetSource('sounds/$fileName'), mode: PlayerMode.lowLatency);
  }

  void _startGame() {
    _playSound('button.mp3');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GamePage(
          p1Name: _playWithComputer
              ? "Computer"
              : (_p1Controller.text.trim().isEmpty ? "Player 1" : _p1Controller.text.trim()),
          p2Name: _playWithComputer
              ? (_p1Controller.text.trim().isEmpty ? "Player 2" : _p1Controller.text.trim())
              : (_p2Controller.text.trim().isEmpty ? "Player 2" : _p2Controller.text.trim()),
          isComputerMode: _playWithComputer,
          showHints: _showHints,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDEBD0),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 30.0, vertical: 20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 80,
                    child: Image.asset(
                      'assets/logo.png',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.grid_4x4,
                        size: 80,
                        color: Color(0xFF4E342E),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Beads Battle",
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4E342E),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SwitchListTile(
                    title: const Text("Play with Computer",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    value: _playWithComputer,
                    activeTrackColor: const Color(0xFF4E342E),
                    onChanged: (val) {
                      _playSound('button.mp3');
                      setState(() => _playWithComputer = val);
                    },
                  ),
                  SwitchListTile(
                    title: const Text("Show Move Hints",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    value: _showHints,
                    activeTrackColor: const Color(0xFF4E342E),
                    onChanged: (val) {
                      _playSound('button.mp3');
                      setState(() => _showHints = val);
                    },
                  ),
                  const SizedBox(height: 10),
                  _buildNameField(_p1Controller,
                      _playWithComputer ? "Your Name" : "Player 1 Name", Colors.red[700]!),
                  if (!_playWithComputer) ...[
                    const SizedBox(height: 10),
                    _buildNameField(_p2Controller, "Player 2 Name", Colors.blue[800]!),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _startGame,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4E342E),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: const Text("START BATTLE",
                          style: TextStyle(fontSize: 16, letterSpacing: 2)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton(
                      onPressed: () {
                        _playSound('button.mp3');
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const OnlineLobbyPage()),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF4E342E),
                        side: const BorderSide(color: Color(0xFF4E342E), width: 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: const Text("ONLINE MULTIPLAYER",
                          style: TextStyle(fontSize: 14, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    "Developed by Kumails Computer",
                    style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFF8D6E63),
                        fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNameField(TextEditingController controller, String label, Color color) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: color),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: color),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: color, width: 2),
        ),
        prefixIcon: Icon(Icons.person, color: color),
      ),
    );
  }
}
