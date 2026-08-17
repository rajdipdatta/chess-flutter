import 'package:en_passant/logic/chess_piece.dart';
import 'package:en_passant/model/app_model.dart';
import 'package:en_passant/views/components/main_menu_view/game_options/side_picker.dart';

/// Converts a tile index (0-63) to its row number (0-7)
/// Row 0 is top, row 7 is bottom
int tileToRow(int tile) {
  return (tile / 8).floor();
}

/// Converts a tile index (0-63) to its column number (0-7)
/// Column 0 is left, column 7 is right
int tileToCol(int tile) {
  return tile % 8;
}

/// Converts a tile index to its X screen coordinate
/// Calculates position based on column and tile size
double getXFromTile(int tile, double tileSize, AppModel appModel) {
  return tileToCol(tile) * tileSize;
}

/// Converts a tile index to its Y screen coordinate
/// Calculates position based on row and tile size
double getYFromTile(int tile, double tileSize, AppModel appModel) {
  return tileToRow(tile) * tileSize;
}

/// Returns the opponent of the given player
Player oppositePlayer(Player player) {
  return player == Player.player1 ? Player.player2 : Player.player1;
}

/// Formats a piece theme name for file path lookup
/// Converts to lowercase and removes spaces (e.g., 'Chess Pieces' -> 'chesspieces')
String formatPieceTheme(String themeString) {
  return themeString.toLowerCase().replaceAll(' ', '');
}

/// Converts a ChessPieceType enum to its string representation
/// Extracts the name without the enum prefix (e.g., 'pawn' from 'ChessPieceType.pawn')
String pieceTypeToString(ChessPieceType type) {
  return type.toString().substring(type.toString().indexOf('.') + 1);
}
