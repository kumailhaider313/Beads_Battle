import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'models.dart';
import 'board_painter.dart';

class GamePage extends StatefulWidget {
  final String p1Name;
  final String p2Name;
  final bool isComputerMode;
  const GamePage({
    super.key, 
    required this.p1Name, 
    required this.p2Name, 
    this.isComputerMode = false,
  });

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  late List<List<Player?>> board;
  List<Bead> beadList = [];
  Player turn = Player.one;
  Point? selectedPoint;
  Map<String, List<Point>> validMovesMap = {}; // Maps "r,c" to list of captured beads
  int player1Beads = 12;
  int player2Beads = 12;
  late String message;
  bool isGameOver = false;
  bool _isComputerThinking = false;
  
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    message = "${widget.p1Name}'s Turn";
    _initializeBoard();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  void _playSound(String fileName) {
    _audioPlayer.play(AssetSource('sounds/$fileName'), mode: PlayerMode.lowLatency);
  }

  void _initializeBoard() {
    board = List.generate(5, (_) => List.generate(5, (_) => null));
    beadList = [];
    int idCounter = 0;
    
    // Player 1 (Top)
    for (int i = 0; i < 2; i++) {
      for (int j = 0; j < 5; j++) {
        board[i][j] = Player.one;
        beadList.add(Bead(id: idCounter++, player: Player.one, r: i, c: j));
      }
    }
    board[2][0] = Player.one;
    beadList.add(Bead(id: idCounter++, player: Player.one, r: 2, c: 0));
    board[2][1] = Player.one;
    beadList.add(Bead(id: idCounter++, player: Player.one, r: 2, c: 1));

    // Player 2 (Bottom)
    for (int i = 3; i < 5; i++) {
      for (int j = 0; j < 5; j++) {
        board[i][j] = Player.two;
        beadList.add(Bead(id: idCounter++, player: Player.two, r: i, c: j));
      }
    }
    board[2][3] = Player.two;
    beadList.add(Bead(id: idCounter++, player: Player.two, r: 2, c: 3));
    board[2][4] = Player.two;
    beadList.add(Bead(id: idCounter++, player: Player.two, r: 2, c: 4));

    player1Beads = 12;
    player2Beads = 12;
    turn = Player.one;
    selectedPoint = null;
    validMovesMap = {};
    message = "${widget.p1Name}'s Turn";
    isGameOver = false;

    if (widget.isComputerMode && turn == Player.one) {
      _triggerComputerMove();
    }
  }

  void _onPointTap(int r, int c) {
    if (isGameOver) return;

    Point p = Point(r, c);
    String key = "$r,$c";
    Player? piece = board[r][c];

    setState(() {
      if (selectedPoint == null) {
        if (piece == turn) {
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
        } else if (piece == turn) {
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

    // 1. Single moves (Adjacent)
    for (int dr = -1; dr <= 1; dr++) {
      for (int dc = -1; dc <= 1; dc++) {
        if (dr == 0 && dc == 0) continue;
        bool isDiagonal = dr != 0 && dc != 0;
        if (isDiagonal && (start.r + start.c) % 2 != 0) continue;

        int nr = start.r + dr;
        int nc = start.c + dc;
        if (nr >= 0 && nr < 5 && nc >= 0 && nc < 5 && board[nr][nc] == null) {
          validMovesMap["$nr,$nc"] = [];
        }
      }
    }

    // 2. Recursive Jumps
    _findJumpSequences(start, board, [], validMovesMap);
  }

  void _findJumpSequences(Point current, List<List<Player?>> currentBoard, List<Point> captured, Map<String, List<Point>> results) {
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

          if (midPiece != null && midPiece != turn && endPiece == null) {
            Point landingPoint = Point(endR, endC);
            String landingKey = "$endR,$endC";
            Point capturedPoint = Point(midR, midC);

            if (!captured.contains(capturedPoint)) {
              List<Point> newCaptured = List.from(captured)..add(capturedPoint);
              
              if (!results.containsKey(landingKey) || results[landingKey]!.length < newCaptured.length) {
                results[landingKey] = newCaptured;
              }

              List<List<Player?>> nextBoard = currentBoard.map((row) => List<Player?>.from(row)).toList();
              nextBoard[current.r][current.c] = null;
              nextBoard[midR][midC] = null;
              nextBoard[endR][endC] = turn;

              _findJumpSequences(landingPoint, nextBoard, newCaptured, results);
            }
          }
        }
      }
    }
  }

  void _makeMove(Point from, Point to) {
    String key = "${to.r},${to.c}";
    List<Point> victims = validMovesMap[key]!;
    
    if (victims.isNotEmpty) {
      _playSound('capture.mp3');
    } else {
      _playSound('move.mp3');
    }

    // Update logic board
    board[to.r][to.c] = board[from.r][from.c];
    board[from.r][from.c] = null;

    // Update bead positions for animation
    var movingBead = beadList.firstWhere((b) => !b.isCaptured && b.r == from.r && b.c == from.c);
    movingBead.r = to.r;
    movingBead.c = to.c;

    for (var v in victims) {
      board[v.r][v.c] = null;
      var victimBead = beadList.firstWhere((b) => !b.isCaptured && b.r == v.r && b.c == v.c);
      victimBead.isCaptured = true;
      
      if (turn == Player.one) {
        player2Beads--;
      } else {
        player1Beads--;
      }
    }

    _finalizeTurn();
  }

  void _finalizeTurn() {
    if (player1Beads == 0 || player2Beads == 0) {
      isGameOver = true;
      message = player1Beads == 0 ? "${widget.p2Name} Wins!" : "${widget.p1Name} Wins!";
      _playSound('win.mp3');
    } else {
      turn = turn == Player.one ? Player.two : Player.one;
      message = turn == Player.one ? "${widget.p1Name}'s Turn" : "${widget.p2Name}'s Turn";

      if (widget.isComputerMode && turn == Player.one && !isGameOver) {
        _triggerComputerMove();
      }
    }
    selectedPoint = null;
    validMovesMap = {};
  }

  Future<void> _triggerComputerMove() async {
    setState(() => _isComputerThinking = true);
    await Future.delayed(const Duration(milliseconds: 1000));
    if (!mounted || isGameOver) return;

    // AI Logic:
    // 1. Find all possible moves for all pieces
    // 2. Prioritize multi-captures, then single captures, then normal moves.

    List<_MoveOption> allMoves = [];
    for (int r = 0; r < 5; r++) {
      for (int c = 0; c < 5; c++) {
        if (board[r][c] == Player.one) {
          Point start = Point(r, c);
          Map<String, List<Point>> moves = {};

          // Single moves
          for (int dr = -1; dr <= 1; dr++) {
            for (int dc = -1; dc <= 1; dc++) {
              if (dr == 0 && dc == 0) continue;
              if (dr != 0 && dc != 0 && (start.r + start.c) % 2 != 0) continue;
              int nr = start.r + dr;
              int nc = start.c + dc;
              if (nr >= 0 && nr < 5 && nc >= 0 && nc < 5 && board[nr][nc] == null) {
                moves["$nr,$nc"] = [];
              }
            }
          }
          // Jumps
          _findJumpSequences(start, board, [], moves);

          moves.forEach((target, captured) {
            List<String> parts = target.split(',');
            allMoves.add(_MoveOption(
              from: start,
              to: Point(int.parse(parts[0]), int.parse(parts[1])),
              victims: captured,
            ));
          });
        }
      }
    }

    if (allMoves.isNotEmpty) {
      // Sort: Most victims first, then distance to center (row 2, col 2) for variety
      allMoves.sort((a, b) {
        if (b.victims.length != a.victims.length) {
          return b.victims.length.compareTo(a.victims.length);
        }
        double distA = (a.to.r - 2).abs() + (a.to.c - 2).abs().toDouble();
        double distB = (b.to.r - 2).abs() + (b.to.c - 2).abs().toDouble();
        return distA.compareTo(distB);
      });

      // Pick top move (or add slight randomness to top 2 if they have equal kills)
      _MoveOption best = allMoves.first;
      
      setState(() {
        _isComputerThinking = false;
        // Mocking the taps to trigger state changes
        validMovesMap = { "${best.to.r},${best.to.c}": best.victims };
        _makeMove(best.from, best.to);
      });
    } else {
      setState(() => _isComputerThinking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDEBD0),
      appBar: AppBar(
        title: const Text('Beads Battle'),
        centerTitle: true,
        backgroundColor: const Color(0xFF4E342E),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _playSound('tap.mp3');
              setState(() => _initializeBoard());
            },
          )
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          double horizontalPadding = 40.0;
          double baseSize = constraints.maxWidth - (horizontalPadding * 2);
          if (baseSize > constraints.maxHeight * 0.5) {
            baseSize = constraints.maxHeight * 0.5;
          }

          double beadSize = baseSize * 0.12;
          double totalBoardSize = baseSize + beadSize; // Extra space for tokens on edges

          return Column(
            children: [
              const SizedBox(height: 20),
              _buildScoreBoard(),
              const Spacer(),
              Center(
                child: AbsorbPointer(
                  absorbing: _isComputerThinking,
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
              ),
              const Spacer(),
              _buildBottomPanel(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildScoreBoard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _playerBadge(widget.p1Name, player1Beads, Colors.red[700]!, turn == Player.one),
          _playerBadge(widget.p2Name, player2Beads, Colors.blue[800]!, turn == Player.two),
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
    
    // 1. Draw actual beads from beadList
    for (var bead in beadList) {
      if (bead.isCaptured) continue;
      
      bool isSelected = selectedPoint?.r == bead.r && selectedPoint?.c == bead.c;
      
      beads.add(
        AnimatedPositioned(
          key: ValueKey(bead.id),
          duration: const Duration(milliseconds: 600), // Slower transition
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

    // 2. Draw invisible hit areas and valid move dots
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

  Color _getColor(Player? p, bool isValid) {
    if (isValid) return Colors.greenAccent[700]!.withOpacity(0.8);
    if (p == Player.one) return Colors.red[700]!;
    if (p == Player.two) return Colors.blue[800]!;
    return Colors.transparent;
  }

  Widget _buildBottomPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: const BoxDecoration(
        color: Color(0xFF3E2723),
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            style: const TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            "Developed by Kumail Computer",
            style: TextStyle(
                fontSize: 10, color: Colors.white70, fontStyle: FontStyle.italic),
          ),
          if (isGameOver)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
                onPressed: () {
                  _playSound('tap.mp3');
                  setState(() => _initializeBoard());
                },
                child: const Text("Play Again"),
              ),
            ),
        ],
      ),
    );
  }
}

class _MoveOption {
  final Point from;
  final Point to;
  final List<Point> victims;
  _MoveOption({required this.from, required this.to, required this.victims});
}
