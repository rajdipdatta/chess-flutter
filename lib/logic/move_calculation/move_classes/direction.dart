/// Represents a direction vector on the chess board
/// Used for calculating sliding piece moves (bishop, rook, queen)
class Direction {
  final int up;     /// Vertical direction: 1 (up), -1 (down), 0 (no vertical movement)
  final int right;  /// Horizontal direction: 1 (right), -1 (left), 0 (no horizontal movement)

  const Direction(this.up, this.right);
}

/// Predefined direction constants for all 8 possible move directions
const UP = Direction(1, 0);
const UP_RIGHT = Direction(1, 1);
const RIGHT = Direction(0, 1);
const DOWN_RIGHT = Direction(-1, 1);
const DOWN = Direction(-1, 0);
const DOWN_LEFT = Direction(-1, -1);
const LEFT = Direction(0, -1);
const UP_LEFT = Direction(1, -1);
