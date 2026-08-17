import 'package:en_passant/logic/move_calculation/move_classes/direction.dart';
import 'package:en_passant/logic/move_calculation/move_classes/move_and_value.dart';
import 'package:en_passant/logic/shared_functions.dart';
import 'package:en_passant/views/components/chess_view/promotion_dialog.dart';
import 'package:en_passant/views/components/main_menu_view/game_options/side_picker.dart';

import '../chess_board.dart';
import '../chess_piece.dart';
import 'move_classes/move.dart';

const PAWN_DIAGONALS_1 = [DOWN_LEFT, DOWN_RIGHT];
const PAWN_DIAGONALS_2 = [UP_LEFT, UP_RIGHT];
const KNIGHT_MOVES = [
  Direction(1, 2),
  Direction(-1, 2),
  Direction(1, -2),
  Direction(-1, -2),
  Direction(2, 1),
  Direction(-2, 1),
  Direction(2, -1),
  Direction(-2, -1)
];
const BISHOP_MOVES = [UP_RIGHT, DOWN_RIGHT, DOWN_LEFT, UP_LEFT];
const ROOK_MOVES = [UP, RIGHT, DOWN, LEFT];
const KING_QUEEN_MOVES = [
  UP,
  UP_RIGHT,
  RIGHT,
  DOWN_RIGHT,
  DOWN,
  DOWN_LEFT,
  LEFT,
  UP_LEFT
];

/// Generates all legal moves for a player, sorted by move quality
/// Evaluates moves by board position value after executing them
/// Handles pawn promotion by generating move variants for each promotion type
List<Move> allMoves(Player player, ChessBoard board, int aiDifficulty) {
  List<MoveAndValue> moves = [];
  var pieces = List.from(piecesForPlayer(player, board));
  for (var piece in pieces) {
    var tiles = movesForPiece(piece, board);
    for (var tile in tiles) {
      if (piece.type == ChessPieceType.pawn &&
          (tileToRow(tile) == 0 || tileToRow(tile) == 7)) {
        for (var promotion in PROMOTIONS) {
          var move =
              MoveAndValue(Move(piece.tile, tile, promotionType: promotion), 0);
          push(move.move, board, promotionType: promotion);
          move.value = boardValue(board);
          pop(board);
          moves.add(move);
        }
      } else {
        var move = MoveAndValue(Move(piece.tile, tile), 0);
        push(move.move, board);
        move.value = boardValue(board);
        pop(board);
        moves.add(move);
      }
    }
  }
  moves.sort((a, b) => _compareMoves(a, b, player, board));
  return moves.map((move) => move.move).toList();
}

/// Comparator function for sorting moves by value
/// Player 1 prefers high values, player 2 prefers low values
int _compareMoves(
    MoveAndValue a, MoveAndValue b, Player player, ChessBoard board) {
  return player == Player.player1
      ? b.value.compareTo(a.value)
      : a.value.compareTo(b.value);
}

/// Generates all legal moves available to a piece
/// Dispatches to piece-specific move generation based on piece type
/// Filters out moves that would put the king in check (if legal=true)
List<int> movesForPiece(ChessPiece piece, ChessBoard board,
    {bool legal = true}) {
  List<int> moves;
  switch (piece.type) {
    case ChessPieceType.pawn:
      {
        moves = _pawnMoves(piece, board);
      }
      break;
    case ChessPieceType.knight:
      {
        moves = _knightMoves(piece, board);
      }
      break;
    case ChessPieceType.bishop:
      {
        moves = _bishopMoves(piece, board);
      }
      break;
    case ChessPieceType.rook:
      {
        moves = _rookMoves(piece, board, legal);
      }
      break;
    case ChessPieceType.queen:
      {
        moves = _queenMoves(piece, board);
      }
      break;
    case ChessPieceType.king:
      {
        moves = _kingMoves(piece, board, legal);
      }
      break;
    default:
      {
        moves = [];
      }
  }
  if (legal) {
    moves.removeWhere((move) => _movePutsKingInCheck(piece, move, board));
  }
  return moves;
}

/// Generates all valid pawn moves including forward moves and diagonal attacks
/// Handles initial 2-square move and en passant captures
List<int> _pawnMoves(ChessPiece pawn, ChessBoard board) {
  List<int> moves = [];
  var offset = pawn.player == Player.player1 ? -8 : 8;
  var firstTile = pawn.tile + offset;
  if (board.tiles[firstTile] == null) {
    moves.add(firstTile);
    if (pawn.moveCount == 0) {
      var secondTile = firstTile + offset;
      if (board.tiles[secondTile] == null) {
        moves.add(secondTile);
      }
    }
  }
  return moves + _pawnDiagonalAttacks(pawn, board);
}

/// Generates diagonal attack moves for a pawn
/// Includes regular captures and en passant captures
List<int> _pawnDiagonalAttacks(ChessPiece pawn, ChessBoard board) {
  List<int> moves = [];
  var diagonals =
      pawn.player == Player.player1 ? PAWN_DIAGONALS_1 : PAWN_DIAGONALS_2;
  for (var diagonal in diagonals) {
    var row = tileToRow(pawn.tile) + diagonal.up;
    var col = tileToCol(pawn.tile) + diagonal.right;
    if (_inBounds(row, col)) {
      var takenPiece = board.tiles[_rowColToTile(row, col)];
      if ((takenPiece != null &&
              takenPiece.player == oppositePlayer(pawn.player)) ||
          _canTakeEnPassant(pawn.player, _rowColToTile(row, col), board)) {
        moves.add(_rowColToTile(row, col));
      }
    }
  }
  return moves;
}

/// Checks if a pawn can be captured via en passant at a specific diagonal tile
/// Validates that the target square has an en passant-eligible enemy pawn
bool _canTakeEnPassant(Player pawnPlayer, int diagonal, ChessBoard board) {
  var offset = (pawnPlayer == Player.player1) ? 8 : -8;
  var takenPiece = board.tiles[diagonal + offset];
  return takenPiece != null &&
      takenPiece.player != pawnPlayer &&
      takenPiece == board.enPassantPiece;
}

/// Generates all L-shaped moves available to a knight
/// Knights can move regardless of blocking pieces
List<int> _knightMoves(ChessPiece knight, ChessBoard board) {
  return _movesFromDirections(knight, board, KNIGHT_MOVES, false);
}

/// Generates all diagonal moves available to a bishop
List<int> _bishopMoves(ChessPiece bishop, ChessBoard board) {
  return _movesFromDirections(bishop, board, BISHOP_MOVES, true);
}

/// Generates all straight-line moves available to a rook, excluding castling
/// Castling moves are handled separately by _rookCastleMove
List<int> _rookMoves(ChessPiece rook, ChessBoard board, bool legal) {
  return _movesFromDirections(rook, board, ROOK_MOVES, true) +
      _rookCastleMove(rook, board, legal);
}

/// Generates all moves available to a queen (combination of rook and bishop moves)
List<int> _queenMoves(ChessPiece queen, ChessBoard board) {
  return _movesFromDirections(queen, board, KING_QUEEN_MOVES, true);
}

/// Generates all moves available to a king (one square in any direction) plus castling
List<int> _kingMoves(ChessPiece king, ChessBoard board, bool legal) {
  return _movesFromDirections(king, board, KING_QUEEN_MOVES, false) +
      _kingCastleMoves(king, board, legal);
}

/// Returns castling move with rook if conditions are met
/// This represents the king's castling move (destination is the rook's position)
List<int> _rookCastleMove(ChessPiece rook, ChessBoard board, bool legal) {
  if (!legal || !kingInCheck(rook.player, board)) {
    var king = kingForPlayer(rook.player, board);
    if (_canCastle(king, rook, board, legal)) {
      return [king?.tile ?? 0];
    }
  }
  return [];
}

/// Returns all castling move options available to a king
/// Checks castling rights and path requirements
List<int> _kingCastleMoves(ChessPiece king, ChessBoard board, bool legal) {
  List<int> moves = [];
  if (!legal || !kingInCheck(king.player, board)) {
    for (var rook in rooksForPlayer(king.player, board)) {
      if (_canCastle(king, rook, board, legal)) {
        moves.add(rook.tile);
      }
    }
  }
  return moves;
}

/// Validates castling requirements between king and rook
/// Checks: no prior moves, clear path, and king not in/through check
bool _canCastle(
    ChessPiece? king, ChessPiece rook, ChessBoard board, bool legal) {
  if (rook.moveCount == 0 && king?.moveCount == 0) {
    var offset = (king?.tile ?? 0) - rook.tile > 0 ? 1 : -1;
    var tile = rook.tile;
    while (tile != king?.tile) {
      tile += offset;
      if ((board.tiles[tile] != null && tile != king?.tile) ||
          (legal &&
              _kingInCheckAtTile(
                  tile, king?.player ?? Player.player1, board))) {
        return false;
      }
    }
    return true;
  }
  return false;
}

/// Generates moves in specified directions until board edge or obstruction
/// Used for sliding pieces (bishop, rook, queen) and king/queen one-square moves
/// repeat: if true, continues in direction until blocked; if false, moves only one square
List<int> _movesFromDirections(ChessPiece piece, ChessBoard board,
    List<Direction> directions, bool repeat) {
  List<int> moves = [];
  for (var direction in directions) {
    var row = tileToRow(piece.tile);
    var col = tileToCol(piece.tile);
    do {
      row += direction.up;
      col += direction.right;
      if (_inBounds(row, col)) {
        var possiblePiece = board.tiles[_rowColToTile(row, col)];
        if (possiblePiece != null) {
          if (possiblePiece.player != piece.player) {
            moves.add(_rowColToTile(row, col));
          }
          break;
        } else {
          moves.add(_rowColToTile(row, col));
        }
      }
      if (!repeat) {
        break;
      }
    } while (_inBounds(row, col));
  }
  return moves;
}

/// Tests if a move would leave the player's king in check
/// Temporarily executes the move, checks king safety, then undoes it
bool _movePutsKingInCheck(ChessPiece piece, int move, ChessBoard board) {
  push(Move(piece.tile, move), board);
  var check = kingInCheck(piece.player, board);
  pop(board);
  return check;
}

/// Checks if a specific tile is under attack by the opponent
/// Used to validate castling path safety
bool _kingInCheckAtTile(int tile, Player player, ChessBoard board) {
  for (var piece in piecesForPlayer(oppositePlayer(player), board)) {
    if (movesForPiece(piece, board, legal: false).contains(tile)) {
      return true;
    }
  }
  return false;
}

/// Checks if a player's king is currently under attack
/// King is in check if any opponent piece can capture it
bool kingInCheck(Player player, ChessBoard board) {
  for (var piece in piecesForPlayer(oppositePlayer(player), board)) {
    if (movesForPiece(piece, board, legal: false)
        .contains(kingForPlayer(player, board)?.tile)) {
      return true;
    }
  }
  return false;
}

/// Checks if a player is in checkmate (king in check with no legal moves)
bool kingInCheckmate(Player player, ChessBoard board) {
  for (var piece in piecesForPlayer(player, board)) {
    if (movesForPiece(piece, board).isNotEmpty) {
      return false;
    }
  }
  return true;
}

/// Validates that a row and column coordinate is within the chess board bounds
bool _inBounds(int row, int col) {
  return row >= 0 && row < 8 && col >= 0 && col < 8;
}

/// Converts row and column coordinates to a tile index (0-63)
int _rowColToTile(int row, int col) {
  return row * 8 + col;
}
