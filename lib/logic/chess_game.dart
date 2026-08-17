import 'package:async/async.dart';
import 'dart:math';
import 'package:en_passant/logic/chess_piece_sprite.dart';
import 'package:en_passant/logic/move_calculation/ai_move_calculation.dart';
import 'package:en_passant/logic/move_calculation/move_calculation.dart';
import 'package:en_passant/logic/move_calculation/move_classes/move_meta.dart';
import 'package:en_passant/logic/shared_functions.dart';
import 'package:en_passant/model/app_model.dart';
import 'package:en_passant/views/components/main_menu_view/game_options/side_picker.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flame/components.dart';

import 'chess_board.dart';
import 'chess_piece.dart';
import 'move_calculation/move_classes/move.dart';

class ChessGame extends FlameGame with TapCallbacks {
  double? width;
  double? height; // new
  double? tileSize;
  AppModel appModel;
  BuildContext context;
  ChessBoard board = ChessBoard();
  Map<ChessPiece, ChessPieceSprite> spriteMap = Map();

  CancelableOperation? aiOperation;
  List<int> validMoves = [];
  ChessPiece? selectedPiece;
  int? checkHintTile;
  Move? latestMove;
  double currentRotation = 0;
  double targetRotation = 0;
  double startRotation = 0;
  double animationProgress = 1.0;
  final double animationDuration = 0.6;
  late final CameraComponent cameraComponent;

  /// Sets the background color of the chess game
  /// Returns a teal/green color for the game canvas
  @override
  Color backgroundColor() => const Color(0x0054a286);

  /// Constructor initializes the chess game with app settings and context
  /// Sets up board dimensions, creates sprite representations for all pieces,
  /// and triggers AI first move if AI is playing
  ChessGame(this.appModel, this.context) {
    
    width = MediaQuery.of(context).size.width - 72; //68
    //height = MediaQuery.of(context).size.width - 68; // new
    
    //width = 295;
    //height = 295;
    
    tileSize = (width ?? 0) / 8;
    for (var piece in board.player1Pieces + board.player2Pieces) {
      spriteMap[piece] = ChessPieceSprite(piece, appModel.pieceTheme);
    }
    _initSpritePositions();
    if (appModel.isAIsTurn) {
      _aiMove();
    }
  }

/*
  @override
  Future<void> onLoad() async {
    final Vector2 gameSize = Vector2(300, 300);

    // 1️⃣ Create world
    world = World();
    add(world);

    // 2️⃣ Create camera and ATTACH WORLD
    cameraComponent = CameraComponent(
      world: world,
      viewport: FixedResolutionViewport(
        resolution: gameSize,
      ),
    );
    add(cameraComponent);

    // 🔴 CENTER THE CAMERA (THIS IS THE MISSING STEP)
    cameraComponent.viewfinder.position = gameSize / 2;
    cameraComponent.viewfinder.anchor = Anchor.center;

    // 3️⃣ Add a visible test component to the WORLD
    world.add(
      RectangleComponent(
        size: Vector2(20, 20),
        paint: Paint()..color = const Color(0xFFFF0000),
        position: gameSize / 2,
        anchor: Anchor.center,
      ),
    );
    
  }

  @override
  void onMount() {
    super.onMount();

    // 🔴 canvasSize IS VALID HERE
    final Vector2 size = canvasSize;

    cameraComponent.viewport = FixedResolutionViewport(
      resolution: size,
    );

    cameraComponent.viewfinder
      ..position = size / 2
      ..anchor = Anchor.center;

    // Center test square once
    for (final c in world.children.whereType<PositionComponent>()) {
      c.position = size / 2;
    }
  }
*/

  /// Handles tap/touch input on the chess board
  /// Allows player to select pieces and move them to valid destinations
  /// Only active when the game is not over and it's the player's turn
  void onTapDown(TapDownEvent event) {
    if (appModel.gameOver || !(appModel.isAIsTurn)) {
      var tile = _vector2ToTile(event.localPosition);
      var touchedPiece = board.tiles[tile];
      if (touchedPiece == selectedPiece) {
        validMoves = [];
        selectedPiece = null;
      } else {
        if (selectedPiece != null &&
            touchedPiece != null &&
            touchedPiece.player == selectedPiece?.player) {
          if (validMoves.contains(tile)) {
            _movePiece(tile);
          } else {
            validMoves = [];
            _selectPiece(touchedPiece);
          }
        } else if (selectedPiece == null) {
          _selectPiece(touchedPiece);
        } else {
          _movePiece(tile);
        }
      }
    }
  }

  /// Renders all visual elements of the chess game to the canvas
  /// Draws the board, pieces, and optional hints (moves, check, selected piece, latest move)
  @override
  void render(Canvas canvas) {
    super.render(canvas);

    _drawBoard(canvas);
    if (appModel.showHints) {
      _drawCheckHint(canvas);
      _drawLatestMove(canvas);
    }
    _drawSelectedPieceHint(canvas);
    _drawPieces(canvas);
    if (appModel.showHints) {
      _drawMoveHints(canvas);
    }
  }

  /// Updates game state each frame
  /// Handles board rotation animation based on player turn and settings,
  /// and updates all piece sprite positions and animation states
  @override
  void update(double t) {
    super.update(t);

    double newTargetRotation = 0;
    if (appModel.enableRotation &&
        ((appModel.playingWithAI && appModel.playerSide == Player.player2) ||
            (!appModel.playingWithAI && appModel.turn == Player.player2))) {
      newTargetRotation = pi;
    } else {
      newTargetRotation = 0;
    }

    if (newTargetRotation != targetRotation) {
      targetRotation = newTargetRotation;
      startRotation = currentRotation;
      animationProgress = 0;
    }

    if (animationProgress < 1.0) {
      animationProgress += t / animationDuration;
      if (animationProgress > 1.0) animationProgress = 1.0;

      // Parametric easeInOutCubic equivalent to match Curves.easeInOut roughly
      // t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2
      double curviness = animationProgress < 0.5
          ? 4 * animationProgress * animationProgress * animationProgress
          : 1 - pow(-2 * animationProgress + 2, 3) / 2;

      currentRotation =
          startRotation + (targetRotation - startRotation) * curviness;
    } else {
      currentRotation = targetRotation;
    }

    for (var piece in board.player1Pieces + board.player2Pieces) {
      spriteMap[piece]?.update(tileSize ?? 0, appModel, piece);
    }
  }

  /// Initializes sprite positions for all pieces on the board
  /// Sets each piece sprite to its corresponding tile position at game start
  void _initSpritePositions() {
    for (var piece in board.player1Pieces + board.player2Pieces) {
      spriteMap[piece]?.initSpritePosition(tileSize ?? 0, appModel);
    }
  }

  /// Selects a chess piece and calculates all valid moves for it
  /// Only allows selection of pieces belonging to the current player
  /// Deselects piece if it has no valid moves
  void _selectPiece(ChessPiece? piece) {
    if (piece != null) {
      if (piece.player == appModel.turn) {
        selectedPiece = piece;
        if (selectedPiece != null) {
          validMoves = movesForPiece(piece, board);
        }
        if (validMoves.isEmpty) {
          selectedPiece = null;
        }
      }
    }
  }

  /// Moves the selected piece to the target tile if valid
  /// Executes the move on the board, checks for promotion, and completes move logic
  void _movePiece(int tile) {
    if (validMoves.contains(tile)) {
      validMoves = [];
      var meta =
          push(Move(selectedPiece?.tile ?? 0, tile), board, getMeta: true);
      if (meta.promotion) {
        appModel.requestPromotion();
      }
      _moveCompletion(meta, changeTurn: !meta.promotion);
    }
  }

  /// Calculates and executes the AI's move
  /// Runs AI move calculation asynchronously with a short delay for UX
  /// Handles AI promotion and completes the move with appropriate turn changes
  void _aiMove() async {
    await Future.delayed(Duration(milliseconds: 500));
    var args = Map();
    args['aiPlayer'] = appModel.aiTurn;
    args['aiDifficulty'] = appModel.aiDifficulty;
    args['board'] = board;
    aiOperation = CancelableOperation.fromFuture(
      compute(calculateAIMove, args),
    );
    aiOperation?.value.then((move) {
      if (move == null || appModel.gameOver) {
        appModel.endGame();
      } else {
        validMoves = [];
        var meta = push(move, board, getMeta: true);
        _moveCompletion(meta, changeTurn: !meta.promotion);
        if (meta.promotion) {
          promote(move.promotionType);
        }
      }
    });
  }

  /// Cancels the ongoing AI move calculation
  /// Used when returning to menu or undoing moves during AI thinking
  void cancelAIMove() {
    aiOperation?.cancel();
  }

  /// Undoes the last move made
  /// Restores the previous board state and updates game metadata
  void undoMove() {
    board.redoStack.add(pop(board));
    if (appModel.moveMetaList.length > 1) {
      var meta = appModel.moveMetaList[appModel.moveMetaList.length - 2];
      _moveCompletion(meta, clearRedo: false, undoing: true);
    } else {
      _undoOpeningMove();
      appModel.changeTurn();
    }
  }

  /// Undoes the last two moves (both players)
  /// Useful for undoing entire rounds in multiplayer games
  void undoTwoMoves() {
    board.redoStack.add(pop(board));
    board.redoStack.add(pop(board));
    appModel.popMoveMeta();
    if (appModel.moveMetaList.length > 1) {
      _moveCompletion(appModel.moveMetaList[appModel.moveMetaList.length - 2],
          clearRedo: false, undoing: true, changeTurn: false);
    } else {
      _undoOpeningMove();
    }
  }

  /// Resets game state when undoing the opening move
  /// Clears selections, hints, and move history metadata
  void _undoOpeningMove() {
    selectedPiece = null;
    validMoves = [];
    latestMove = null;
    checkHintTile = null;
    appModel.popMoveMeta();
  }

  /// Redoes the last undone move
  /// Restores board state after an undo action
  void redoMove() {
    _moveCompletion(pushMSO(board.redoStack.removeLast(), board),
        clearRedo: false);
  }

  /// Redoes the last two undone moves
  /// Restores an entire round of play after undoing two moves
  void redoTwoMoves() {
    _moveCompletion(pushMSO(board.redoStack.removeLast(), board),
        clearRedo: false, updateMetaList: true);
    _moveCompletion(pushMSO(board.redoStack.removeLast(), board),
        clearRedo: false, updateMetaList: true);
  }

  /// Promotes a pawn to the selected piece type
  /// Updates the moved piece type and completes the promotion move
  void promote(ChessPieceType type) {
    board.moveStack.last.movedPiece?.type = type;
    board.moveStack.last.promotionType = type;
    addPromotedPiece(board, board.moveStack.last);
    appModel.moveMetaList.last.promotionType = type;
    _moveCompletion(appModel.moveMetaList.last, updateMetaList: false);
  }

  /// Completes a move by checking game state and updating UI
  /// Detects check/checkmate/stalemate, updates turn, and triggers AI if needed
  /// Handles undo/redo operations and pawn promotion metadata
  void _moveCompletion(
    MoveMeta meta, {
    bool clearRedo = true,
    bool undoing = false,
    bool changeTurn = true,
    bool updateMetaList = true,
  }) async {
    if (clearRedo) {
      board.redoStack = [];
    }
    validMoves = [];
    latestMove = meta.move;
    checkHintTile = null;
    var oppositeTurn = oppositePlayer(appModel.turn);
    if (kingInCheck(oppositeTurn, board)) {
      meta.isCheck = true;
      checkHintTile = kingForPlayer(oppositeTurn, board)?.tile;
    }
    if (kingInCheckmate(oppositeTurn, board)) {
      if (!meta.isCheck) {
        appModel.stalemate = true;
        meta.isStalemate = true;
      }
      meta.isCheck = false;
      meta.isCheckmate = true;
      appModel.endGame();
    }
    if (undoing) {
      appModel.popMoveMeta();
      appModel.undoEndGame();
    } else if (updateMetaList) {
      appModel.pushMoveMeta(meta);
    }
    if (changeTurn) {
      await Future.delayed(Duration(milliseconds: 300));
      appModel.changeTurn();
    }
    selectedPiece = null;
    if (appModel.isAIsTurn && clearRedo && changeTurn) {
      _aiMove();
    }
  }

  /// Converts a 2D screen position to a tile index (0-63)
  /// Used to determine which board square was touched
  int _vector2ToTile(Vector2 vector2) {
    return (vector2.y / (tileSize ?? 0)).floor() * 8 +
        (vector2.x / (tileSize ?? 0)).floor();
  }

  /// Draws the chess board with alternating light and dark tiles
  /// Uses the theme colors from app settings
  void _drawBoard(Canvas canvas) {
    for (int tileNo = 0; tileNo < 64; tileNo++) {
      canvas.drawRect(
        Rect.fromLTWH(
          (tileNo % 8) * (tileSize ?? 0),
          (tileNo / 8).floor() * (tileSize ?? 0),
          (tileSize ?? 0),
          (tileSize ?? 0),
        ),
        Paint()
          ..color = (tileNo + (tileNo / 8).floor()) % 2 == 0
              ? appModel.theme.lightTile
              : appModel.theme.darkTile,
      );
    }
  }

  /// Renders all chess pieces on the board with rotation animation
  /// Applies board rotation transformation to pieces based on player turn
  void _drawPieces(Canvas canvas) {
    for (var piece in board.player1Pieces + board.player2Pieces) {
      double x = (spriteMap[piece]?.spriteX ?? 0) + 5;
      double y = (spriteMap[piece]?.spriteY ?? 0) + 5;
      double size = (tileSize ?? 0) - 10;

      canvas.save();
      // Rotate piece around its center
      canvas.translate(x + size / 2, y + size / 2);
      canvas.rotate(-currentRotation);
      canvas.translate(-(x + size / 2), -(y + size / 2));

      spriteMap[piece]?.sprite?.render(
            canvas,
            size: Vector2(size, size),
            position: Vector2(x, y),
          );
      canvas.restore();
    }
  }

  /// Draws circles on all valid move destinations for the selected piece
  /// Helps players see where they can move their piece
  void _drawMoveHints(Canvas canvas) {
    for (var tile in validMoves) {
      canvas.drawCircle(
        Offset(
          getXFromTile(tile, (tileSize ?? 0), appModel) + ((tileSize ?? 0) / 2),
          getYFromTile(tile, (tileSize ?? 0), appModel) + ((tileSize ?? 0) / 2),
        ),
        (tileSize ?? 0) / 5,
        Paint()..color = appModel.theme.moveHint,
      );
    }
  }

  /// Highlights the squares of the last move played
  /// Shows both source and destination tiles with a distinctive color
  void _drawLatestMove(Canvas canvas) {
    if (latestMove != null) {
      canvas.drawRect(
        Rect.fromLTWH(
          getXFromTile(latestMove!.from, tileSize ?? 0, appModel),
          getYFromTile(latestMove!.from, tileSize ?? 0, appModel),
          tileSize ?? 0,
          tileSize ?? 0,
        ),
        Paint()..color = appModel.theme.latestMove,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          getXFromTile(latestMove!.to, tileSize ?? 0, appModel),
          getYFromTile(latestMove!.to, tileSize ?? 0, appModel),
          tileSize ?? 0,
          tileSize ?? 0,
        ),
        Paint()..color = appModel.theme.latestMove,
      );
    }
  }

  /// Highlights the tile of a king in check
  /// Alerts the player that their king is under attack
  void _drawCheckHint(Canvas canvas) {
    if (checkHintTile != null) {
      canvas.drawRect(
        Rect.fromLTWH(
          getXFromTile(checkHintTile!, tileSize ?? 0, appModel),
          getYFromTile(checkHintTile!, tileSize ?? 0, appModel),
          tileSize ?? 0,
          tileSize ?? 0,
        ),
        Paint()..color = appModel.theme.checkHint,
      );
    }
  }

  /// Highlights the currently selected piece's tile
  /// Visually indicates which piece the player is about to move
  void _drawSelectedPieceHint(Canvas canvas) {
    if (selectedPiece != null) {
      canvas.drawRect(
        Rect.fromLTWH(
          getXFromTile(selectedPiece!.tile, tileSize ?? 0, appModel),
          getYFromTile(selectedPiece!.tile, tileSize ?? 0, appModel),
          tileSize ?? 0,
          tileSize ?? 0,
        ),
        Paint()..color = appModel.theme.moveHint,
      );
    }
  }
}
