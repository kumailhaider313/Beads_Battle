import 'dart:math';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'online_game_page.dart';

class OnlineLobbyPage extends StatefulWidget {
  const OnlineLobbyPage({super.key});

  @override
  State<OnlineLobbyPage> createState() => _OnlineLobbyPageState();
}

class _OnlineLobbyPageState extends State<OnlineLobbyPage> {
  final TextEditingController _nameController = TextEditingController(text: "Player");
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    Random rnd = Random();
    return String.fromCharCodes(Iterable.generate(6, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))));
  }

  List<Map<String, dynamic>> _getInitialBeadsJson() {
    List<Map<String, dynamic>> beads = [];
    int idCounter = 0;
    for (int i = 0; i < 2; i++) {
      for (int j = 0; j < 5; j++) {
        beads.add({'id': idCounter++, 'player': 'one', 'r': i, 'c': j, 'isCaptured': false});
      }
    }
    beads.add({'id': idCounter++, 'player': 'one', 'r': 2, 'c': 0, 'isCaptured': false});
    beads.add({'id': idCounter++, 'player': 'one', 'r': 2, 'c': 1, 'isCaptured': false});

    for (int i = 3; i < 5; i++) {
      for (int j = 0; j < 5; j++) {
        beads.add({'id': idCounter++, 'player': 'two', 'r': i, 'c': j, 'isCaptured': false});
      }
    }
    beads.add({'id': idCounter++, 'player': 'two', 'r': 2, 'c': 3, 'isCaptured': false});
    beads.add({'id': idCounter++, 'player': 'two', 'r': 2, 'c': 4, 'isCaptured': false});
    return beads;
  }

  Future<void> _createRoom() async {
    String name = _nameController.text.trim();
    if (name.isEmpty) name = "Player 1";

    setState(() => _isLoading = true);
    try {
      String roomCode = _generateRoomCode();
      
      List<List<String?>> initialBoard = List.generate(5, (_) => List.generate(5, (_) => null));
      for (int i = 0; i < 2; i++) {
        for (int j = 0; j < 5; j++) {
          initialBoard[i][j] = 'one';
        }
      }
      initialBoard[2][0] = 'one';
      initialBoard[2][1] = 'one';

      for (int i = 3; i < 5; i++) {
        for (int j = 0; j < 5; j++) {
          initialBoard[i][j] = 'two';
        }
      }
      initialBoard[2][3] = 'two';
      initialBoard[2][4] = 'two';

      await Supabase.instance.client.from('games').insert({
        'id': roomCode,
        'player1_name': name,
        'player2_name': null,
        'turn': 'one',
        'board': initialBoard,
        'beads': _getInitialBeadsJson(),
        'p1_beads': 12,
        'p2_beads': 12,
        'status': 'waiting',
      });

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => OnlineGamePage(
            roomId: roomCode,
            playerName: name,
            isPlayer1: true,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating room: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _playRandomly() async {
    String name = _nameController.text.trim();
    if (name.isEmpty) name = "Player";

    setState(() => _isLoading = true);

    bool searching = true;
    String? myRoomCode;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Quick Matchmaking"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Color(0xFF4E342E)),
            const SizedBox(height: 20),
            const Text("Searching for an active opponent..."),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              searching = false;
              if (myRoomCode != null) {
                Supabase.instance.client.from('games').delete().eq('id', myRoomCode).then((_) {});
              }
              Navigator.pop(dialogContext);
              setState(() => _isLoading = false);
            },
            child: const Text("Cancel"),
          ),
        ],
      ),
    );

    try {
      while (searching && mounted) {
        // 1. Check for waiting rooms created by other players
        final response = await Supabase.instance.client
            .from('games')
            .select()
            .eq('status', 'waiting');

        List<dynamic> waitingRooms = (response as List)
            .where((room) => room['player2_name'] == null && room['player1_name'] != name)
            .toList();

        if (waitingRooms.isNotEmpty) {
          var targetRoom = waitingRooms[Random().nextInt(waitingRooms.length)];
          String roomCode = targetRoom['id'];

          final updateRes = await Supabase.instance.client
              .from('games')
              .update({
                'player2_name': name,
                'status': 'playing',
              })
              .eq('id', roomCode)
              .eq('status', 'waiting')
              .select();

          if (updateRes != null && (updateRes as List).isNotEmpty) {
            searching = false;
            if (!mounted) return;
            Navigator.pop(context); // close dialog
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => OnlineGamePage(
                  roomId: roomCode,
                  playerName: name,
                  isPlayer1: false,
                ),
              ),
            );
            return;
          }
        }

        // 2. If no room found and we haven't created one yet, create one and wait
        if (myRoomCode == null) {
          myRoomCode = _generateRoomCode();
          List<List<String?>> initialBoard = List.generate(5, (_) => List.generate(5, (_) => null));
          for (int i = 0; i < 2; i++) {
            for (int j = 0; j < 5; j++) {
              initialBoard[i][j] = 'one';
            }
          }
          initialBoard[2][0] = 'one';
          initialBoard[2][1] = 'one';

          for (int i = 3; i < 5; i++) {
            for (int j = 0; j < 5; j++) {
              initialBoard[i][j] = 'two';
            }
          }
          initialBoard[2][3] = 'two';
          initialBoard[2][4] = 'two';

          await Supabase.instance.client.from('games').insert({
            'id': myRoomCode,
            'player1_name': name,
            'player2_name': null,
            'turn': 'one',
            'board': initialBoard,
            'beads': _getInitialBeadsJson(),
            'p1_beads': 12,
            'p2_beads': 12,
            'status': 'waiting',
          });
        } else {
          String roomCode = myRoomCode;
          // Check if someone joined our room
          final checkRes = await Supabase.instance.client
              .from('games')
              .select()
              .eq('id', roomCode)
              .maybeSingle();

          if (checkRes != null && checkRes['status'] == 'playing' && checkRes['player2_name'] != null) {
            searching = false;
            if (!mounted) return;
            Navigator.pop(context); // close dialog
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => OnlineGamePage(
                  roomId: roomCode,
                  playerName: name,
                  isPlayer1: true,
                ),
              ),
            );
            return;
          }
        }

        await Future.delayed(const Duration(milliseconds: 1500));
      }
    } catch (e) {
      if (searching && mounted) {
        Navigator.pop(context); // close dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Matchmaking error: $e')),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  void _showJoinDialog() {
    final TextEditingController codeController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Join Online Room"),
        content: TextField(
          controller: codeController,
          decoration: const InputDecoration(
            labelText: "Enter Room Code (e.g. ABC123)",
            border: OutlineInputBorder(),
          ),
          textCapitalization: TextCapitalization.characters,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4E342E), foregroundColor: Colors.white),
            onPressed: () async {
              String code = codeController.text.trim().toUpperCase();
              if (code.isEmpty) return;
              Navigator.pop(context);
              await _joinRoom(code);
            },
            child: const Text("Join"),
          ),
        ],
      ),
    );
  }

  Future<void> _joinRoom(String roomCode) async {
    String name = _nameController.text.trim();
    if (name.isEmpty) name = "Player 2";

    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client
          .from('games')
          .select()
          .eq('id', roomCode)
          .maybeSingle();

      if (response == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Room not found! Check code.')),
        );
        return;
      }

      if (response['status'] != 'waiting') {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Game already started or finished!')),
        );
        return;
      }

      await Supabase.instance.client.from('games').update({
        'player2_name': name,
        'status': 'playing',
      }).eq('id', roomCode);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => OnlineGamePage(
            roomId: roomCode,
            playerName: name,
            isPlayer1: false,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error joining room: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDEBD0),
      appBar: AppBar(
        title: const Text("Online Multiplayer"),
        backgroundColor: const Color(0xFF4E342E),
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(30.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.public, size: 80, color: Color(0xFF4E342E)),
                  const SizedBox(height: 20),
                  const Text(
                    "Beads Battle Online",
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF4E342E)),
                  ),
                  const SizedBox(height: 30),
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: "Your Nickname",
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      prefixIcon: const Icon(Icons.person, color: Color(0xFF4E342E)),
                    ),
                  ),
                  const SizedBox(height: 30),
                  _isLoading
                      ? const CircularProgressIndicator(color: Color(0xFF4E342E))
                      : Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: 55,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF4E342E),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                ),
                                onPressed: _createRoom,
                                icon: const Icon(Icons.add_circle_outline),
                                label: const Text("CREATE ROOM", style: TextStyle(fontSize: 16, letterSpacing: 1.5)),
                              ),
                            ),
                            const SizedBox(height: 15),
                            SizedBox(
                              width: double.infinity,
                              height: 55,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.amber[800],
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                ),
                                onPressed: _playRandomly,
                                icon: const Icon(Icons.shuffle),
                                label: const Text("PLAY RANDOMLY", style: TextStyle(fontSize: 16, letterSpacing: 1.5)),
                              ),
                            ),
                            const SizedBox(height: 15),
                            SizedBox(
                              width: double.infinity,
                              height: 55,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF4E342E),
                                  side: const BorderSide(color: Color(0xFF4E342E), width: 2),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                ),
                                onPressed: _showJoinDialog,
                                icon: const Icon(Icons.login),
                                label: const Text("JOIN ROOM", style: TextStyle(fontSize: 16, letterSpacing: 1.5)),
                              ),
                            ),
                          ],
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
