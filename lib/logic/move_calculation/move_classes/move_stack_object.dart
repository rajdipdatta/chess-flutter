import '../../chess_piece.dart';
import 'move.dart';

/// Represents a complete move entry in the move history/stack
/// Stores all information needed to undo a move (for undo/redo functionality)
class MoveStackObject {
  Move move;  /// The move that was executed
  ChessPiece? movedPiece;  /// The piece that was moved
  ChessPiece? takenPiece;  /// The piece that was captured (if any)
  ChessPiece? enPassantPiece;  /// Enemy pawn that can be captured en passant next turn
  bool castled = false;  /// Whether the move was a castling move
  bool promotion = false;  /// Whether a pawn was promoted
  ChessPieceType? promotionType;  /// What piece the pawn was promoted to
  bool enPassant = false;  /// Whether the move was an en passant capture
  List<List<Move>>? possibleOpenings;  /// Known chess openings matching the move sequence so far

  /// Constructor stores all move information for undo/redo
  MoveStackObject(this.move, this.movedPiece, this.takenPiece,
      this.enPassantPiece, this.possibleOpenings);
}