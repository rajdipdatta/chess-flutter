import 'package:en_passant/logic/move_calculation/move_classes/move_stack_object.dart';
import 'package:en_passant/logic/move_calculation/openings.dart';
import 'package:en_passant/logic/shared_functions.dart';
import 'package:en_passant/views/components/main_menu_view/game_options/side_picker.dart';

import 'chess_piece.dart';
import 'move_calculation/move_calculation.dart';
import 'move_calculation/move_classes/move.dart';
import 'move_calculation/move_classes/move_meta.dart';
import 'move_calculation/piece_square_tables.dart';

const KING_ROW_PIECES = [
  ChessPieceType.rook,
  ChessPieceType.knight,
  ChessPieceType.bishop,
  ChessPieceType.queen,
  ChessPieceType.king,
  ChessPieceType.bishop,
  ChessPieceType.knight,
  ChessPieceType.rook
];

/// Represents the chess board state and all pieces
/// Manages tiles, move history, piece lists, and castling rights
class ChessBoard {
  List<ChessPiece?> tiles = List.filled(64, null);
  List<MoveStackObject> moveStack = [];
  List<MoveStackObject> redoStack = [];
  List<ChessPiece> player1Pieces = [];
  List<ChessPiece> player2Pieces = [];
  List<ChessPiece> player1Rooks = [];
  List<ChessPiece> player2Rooks = [];
  List<ChessPiece> player1Queens = [];
  List<ChessPiece> player2Queens = [];
  ChessPiece? player1King;
  ChessPiece? player2King;
  ChessPiece? enPassantPiece;
  bool player1KingInCheck = false;
  bool player2KingInCheck = false;
  List<List<Move>> possibleOpenings = List.from(openings);
  int moveCount = 0;

  /// Constructor initializes the board with standard chess starting position
  /// Sets up all pieces for both players
  ChessBoard() {
    _addPiecesForPlayer(Player.player1);
    _addPiecesForPlayer(Player.player2);
  }

  /// Adds all pieces (pawns and back rank pieces) for a player to the board
  /// Also initializes piece lists (kings, rooks, queens) for quick lookup
  void _addPiecesForPlayer(Player player) {
    var kingRowOffset = player == Player.player1 ? 56 : 0;
    var pawnRowOffset = player == Player.player1 ? -8 : 8;
    var index = 0;
    for (var pieceType in KING_ROW_PIECES) {
      var id = player == Player.player1 ? index * 2 : index * 2 + 16;
      var piece = ChessPiece(id, pieceType, player, kingRowOffset + index);
      var pawn = ChessPiece(id + 1, ChessPieceType.pawn, player,
          kingRowOffset + pawnRowOffset + index);
      _setTile(piece.tile, piece, this);
      _setTile(pawn.tile, pawn, this);
      piecesForPlayer(player, this).addAll([piece, pawn]);
      if (piece.type == ChessPieceType.king) {
        player == Player.player1 ? player1King = piece : player2King = piece;
      } else if (piece.type == ChessPieceType.queen) {
        _queensForPlayer(player, this).add(piece);
      } else if (piece.type == ChessPieceType.rook) {
        rooksForPlayer(player, this).add(piece);
      }
      index++;
    }
  }
}

/// Calculates the total board value (advantage) for move evaluation
/// Positive value favors player 1, negative favors player 2
/// Includes piece values and positional bonuses from piece-square tables
int boardValue(ChessBoard board) {
  int value = 0;
  for (var piece in board.player1Pieces + board.player2Pieces) {
    value += piece.value + squareValue(piece, _inEndGame(board));
  }
  return value;
}

/// Executes a move on the board with all side effects and game logic
/// Handles standard moves, castling, promotion, and en passant
/// Returns move metadata including check/checkmate status and ambiguity info
/// Parameters: move - the move to execute, board - chess board state, getMeta - whether to calculate move metadata
MoveMeta push(Move move, ChessBoard board,
    {bool getMeta = false,
    ChessPieceType promotionType = ChessPieceType.promotion}) {
  var mso = MoveStackObject(move, board.tiles[move.from], board.tiles[move.to],
      board.enPassantPiece, List.from(board.possibleOpenings));
  var meta = MoveMeta(move, mso.movedPiece?.player, mso.movedPiece?.type);
  if (board.possibleOpenings.isNotEmpty) {
    _filterPossibleOpenings(board, move);
  }
  if (getMeta) {
    _checkMoveAmbiguity(move, meta, board);
  }
  if (_castled(mso.movedPiece, mso.takenPiece)) {
    _castle(board, mso, meta);
  } else {
    _standardMove(board, mso, meta);
    if (mso.movedPiece?.type == ChessPieceType.pawn) {
      if (_promotion(mso.movedPiece)) {
        mso.promotionType = promotionType;
        meta.promotionType = promotionType;
        _promote(board, mso, meta);
      }
      _checkEnPassant(board, mso, meta);
    }
  }
  if (_canTakeEnPassant(mso.movedPiece)) {
    board.enPassantPiece = mso.movedPiece;
  } else {
    board.enPassantPiece = null;
  }
  if (meta.type == ChessPieceType.pawn && meta.took) {
    meta.rowIsAmbiguous = true;
  }
  board.moveStack.add(mso);
  board.moveCount++;
  return meta;
}

/// Executes a move using a MoveStackObject (undo/redo operation)
/// Wraps the move from the MoveStackObject and executes it normally
MoveMeta pushMSO(MoveStackObject mso, ChessBoard board) {
  return push(mso.move, board,
      promotionType: mso.promotionType ?? ChessPieceType.promotion);
}

/// Reverses the last move on the board, restoring all previous state
/// Returns the undone MoveStackObject which can be redone later
MoveStackObject pop(ChessBoard board) {
  var mso = board.moveStack.removeLast();
  board.enPassantPiece = mso.enPassantPiece;
  board.possibleOpenings = mso.possibleOpenings ?? [];
  if (mso.castled) {
    _undoCastle(board, mso);
  } else {
    _undoStandardMove(board, mso);
    if (mso.promotion) {
      _undoPromote(board, mso);
    }
    if (mso.enPassant) {
      _addPiece(mso.enPassantPiece, board);
      _setTile(mso.enPassantPiece?.tile, mso.enPassantPiece, board);
    }
  }
  board.moveCount--;
  return mso;
}

/// Executes a standard piece move (not castling)
/// Updates tile positions, increments move count, and handles captures
void _standardMove(ChessBoard board, MoveStackObject mso, MoveMeta meta) {
  _setTile(mso.move.to, mso.movedPiece, board);
  _setTile(mso.move.from, null, board);
  mso.movedPiece?.moveCount++;
  if (mso.takenPiece != null) {
    _removePiece(mso.takenPiece, board);
    meta.took = true;
  }
}

/// Reverses a standard piece move to its original position
/// Restores captured pieces and decrements move count
void _undoStandardMove(ChessBoard board, MoveStackObject mso) {
  _setTile(mso.move.from, mso.movedPiece, board);
  _setTile(mso.move.to, null, board);
  if (mso.takenPiece != null) {
    _addPiece(mso.takenPiece, board);
    _setTile(mso.move.to, mso.takenPiece, board);
  }
  mso.movedPiece?.moveCount--;
}

/// Executes castling move by moving both king and rook to their new positions
/// Updates castling metadata and piece move counts
void _castle(ChessBoard board, MoveStackObject mso, MoveMeta meta) {
  var king = mso.movedPiece?.type == ChessPieceType.king
      ? mso.movedPiece
      : mso.takenPiece;
  var rook = mso.movedPiece?.type == ChessPieceType.rook
      ? mso.movedPiece
      : mso.takenPiece;
  _setTile(king?.tile, null, board);
  _setTile(rook?.tile, null, board);
  var kingCol = tileToCol(rook?.tile ?? 0) == 0 ? 2 : 6;
  var rookCol = tileToCol(rook?.tile ?? 0) == 0 ? 3 : 5;
  _setTile(tileToRow(king?.tile ?? 0) * 8 + kingCol, king, board);
  _setTile(tileToRow(rook?.tile ?? 0) * 8 + rookCol, rook, board);
  tileToCol(rook?.tile ?? 0) == 3
      ? meta.queenCastle = true
      : meta.kingCastle = true;
  king?.moveCount++;
  rook?.moveCount++;
  mso.castled = true;
}

/// Reverses a castling move, returning king and rook to starting positions
void _undoCastle(ChessBoard board, MoveStackObject mso) {
  var king = mso.movedPiece?.type == ChessPieceType.king
      ? mso.movedPiece
      : mso.takenPiece;
  var rook = mso.movedPiece?.type == ChessPieceType.rook
      ? mso.movedPiece
      : mso.takenPiece;
  _setTile(king?.tile, null, board);
  _setTile(rook?.tile, null, board);
  var rookCol = tileToCol(rook?.tile ?? 0) == 3 ? 0 : 7;
  _setTile(tileToRow(king?.tile ?? 0) * 8 + 4, king, board);
  _setTile(tileToRow(rook?.tile ?? 0) * 8 + rookCol, rook, board);
  king?.moveCount--;
  rook?.moveCount--;
}

/// Promotes a pawn to a higher piece type (queen, rook, bishop, knight)
/// Updates the piece type and also updates special piece lists (queens, rooks)
void _promote(ChessBoard board, MoveStackObject mso, MoveMeta meta) {
  mso.movedPiece?.type = mso.promotionType ?? ChessPieceType.promotion;
  if (mso.promotionType != ChessPieceType.promotion) {
    addPromotedPiece(board, mso);
  }
  meta.promotion = true;
  mso.promotion = true;
}

/// Adds a promoted piece to the appropriate special piece list
/// Necessary for tracking queens and rooks after promotion for move generation
void addPromotedPiece(ChessBoard board, MoveStackObject mso) {
  switch (mso.promotionType) {
    case ChessPieceType.queen:
      {
        if (mso.movedPiece != null) {
          _queensForPlayer(mso.movedPiece?.player ?? Player.player1, board)
              .add(mso.movedPiece!);
        }
      }
      break;
    case ChessPieceType.rook:
      {
        if (mso.movedPiece != null) {
          rooksForPlayer(mso.movedPiece?.player ?? Player.player1, board)
              .add(mso.movedPiece!);
        }
      }
      break;
    default:
      {}
  }
}

/// Reverts a promoted pawn back to pawn type
/// Removes the piece from queen/rook special lists if applicable
void _undoPromote(ChessBoard board, MoveStackObject mso) {
  mso.movedPiece?.type = ChessPieceType.pawn;
  switch (mso.promotionType) {
    case ChessPieceType.queen:
      {
        _queensForPlayer(mso.movedPiece?.player ?? Player.player1, board)
            .remove(mso.movedPiece);
      }
      break;
    case ChessPieceType.rook:
      {
        rooksForPlayer(mso.movedPiece?.player ?? Player.player1, board)
            .remove(mso.movedPiece);
      }
      break;
    default:
      {}
  }
}

/// Checks if a pawn move captures via en passant
/// If so, removes the captured pawn from the board
void _checkEnPassant(ChessBoard board, MoveStackObject mso, MoveMeta meta) {
  var offset = mso.movedPiece?.player == Player.player1 ? 8 : -8;
  var tile = (mso.movedPiece?.tile ?? 0) + offset;
  var takenPiece = board.tiles[tile];
  if (takenPiece != null && takenPiece == board.enPassantPiece) {
    _removePiece(takenPiece, board);
    _setTile(takenPiece.tile, null, board);
    mso.enPassant = true;
  }
}

/// Checks if a move creates ambiguity (multiple pieces of same type can move)
/// Used to determine notation requirements (column/row disambiguation)
void _checkMoveAmbiguity(Move move, MoveMeta moveMeta, ChessBoard board) {
  var piece = board.tiles[move.from];
  for (var otherPiece
      in _piecesOfTypeForPlayer(piece?.type, piece?.player, board)) {
    if (piece != otherPiece) {
      if (movesForPiece(otherPiece, board).contains(move.to)) {
        if (tileToCol(otherPiece.tile) == tileToCol(piece?.tile ?? 0)) {
          moveMeta.colIsAmbiguous = true;
        } else {
          moveMeta.rowIsAmbiguous = true;
        }
      }
    }
  }
}

/// Filters the list of known openings based on the move just played
/// Keeps only openings that match the current move sequence
void _filterPossibleOpenings(ChessBoard board, Move move) {
  board.possibleOpenings = board.possibleOpenings
      .where((opening) =>
          opening[board.moveCount] == move &&
          opening.length > board.moveCount + 1)
      .toList();
}

/// Sets a piece on a specific tile and updates the piece's tile position
void _setTile(int? tile, ChessPiece? piece, ChessBoard board) {
  if (tile != null) {
    board.tiles[tile] = piece;
  }
  if (piece != null) {
    piece.tile = tile ?? 0;
  }
}

/// Adds a piece back to the board (after undo or capture reversal)
/// Restores the piece to the appropriate player's piece list
void _addPiece(ChessPiece? piece, ChessBoard board) {
  if (piece != null) {
    piecesForPlayer(piece.player, board).add(piece);
    if (piece.type == ChessPieceType.rook) {
      rooksForPlayer(piece.player, board).add(piece);
    }
    if (piece.type == ChessPieceType.queen) {
      _queensForPlayer(piece.player, board).add(piece);
    }
  }
}

/// Removes a piece from the board (during capture)
/// Deletes the piece from the player's piece list and special lists if needed
void _removePiece(ChessPiece? piece, ChessBoard board) {
  if (piece != null) {
    piecesForPlayer(piece.player, board).remove(piece);
    if (piece.type == ChessPieceType.rook) {
      rooksForPlayer(piece.player, board).remove(piece);
    }
    if (piece.type == ChessPieceType.queen) {
      _queensForPlayer(piece.player, board).remove(piece);
    }
  }
}

/// Returns the list of all pieces for a given player
List<ChessPiece> piecesForPlayer(Player player, ChessBoard board) {
  return player == Player.player1 ? board.player1Pieces : board.player2Pieces;
}

/// Returns the king piece for a given player (quick lookup)
ChessPiece? kingForPlayer(Player player, ChessBoard board) {
  return player == Player.player1 ? board.player1King : board.player2King;
}

/// Returns the list of rooks for a given player (needed for castling)
List<ChessPiece> rooksForPlayer(Player player, ChessBoard board) {
  return player == Player.player1 ? board.player1Rooks : board.player2Rooks;
}

/// Returns the list of queens for a given player (needed for move generation)
List<ChessPiece> _queensForPlayer(Player player, ChessBoard board) {
  return player == Player.player1 ? board.player1Queens : board.player2Queens;
}

/// Returns all pieces of a specific type belonging to a player
/// Helper function for move generation and validation
List<ChessPiece> _piecesOfTypeForPlayer(
    ChessPieceType? type, Player? player, ChessBoard board) {
  List<ChessPiece> pieces = [];
  if (type != null && player != null) {
    for (var piece in piecesForPlayer(player, board)) {
      if (piece.type == type) {
        pieces.add(piece);
      }
    }
  }
  return pieces;
}

/// Checks if the "taken" piece is actually the same player (castling scenario)
bool _castled(ChessPiece? movedPiece, ChessPiece? takenPiece) {
  return takenPiece != null && takenPiece.player == movedPiece?.player;
}

/// Checks if a pawn has reached the opposite end of the board (promotion)
bool _promotion(ChessPiece? movedPiece) {
  return movedPiece?.type == ChessPieceType.pawn &&
      (tileToRow(movedPiece?.tile ?? 0) == 7 ||
          tileToRow(movedPiece?.tile ?? 0) == 0);
}

/// Checks if a pawn is eligible for en passant capture next turn
/// True if pawn just moved 2 squares from starting position
bool _canTakeEnPassant(ChessPiece? movedPiece) {
  return movedPiece?.moveCount == 1 &&
      movedPiece?.type == ChessPieceType.pawn &&
      (tileToRow(movedPiece?.tile ?? 0) == 3 ||
          tileToRow(movedPiece?.tile ?? 0) == 4);
}

/// Determines if the game is in the endgame phase
/// True if no queens remain or either player has 3 or fewer pieces
bool _inEndGame(ChessBoard board) {
  return (_queensForPlayer(Player.player1, board).isEmpty &&
          _queensForPlayer(Player.player2, board).isEmpty) ||
      piecesForPlayer(Player.player1, board).length <= 3 ||
      piecesForPlayer(Player.player2, board).length <= 3;
}