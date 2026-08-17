import 'package:en_passant/views/components/main_menu_view/game_options/side_picker.dart';

import '../../chess_piece.dart';
import 'move.dart';

/// Contains metadata about a chess move for game logging and rule enforcement
/// Tracks special moves (castling, promotion, en passant) and game state conditions
class MoveMeta {
  Move? move;  /// The actual move that was played
  Player? player;  /// The player who made the move
  ChessPieceType? type;  /// The type of piece that was moved
  bool took = false;  /// Whether the move captured a piece
  bool kingCastle = false;  /// Whether the move was kingside castling (O-O)
  bool queenCastle = false;  /// Whether the move was queenside castling (O-O-O)
  bool promotion = false;  /// Whether the move resulted in pawn promotion
  ChessPieceType? promotionType;  /// What piece the pawn was promoted to
  bool isCheck = false;  /// Whether the move puts the opponent in check
  bool isCheckmate = false;  /// Whether the move results in checkmate
  bool isStalemate = false;  /// Whether the move results in stalemate
  bool rowIsAmbiguous = false;  /// Whether move ambiguity exists in the same row
  bool colIsAmbiguous = false;  /// Whether move ambiguity exists in the same column

  /// Constructor initializes move metadata
  MoveMeta(this.move, this.player, this.type);
}