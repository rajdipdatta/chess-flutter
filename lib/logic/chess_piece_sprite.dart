import 'package:en_passant/model/app_model.dart';
import 'package:en_passant/views/components/main_menu_view/game_options/side_picker.dart';
import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flame/sprite.dart';

import 'chess_piece.dart';
import 'shared_functions.dart';

/// Manages the visual representation and animation of a chess piece
/// Handles sprite rendering, positioning, and sound effects for piece moves
class ChessPieceSprite {
  ChessPieceType? type;
  String? pieceTheme;
  int? tile;
  Sprite? sprite;
  double? spriteX;
  double? spriteY;
  double offsetX = 0;
  double offsetY = 0;

  /// Constructor initializes sprite for a given chess piece
  /// Loads the appropriate image based on piece type and theme
  ChessPieceSprite(ChessPiece piece, String pieceTheme) {
    this.tile = piece.tile;
    this.type = piece.type;
    this.pieceTheme = pieceTheme;
    initSprite(piece);
  }

  /// Updates sprite position and animation each frame
  /// Animates piece movement from source to destination tile
  /// Handles piece type changes (e.g., pawn promotion) by reloading sprite
  /// Plays movement sound when piece reaches destination
  void update(double tileSize, AppModel appModel, ChessPiece piece) {
    if (piece.type != this.type) {
      this.type = piece.type;
      initSprite(piece);
    }
    if (piece.tile != this.tile) {
      this.tile = piece.tile;
      offsetX = 0;
      offsetY = 0;
    }
    var destX = getXFromTile(tile ?? 0, tileSize, appModel);
    var destY = getYFromTile(tile ?? 0, tileSize, appModel);
    if ((destX - (spriteX ?? 0)).abs() <= 0.1) {
      spriteX = destX;
      offsetX = 0;
    } else {
      if (offsetX == 0) {
        offsetX = (destX - (spriteX ?? 0)) / 10;
      }
      if (spriteX != null) {
        spriteX = (spriteX ?? 0) + offsetX;
      }
      playSound(destX, destY, appModel);
    }
    if ((destY - (spriteY ?? 0)).abs() <= 0.1) {
      spriteY = destY;
      offsetY = 0;
    } else {
      if (offsetY == 0) {
        offsetY += (destY - (spriteY ?? 0)) / 10;
      }
      if (spriteX != null) {
        spriteY = (spriteY ?? 0) + offsetY;
      }
      playSound(destX, destY, appModel);
    }
  }

  /// Plays a sound effect when a piece finishes moving to its destination
  /// Only plays if sound is enabled in app settings
  void playSound(double destX, double destY, AppModel appModel) async {
    if ((destX - (spriteX ?? 0)).abs() <= 0.1 &&
        (destY - (spriteY ?? 0)).abs() <= 0.1) {
      if (appModel.soundEnabled) {
        FlameAudio.play('piece_moved.mp3');
      }
    }
  }

  /// Loads the sprite image for the piece from assets
  /// Handles promotion by loading pawn sprite if piece type is promotion
  /// Selects image based on piece color (white or black)
  void initSprite(ChessPiece piece) async {
    String color = piece.player == Player.player1 ? 'white' : 'black';
    String pieceName = pieceTypeToString(piece.type);
    if (piece.type == ChessPieceType.promotion) {
      pieceName = 'pawn';
    }
    sprite = Sprite(await Flame.images.load(
        'pieces/${formatPieceTheme(pieceTheme ?? "")}/${pieceName}_$color.png'));
  }

  /// Sets the initial sprite position to match the piece's tile
  /// Called at game start to position all pieces correctly
  void initSpritePosition(double tileSize, AppModel appModel) {
    spriteX = getXFromTile(tile ?? 0, tileSize, appModel);
    spriteY = getYFromTile(tile ?? 0, tileSize, appModel);
  }
}
