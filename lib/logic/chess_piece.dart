import 'package:en_passant/views/components/main_menu_view/game_options/side_picker.dart';

/// Enumeration of all chess piece types including promotion placeholder
enum ChessPieceType { pawn, rook, knight, bishop, king, queen, promotion }

/// Represents a single chess piece on the board
/// Tracks piece identity, type, owner, position, and move count for rules enforcement
class ChessPiece {
  int id;
  ChessPieceType type;
  Player player;
  int moveCount = 0;
  int tile;

  /// Getter returns the point value of the piece for board evaluation
  /// Player 1 pieces have positive values, Player 2 pieces have negative values
  /// King has highest value (20000) to prevent loss at all cost in evaluation
  int get value {
    int value = 0;
    switch (type) {
      case ChessPieceType.pawn:
        {
          value = 100;
        }
        break;
      case ChessPieceType.knight:
        {
          value = 320;
        }
        break;
      case ChessPieceType.bishop:
        {
          value = 330;
        }
        break;
      case ChessPieceType.rook:
        {
          value = 500;
        }
        break;
      case ChessPieceType.queen:
        {
          value = 900;
        }
        break;
      case ChessPieceType.king:
        {
          value = 20000;
        }
        break;
      default:
        {
          value = 0;
        }
    }
    return (player == Player.player1) ? value : -value;
  }

  /// Constructor initializes a chess piece with its properties
  /// id: unique identifier for the piece
  /// type: the kind of piece (pawn, rook, etc.)
  /// player: which player owns this piece  
  /// tile: initial board position (0-63)
  ChessPiece(this.id, this.type, this.player, this.tile);
}
