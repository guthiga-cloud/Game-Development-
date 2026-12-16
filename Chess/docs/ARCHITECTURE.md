# CHESS MASTER — Architecture Documentation

## Modular Folder Layout
- `autoloads/`
  - `settings_manager.gd` — Persists view mode, board theme, piece style, audio, animations, camera sensitivity, orientation, and gameplay aids to `user://settings.cfg`.
  - `save_manager.gd` — Persists player profile & ELO (`user://profile.json`), completed match history (`user://history.json`), and unfinished match saves (`user://saved_games.json`).
  - `audio_manager.gd` — Procedural WAV synthesizer for wooden piece taps, captures, castling, checks, promotion, victory/defeat fanfares, UI clicks, and looping ambient pad music.
  - `game_state.gd` — Holds active match parameters and handles clean scene transitions.
- `scripts/engine/`
  - `chess_types.gd` — Piece/color/status enums, board coordinate helpers, move dictionary constructor, piece values, and Unicode glyphs.
  - `chess_engine.gd` — Pure, self-contained chess rules engine (64-square board, legal move generation, fast make/unmake, castling, en passant, promotion, check/mate/stalemate, 3-fold repetition, 50-move rule, insufficient material, SAN, FEN, undo, serialization).
  - `chess_ai.gd` — Asynchronous threaded Minimax + Alpha-Beta Pruning engine with Piece-Square Tables, MVV-LVA move ordering, and quiescence search across 4 difficulty levels.
- `scripts/match/`
  - `chess_clock.gd` — Dual White/Black countdown clocks with time increments and timeout flagging.
  - `match_controller.gd` — Central match coordinator connecting `ChessEngine`, `ChessAI`, `ChessClock`, `AudioManager`, and `SaveManager` via signals.
- `scripts/visuals/`
  - `board_themes.gd` — 4 commercial board themes (`Classic Walnut`, `Emerald Tournament`, `Midnight Sapphire`, `Royal Obsidian`) and 3 piece styles (`Classic Staunton`, `Royal Crown`, `Modern Minimalist`).
  - `piece_renderer_2d.gd` — Procedural vector 2D piece renderer.
- `scripts/board2d/` & `scenes/board_2d.tscn`
  - `chess_board_2d.gd` — Interactive 2D board with tap/click + drag-and-drop, highlights, smooth move tweens, and capture effects.
- `scripts/board3d/` & `scenes/board_3d.tscn`
  - `piece_mesh_factory.gd` — Cached procedural 3D `ArrayMesh` generator for all 6 chess pieces.
  - `chess_board_3d.gd` — 3D board, PBR materials, directional lighting & shadows, mouse/touch orbit & pinch-zoom camera, raycast selection, and parabolic move animations.
- `scripts/ui/` & `scenes/`
  - `ui_theme.gd` — Commercial dark UI theme builder.
  - `main_menu.gd` / `main_menu.tscn` — Main Menu with all 8 actions + match setup modals.
  - `match_scene.gd` / `match_scene.tscn` — Responsive PC/Mobile match HUD with live 2D ↔ 3D board hot-swap.
  - `settings_panel.gd`, `history_panel.gd`, `profile_panel.gd` — Persistent modal screens.
- `tests/test_runner.gd` — Headless automated verification suite.
