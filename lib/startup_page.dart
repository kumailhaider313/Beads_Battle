import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'game_page.dart';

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
      resizeToAvoidBottomInset: false, // Keeps the layout from being "crushed" by the keyboard
      body: SafeArea(
        child: Center(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 500,
                  minHeight: constraints.maxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30.0, vertical: 20.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Flexible(
                        flex: 3,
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
                      const Flexible(
                        flex: 1,
                        child: FittedBox(
                          child: Text(
                            "Beads Battle",
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF4E342E),
                            ),
                          ),
                        ),
                      ),
                      Flexible(
                        flex: 4,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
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
                          ],
                        ),
                      ),
                      Flexible(
                        flex: 1,
                        child: SizedBox(
                          width: double.infinity,
                          height: 55,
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
                                style: TextStyle(fontSize: 18, letterSpacing: 2)),
                          ),
                        ),
                      ),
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
              );
            },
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
