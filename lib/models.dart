enum Player { one, two }

class Point {
  final int r;
  final int c;
  Point(this.r, this.c);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Point && runtimeType == other.runtimeType && r == other.r && c == other.c;

  @override
  int get hashCode => r.hashCode ^ c.hashCode;
}

class Bead {
  final int id;
  final Player player;
  int r;
  int c;
  bool isCaptured;
  Bead({
    required this.id,
    required this.player,
    required this.r,
    required this.c,
    this.isCaptured = false,
  });
}
