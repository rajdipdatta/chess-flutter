import 'package:en_passant/logic/chess_piece.dart';

/// Represents a chess move from a source tile to a destination tile
/// Optionally includes the piece type for pawn promotion
class Move {
  int from;  /// Source tile (0-63)
  int to;    /// Destination tile (0-63)
  ChessPieceType promotionType;  /// Piece type if pawn reaches last rank

  /// Constructor initializes a move
  /// promotionType defaults to promotion (unspecified) if not provided
  Move(this.from, this.to, {this.promotionType = ChessPieceType.promotion});

  @override
  bool operator ==(move) =>
      this.from == (move as Move).from && this.to == move.to;
  @override
  int get hashCode => super.hashCode;
}
