# CHESS MASTER — Complete Godot 4.8 2D & 3D Chess Game

*Develop by guthig-dev*

A complete, offline-playable commercial-style **2D & 3D Chess** game built with **Godot 4.8** and **GDScript**, ready for **Windows PC** and **Android**.

## Completed Phases

- [x] **Phase 1**: Project setup, modular architecture, autoloads (`SettingsManager`, `SaveManager`, `AudioManager`, `GameState`), dark commercial UI theme, Main Menu with all 8 functional buttons, Settings, Game History, and Player Profile panels.
- [x] **Phase 2**: Complete Chess Engine (`ChessTypes`, `ChessEngine`) implementing all 6 pieces, legal move validation, pin/check enforcement, castling, en passant, pawn promotion, checkmate, stalemate, threefold repetition, fifty-move rule, insufficient material draws, FEN, SAN, and undo.
- [x] **Phase 3**: Complete 2D Chess Gameplay (`ChessBoard2D`, `PieceRenderer2D`, `MatchScene`, `MatchController`) with click/touch & drag controls, legal move dots/capture rings, last move highlight, pulsing check warning, smooth move tweens, and capture effects.
- [x] **Phase 4**: Threaded Non-Blocking Chess AI (`ChessAI`: Minimax + Alpha-Beta Pruning + Piece-Square Tables + MVV-LVA + Quiescence across Beginner, Easy, Medium, Hard) & Local Two-Player mode with draw offers, resignation, undo, optional board auto-rotation, and rematch.
- [x] **Phase 5**: Interactive 3D Chess Environment (`PieceMeshFactory`, `ChessBoard3D`) with procedurally sculpted 3D chess pieces, PBR materials matching board themes, lighting & shadows, smooth orbit & zoom camera (mouse & multi-touch pinch/drag), parabolic move animations, and live mid-match 2D ↔ 3D switching sharing the exact same `ChessEngine`.
- [x] **Phase 6**: Chess Clocks (`1/3/5/10/15 min` & `Unlimited` with increments), persistent Settings (`user://settings.cfg`), Player Profile & ELO tracking (`user://profile.json`), Completed Match Archive (`user://history.json`), and Save/Resume Unfinished Matches (`user://saved_games.json`).
- [x] **Phase 7**: Responsive portrait & landscape layouts for Windows & Android, touch/mouse parity, Mobile renderer + ETC2/ASTC texture compression, and `export_presets.cfg` configured for **Windows Desktop** and **Android**.
- [x] **Phase 8**: Automated headless Godot test suite (`tests/test_runner.gd`) verifying all scenes, scripts, chess rules, AI difficulties, 3D meshes, clocks, save/resume, and export presets.

## How to Play / Run
1. Open `project.godot` in **Godot 4.8+** and press **F5**.
2. Or launch directly from PowerShell:
   ```powershell
   godot.exe --path .
   ```
3. Run the automated verification suite:
   ```powershell
   godot.exe --headless --path . --script res://tests/test_runner.gd
   ```

## Exporting for Windows & Android
`export_presets.cfg` includes ready-to-use **Windows Desktop** (`builds/windows/ChessMaster.exe`) and **Android** (`builds/android/ChessMaster.apk`) presets. Open **Project → Export...** in Godot (with Godot 4.8 export templates installed) to build binaries.
