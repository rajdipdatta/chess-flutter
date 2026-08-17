import 'move.dart';

/// Represents a move paired with its board evaluation value
/// Used for move sorting and AI decision making
class MoveAndValue {
  Move move;  /// The chess move
  int value;  /// The board value after executing the move (higher favors player 1)

  /// Constructor pairs a move with its evaluation value
  MoveAndValue(this.move, this.value);
}
