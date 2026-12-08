import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models.dart';
import 'board_painter.dart';

class OnlineGamePage extends StatefulWidget {
  final String roomId;
  final String playerName;
  final bool isPlayer1;

  const OnlineGamePage({
    super.key,
    required this.roomId,
    required this.playerName,
    required this.isPlayer1,
  });

  @override
  State<OnlineGamePage> createState() => _OnlineGamePageState();
}

class _OnlineGamePageState extends State<OnlineGamePage> {
  late Stream<List<Map<String, dynamic>>> _gameStream;
  
  List<List<Player?>> board = List.generate(5, (_) => List.generate(5, (_) => null));
  List<Bead> beadList = [];
  Player turn = Player.one;
  Point? selectedPoint;
  Map<String, _MoveData> validMovesMap = {};
  int player1Beads = 12;
  int player2Beads = 12;
  String status = 'waiting';
  String? player1Name;
  String? player2Name;
  String? winner;
  bool _isAnimating = false;
  bool _skipNextStreamUpdate = false;
  bool p1WantsReplay = false;
  bool p2WantsReplay = false;
  bool _hasShownAbandonedDialog = false;
  bool _hasLeftGame = false;

  Timer? _turnTimer;
  int _remainingSeconds = 45;
  Player? _lastTimerTurn;

  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _gameStream = Supabase.instance.client
        .from('games')
        .stream(primaryKey: ['id'])
        .eq('id', widget.roomId);
  }

  @override
  void dispose() {
    _turnTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _playSound(String fileName) {
    _audioPlayer.play(AssetSource('sounds/$fileName'), mode: PlayerMode.lowLatency);
  }

  Player get localPlayer => widget.isPlayer1 ? Player.one : Player.two;
  bool get isMyTurn => (turn == Player.one && widget.isPlayer1) || (turn == Player.two && !widget.isPlayer1);

  void _startTurnTimer() {
    _turnTimer?.cancel();
    _remainingSeconds = 45;
    _turnTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || status != 'playing') {
        timer.cancel();
        return;
      }
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        } else {
          timer.cancel();
          if (isMyTurn && !_isAnimating) {
            _triggerAIMoveForPlayer(localPlayer);
          }
        }
      });
    });
  }

  void _updateBoardFromData(Map<String, dynamic> data) {
    player1Name = data['player1_name'] ?? 'Player 1';
    player2Name = data['player2_name'] ?? 'Waiting for Player 2...';
    status = data['status'] ?? 'waiting';
    winner = data['winner'];
    player1Beads = data['p1_beads'] ?? 12;
    player2Beads = data['p2_beads'] ?? 12;
    turn = (data['turn'] == 'two') ? Player.two : Player.one;
    p1WantsReplay = data['p1_wants_replay'] ?? false;
    p2WantsReplay = data['p2_wants_replay'] ?? false;

    if (_lastTimerTurn != turn || (_turnTimer == null && status == 'playing')) {
      _lastTimerTurn = turn;
      if (status == 'playing') {
        _startTurnTimer();
      }
    }

    if (p1WantsReplay && p2WantsReplay && status == 'completed') {
      if (widget.isPlayer1) {
        _resetGameForReplay();
      }
    }

    var rawBoard = data['board'];
    if (rawBoard != null) {
      List<List<Player?>> newBoard = List.generate(5, (_) => List.generate(5, (_) => null));
      for (int i = 0; i < 5; i++) {
        for (int j = 0; j < 5; j++) {
          var cell = rawBoard[i][j];
          if (cell == 'one') {
            newBoard[i][j] = Player.one;
          } else if (cell == 'two') {
            newBoard[i][j] = Player.two;
          } else {
            newBoard[i][j] = null;
          }
        }
      }
      board = newBoard;
    }

    var rawBeads = data['beads'];
    if (rawBeads != null) {
      int prevCapturedCount = beadList.where((b) => b.isCaptured).length;
      
      List<Bead> newBeads = [];
      for (var item in rawBeads) {
        newBeads.add(Bead(
          id: item['id'],
          player: item['player'] == 'one' ? Player.one : Player.two,
          r: item['r'],
          c: item['c'],
          isCaptured: item['isCaptured'] ?? false,
        ));
      }

      int newCapturedCount = newBeads.where((b) => b.isCaptured).length;
      if (!_isAnimating && newCapturedCount > prevCapturedCount) {
        _playSound('capture.mp3');
      } else if (!_isAnimating && newBeads.length == beadList.length && beadList.isNotEmpty) {
        bool moved = false;
        for (int i = 0; i < newBeads.length; i++) {
          if (newBeads[i].r != beadList[i].r || newBeads[i].c != beadList[i].c) {
            moved = true;
            break;
          }
        }
        if (moved) {
          _playSound('move.mp3');
        }
      }

      beadList = newBeads;
    }
  }

  Future<void> _resetGameForReplay() async {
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

    List<Map<String, dynamic>> initialBeads = [];
    int idCounter = 0;
    for (int i = 0; i < 2; i++) {
      for (int j = 0; j < 5; j++) {
        initialBeads.add({'id': idCounter++, 'player': 'one', 'r': i, 'c': j, 'isCaptured': false});
      }
    }
    initialBeads.add({'id': idCounter++, 'player': 'one', 'r': 2, 'c': 0, 'isCaptured': false});
    initialBeads.add({'id': idCounter++, 'player': 'one', 'r': 2, 'c': 1, 'isCaptured': false});

    for (int i = 3; i < 5; i++) {
      for (int j = 0; j < 5; j++) {
        initialBeads.add({'id': idCounter++, 'player': 'two', 'r': i, 'c': j, 'isCaptured': false});
      }
    }
    initialBeads.add({'id': idCounter++, 'player': 'two', 'r': 2, 'c': 3, 'isCaptured': false});
    initialBeads.add({'id': idCounter++, 'player': 'two', 'r': 2, 'c': 4, 'isCaptured': false});

    try {
      await Supabase.instance.client.from('games').update({
        'board': initialBoard,
        'beads': initialBeads,
        'turn': 'one',
        'p1_beads': 12,
        'p2_beads': 12,
        'status': 'playing',
        'winner': null,
        'p1_wants_replay': false,
        'p2_wants_replay': false,
      }).eq('id', widget.roomId);
    } catch (_) {}
  }

  Future<void> _requestPlayAgain() async {
    _playSound('button.mp3');
    try {
      String field = widget.isPlayer1 ? 'p1_wants_replay' : 'p2_wants_replay';
      await Supabase.instance.client.from('games').update({
        field: true,
      }).eq('id', widget.roomId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error requesting play again: $e')),
      );
    }
  }

  void _confirmLeave() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Leave Game"),
        content: const Text("Are you sure you want to leave the game? This will forfeit the match."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              _hasLeftGame = true;
              Navigator.pop(dialogContext);
              try {
                await Supabase.instance.client.from('games').update({
                  'status': 'abandoned',
                }).eq('id', widget.roomId);
              } catch (_) {}
              if (!mounted) return;
              Navigator.pop(context);
            },
            child: const Text("Leave"),
          ),
        ],
      ),
    );
  }

  void _onPointTap(int r, int c) {
    if (status != 'playing' || _isAnimating || !isMyTurn) return;

    Point p = Point(r, c);
    String key = "$r,$c";
    Player? piece = board[r][c];

    setState(() {
      if (selectedPoint == null) {
        if (piece == localPlayer) {
          selectedPoint = p;
          _playSound('tap.mp3');
          _calculateValidMoves(p);
        }
      } else {
        if (p == selectedPoint) {
          selectedPoint = null;
          validMovesMap = {};
        } else if (validMovesMap.containsKey(key)) {
          _makeMove(selectedPoint!, p);
        } else if (piece == localPlayer) {
          selectedPoint = p;
          _playSound('tap.mp3');
          _calculateValidMoves(p);
        } else {
          selectedPoint = null;
          validMovesMap = {};
        }
      }
    });
  }

  void _calculateValidMoves(Point start) {
    validMovesMap = {};
    for (int dr = -1; dr <= 1; dr++) {
      for (int dc = -1; dc <= 1; dc++) {
        if (dr == 0 && dc == 0) continue;
        bool isDiagonal = dr != 0 && dc != 0;
        if (isDiagonal && (start.r + start.c) % 2 != 0) continue;

        int nr = start.r + dr;
        int nc = start.c + dc;
        if (nr >= 0 && nr < 5 && nc >= 0 && nc < 5 && board[nr][nc] == null) {
          validMovesMap["$nr,$nc"] = _MoveData(victims: [], path: [Point(nr, nc)]);
        }
      }
    }
    _findJumpSequences(start, board, [], [], validMovesMap);
  }

  void _findJumpSequences(Point current, List<List<Player?>> currentBoard, List<Point> captured, List<Point> path, Map<String, _MoveData> results) {
    for (int dr = -1; dr <= 1; dr++) {
      for (int dc = -1; dc <= 1; dc++) {
        if (dr == 0 && dc == 0) continue;
        bool isDiagonal = dr != 0 && dc != 0;
        if (isDiagonal && (current.r + current.c) % 2 != 0) continue;

        int midR = current.r + dr;
        int midC = current.c + dc;
        int endR = current.r + 2 * dr;
        int endC = current.c + 2 * dc;

        if (endR >= 0 && endR < 5 && endC >= 0 && endC < 5) {
          Player? midPiece = currentBoard[midR][midC];
          Player? endPiece = currentBoard[endR][endC];

          if (midPiece != null && midPiece != localPlayer && endPiece == null) {
            Point landingPoint = Point(endR, endC);
            String landingKey = "$endR,$endC";
            Point capturedPoint = Point(midR, midC);

            if (!captured.contains(capturedPoint)) {
              List<Point> newCaptured = List.from(captured)..add(capturedPoint);
              List<Point> newPath = List.from(path)..add(landingPoint);
              
              if (!results.containsKey(landingKey) || results[landingKey]!.victims.length < newCaptured.length) {
                results[landingKey] = _MoveData(victims: newCaptured, path: newPath);
              }

              List<List<Player?>> nextBoard = currentBoard.map((row) => List<Player?>.from(row)).toList();
              nextBoard[current.r][current.c] = null;
              nextBoard[midR][midC] = null;
              nextBoard[endR][endC] = localPlayer;

              _findJumpSequences(landingPoint, nextBoard, newCaptured, newPath, results);
            }
          }
        }
      }
    }
  }

  Future<void> _triggerAIMoveForPlayer(Player player) async {
    if (status != 'playing' || _isAnimating) return;

    List<_MoveOption> allMoves = [];
    for (int r = 0; r < 5; r++) {
      for (int c = 0; c < 5; c++) {
        if (board[r][c] == player) {
          Point start = Point(r, c);
          Map<String, _MoveData> moves = {};

          for (int dr = -1; dr <= 1; dr++) {
            for (int dc = -1; dc <= 1; dc++) {
              if (dr == 0 && dc == 0) continue;
              if (dr != 0 && dc != 0 && (start.r + start.c) % 2 != 0) continue;
              int nr = start.r + dr;
              int nc = start.c + dc;
              if (nr >= 0 && nr < 5 && nc >= 0 && nc < 5 && board[nr][nc] == null) {
                moves["$nr,$nc"] = _MoveData(victims: [], path: [Point(nr, nc)]);
              }
            }
          }
          _findJumpSequencesForPlayer(start, board, [], [], moves, player);

          moves.forEach((target, data) {
            allMoves.add(_MoveOption(
              from: start,
              to: data.path.last,
              moveData: data,
            ));
          });
        }
      }
    }

    if (allMoves.isNotEmpty) {
      allMoves.sort((a, b) {
        if (b.moveData.victims.length != a.moveData.victims.length) {
          return b.moveData.victims.length.compareTo(a.moveData.victims.length);
        }
        double distA = (a.to.r - 2).abs() + (a.to.c - 2).abs().toDouble();
        double distB = (b.to.r - 2).abs() + (b.to.c - 2).abs().toDouble();
        return distA.compareTo(distB);
      });

      _MoveOption best = allMoves.first;
      setState(() {
        validMovesMap = { "${best.to.r},${best.to.c}": best.moveData };
      });
      _makeMove(best.from, best.to);
    }
  }

  void _findJumpSequencesForPlayer(Point current, List<List<Player?>> currentBoard, List<Point> captured, List<Point> path, Map<String, _MoveData> results, Player p) {
    for (int dr = -1; dr <= 1; dr++) {
      for (int dc = -1; dc <= 1; dc++) {
        if (dr == 0 && dc == 0) continue;
        bool isDiagonal = dr != 0 && dc != 0;
        if (isDiagonal && (current.r + current.c) % 2 != 0) continue;

        int midR = current.r + dr;
        int midC = current.c + dc;
        int endR = current.r + 2 * dr;
        int endC = current.c + 2 * dc;

        if (endR >= 0 && endR < 5 && endC >= 0 && endC < 5) {
          Player? midPiece = currentBoard[midR][midC];
          Player? endPiece = currentBoard[endR][endC];

          if (midPiece != null && midPiece != p && endPiece == null) {
            Point landingPoint = Point(endR, endC);
            String landingKey = "$endR,$endC";
            Point capturedPoint = Point(midR, midC);

            if (!captured.contains(capturedPoint)) {
              List<Point> newCaptured = List.from(captured)..add(capturedPoint);
              List<Point> newPath = List.from(path)..add(landingPoint);
              
              if (!results.containsKey(landingKey) || results[landingKey]!.victims.length < newCaptured.length) {
                results[landingKey] = _MoveData(victims: newCaptured, path: newPath);
              }

              List<List<Player?>> nextBoard = currentBoard.map((row) => List<Player?>.from(row)).toList();
              nextBoard[current.r][current.c] = null;
              nextBoard[midR][midC] = null;
              nextBoard[endR][endC] = p;

              _findJumpSequencesForPlayer(landingPoint, nextBoard, newCaptured, newPath, results, p);
            }
          }
        }
      }
    }
  }

  Future<void> _makeMove(Point from, Point to) async {
    _turnTimer?.cancel();
    String key = "${to.r},${to.c}";
    _MoveData moveData = validMovesMap[key]!;
    
    setState(() {
      _isAnimating = true;
      validMovesMap = {};
    });

    var movingBead = beadList.firstWhere((b) => !b.isCaptured && b.r == from.r && b.c == from.c);

    for (int i = 0; i < moveData.path.length; i++) {
      Point nextStep = moveData.path[i];
      
      setState(() {
        board[movingBead.r][movingBead.c] = null;
        movingBead.r = nextStep.r;
        movingBead.c = nextStep.c;
        board[nextStep.r][nextStep.c] = localPlayer;
      });

      if (moveData.victims.isNotEmpty) {
        _playSound('capture.mp3');
        Point prev = (i == 0) ? from : moveData.path[i-1];
        int victimR = (prev.r + nextStep.r) ~/ 2;
        int victimC = (prev.c + nextStep.c) ~/ 2;
        
        setState(() {
          board[victimR][victimC] = null;
          var victimBead = beadList.firstWhere((b) => !b.isCaptured && b.r == victimR && b.c == victimC);
          victimBead.isCaptured = true;
          
          if (localPlayer == Player.one) {
            player2Beads--;
          } else {
            player1Beads--;
          }
        });
      } else {
        _playSound('move.mp3');
      }

      await Future.delayed(const Duration(milliseconds: 600));
    }

    setState(() => _isAnimating = false);
    _finalizeMove();
  }

  Future<void> _finalizeMove() async {
    bool isGameOver = player1Beads == 0 || player2Beads == 0;
    Player nextTurn = localPlayer == Player.one ? Player.two : Player.one;
    String? winName;
    if (isGameOver) {
      winName = player1Beads == 0 ? player2Name : player1Name;
      _playSound('win.mp3');
    }

    List<List<String?>> boardJson = board.map((row) => row.map((cell) {
      if (cell == Player.one) return 'one';
      if (cell == Player.two) return 'two';
      return null;
    }).toList()).toList();

    List<Map<String, dynamic>> beadsJson = beadList.map((b) => {
      'id': b.id,
      'player': b.player == Player.one ? 'one' : 'two',
      'r': b.r,
      'c': b.c,
      'isCaptured': b.isCaptured,
    }).toList();

    try {
      _skipNextStreamUpdate = true;
      await Supabase.instance.client.from('games').update({
        'board': boardJson,
        'beads': beadsJson,
        'turn': nextTurn == Player.one ? 'one' : 'two',
        'p1_beads': player1Beads,
        'p2_beads': player2Beads,
        'status': isGameOver ? 'completed' : 'playing',
        'winner': winName,
      }).eq('id', widget.roomId);
    } catch (e) {
      _skipNextStreamUpdate = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error syncing move: $e')),
      );
    }

    selectedPoint = null;
    validMovesMap = {};
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _gameStream,
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data!.isNotEmpty) {
          var data = snapshot.data!.first;
          if (_skipNextStreamUpdate) {
            _skipNextStreamUpdate = false;
          } else if (!_isAnimating) {
            _updateBoardFromData(data);
          }

          if (status == 'abandoned' && !_hasShownAbandonedDialog && !_hasLeftGame) {
            _hasShownAbandonedDialog = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => AlertDialog(
                  title: const Text("Opponent Left"),
                  content: const Text("Your opponent has left the game."),
                  actions: [
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.pop(context);
                      },
                      child: const Text("OK"),
                    ),
                  ],
                ),
              );
            });
          }
        }

        return Scaffold(
          backgroundColor: const Color(0xFFFDEBD0),
          appBar: AppBar(
            title: Text("Room: ${widget.roomId}"),
            centerTitle: true,
            backgroundColor: const Color(0xFF4E342E),
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: const Icon(Icons.exit_to_app),
                tooltip: "Leave Game",
                onPressed: _confirmLeave,
              ),
            ],
          ),
          body: status == 'waiting'
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(30.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(color: Color(0xFF4E342E)),
                        const SizedBox(height: 30),
                        const Text(
                          "Waiting for Opponent to Join...",
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF4E342E)),
                        ),
                        const SizedBox(height: 20),
                        SelectableText(
                          "Room Code: ${widget.roomId}",
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFFB71C1C)),
                        ),
                        const SizedBox(height: 10),
                        const Text("Share this code with your friend!", style: TextStyle(color: Colors.brown)),
                      ],
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    double horizontalPadding = 40.0;
                    double baseSize = constraints.maxWidth - (horizontalPadding * 2);
                    if (baseSize > constraints.maxHeight * 0.5) {
                      baseSize = constraints.maxHeight * 0.5;
                    }

                    double beadSize = baseSize * 0.12;
                    double totalBoardSize = baseSize + beadSize;

                    return Column(
                      children: [
                        const SizedBox(height: 20),
                        _buildScoreBoard(),
                        const Spacer(),
                        Center(
                          child: SizedBox(
                            width: totalBoardSize,
                            height: totalBoardSize,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                CustomPaint(
                                  size: Size(totalBoardSize, totalBoardSize),
                                  painter: BoardPainter(padding: beadSize / 2),
                                ),
                                _buildBeads(totalBoardSize, beadSize / 2, beadSize),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        _buildBottomPanel(),
                      ],
                    );
                  },
                ),
        );
      },
    );
  }

  Widget _buildScoreBoard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _playerBadge(player1Name ?? 'Player 1', player1Beads, Colors.red[700]!, turn == Player.one),
          _playerBadge(player2Name ?? 'Player 2', player2Beads, Colors.blue[800]!, turn == Player.two),
        ],
      ),
    );
  }

  Widget _playerBadge(String name, int count, Color color, bool active) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: active ? color.withOpacity(0.1) : Colors.white.withOpacity(0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: active ? color : Colors.grey[400]!, width: 2),
      ),
      child: Column(
        children: [
          Text(name, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
          Text("$count", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
        ],
      ),
    );
  }

  Widget _buildBeads(double totalSize, double offset, double beadSize) {
    double drawWidth = totalSize - (2 * offset);
    double step = drawWidth / 4;
    double hitAreaSize = step;

    List<Widget> beads = [];
    
    for (var bead in beadList) {
      if (bead.isCaptured) continue;
      
      bool isSelected = selectedPoint?.r == bead.r && selectedPoint?.c == bead.c;
      
      beads.add(
        AnimatedPositioned(
          key: ValueKey(bead.id),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
          left: offset + (bead.c * step) - (beadSize / 2),
          top: offset + (bead.r * step) - (beadSize / 2),
          child: IgnorePointer(
            child: AnimatedScale(
              scale: isSelected ? 1.2 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: Container(
                width: beadSize,
                height: beadSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: bead.player == Player.one ? Colors.red[700]! : Colors.blue[800]!,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 4,
                      offset: const Offset(2, 2),
                    )
                  ],
                  border: isSelected 
                    ? Border.all(color: Colors.white, width: 3) 
                    : Border.all(color: Colors.black26, width: 1),
                ),
              ),
            ),
          ),
        ),
      );
    }

    for (int r = 0; r < 5; r++) {
      for (int c = 0; c < 5; c++) {
        bool isValid = validMovesMap.containsKey("$r,$c");

        beads.add(
          Positioned(
            left: offset + (c * step) - (hitAreaSize / 2),
            top: offset + (r * step) - (hitAreaSize / 2),
            child: GestureDetector(
              onTap: () => _onPointTap(r, c),
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: hitAreaSize,
                height: hitAreaSize,
                alignment: Alignment.center,
                child: isValid
                  ? Container(
                      width: beadSize * 0.8,
                      height: beadSize * 0.8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.greenAccent[700]!.withOpacity(0.5),
                        border: Border.all(color: Colors.greenAccent[700]!, width: 2),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.circle, 
                          size: beadSize * 0.2, 
                          color: Colors.white.withOpacity(0.8),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
              ),
            ),
          ),
        );
      }
    }
    
    return Stack(children: beads);
  }

  Widget _buildBottomPanel() {
    bool localWantsReplay = widget.isPlayer1 ? p1WantsReplay : p2WantsReplay;
    bool opponentWantsReplay = widget.isPlayer1 ? p2WantsReplay : p1WantsReplay;

    String msg = status == 'completed'
        ? (winner != null ? "$winner Wins!" : "Game Over")
        : (status == 'abandoned' ? "Opponent left the game" : (isMyTurn ? "Your Turn (${widget.playerName})" : "Opponent's Turn..."));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Color(0xFF3E2723),
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == 'playing') ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Turn Time Left:", style: TextStyle(color: Colors.white70, fontSize: 12)),
                Text("${_remainingSeconds}s", style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _remainingSeconds / 45.0,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.amberAccent),
                minHeight: 5,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            msg,
            style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
          ),
          if (status == 'completed') ...[
            const SizedBox(height: 12),
            if (opponentWantsReplay && !localWantsReplay)
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text(
                  "Opponent requested Play Again!",
                  style: TextStyle(
                    color: Colors.amberAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            localWantsReplay
                ? const Text(
                    "Waiting for opponent to accept...",
                    style: TextStyle(color: Colors.white70, fontStyle: FontStyle.italic),
                  )
                : ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                    onPressed: _requestPlayAgain,
                    icon: const Icon(Icons.replay),
                    label: const Text("PLAY AGAIN", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
          ],
          const SizedBox(height: 8),
          const Text(
            "Developed by Kumail Computer",
            style: TextStyle(
                fontSize: 10, color: Colors.white70, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }
}

class _MoveData {
  final List<Point> victims;
  final List<Point> path;
  _MoveData({required this.victims, required this.path});
}

class _MoveOption {
  final Point from;
  final Point to;
  final _MoveData moveData;
  _MoveOption({required this.from, required this.to, required this.moveData});
}
