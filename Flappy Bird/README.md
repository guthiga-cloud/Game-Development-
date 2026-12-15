# Flappy Bird — Complete 2D Arcade Game (Godot 4.8)

A complete, polished, playable 2D Flappy Bird-inspired arcade game built with **Godot Engine 4.8** and **GDScript**, using the **Compatibility (`gl_compatibility`)** renderer and optimized for low-spec Windows 64-bit hardware (including Intel HD Graphics 520 and 8 GB RAM).

---

## Features

- **Responsive Arcade Controls**: Flap with `SPACE`, `UP` arrow, or `Left Mouse Click`, and quick-restart after game over with `R`.
- **Smooth Bird Physics**: Fixed 60 Hz physics updates, gravity, upward flap impulse, velocity-based pitch rotation, playable boundary clamping, and a tumble death animation.
- **Fair Procedural Pipe Spawning**: Timer-driven pipe pairs with randomized vertical gaps kept within safe playable bounds, smooth difficulty scaling (speed, gap width, and spawn cadence), and automatic off-screen cleanup.
- **Scoring & Persistent Best Score**: Single-trigger score zone per pipe pair (prevents duplicate scoring), animated HUD score counter, medal tiers (Bronze / Silver / Gold / Platinum), and persistent best score saved in `user://save_data.cfg`.
- **Collision & Feedback**: Detects collisions with upper pipes, lower pipes, ground, and screen boundaries — triggering a hit sound, screen flash, subtle camera shake, death animation, and smooth Game Over transition.
- **Cartoon Artwork & Audio**: Original local sprites (blue sky with hills, animated 3-frame bird, glossy green pipes, drifting clouds, tileable scrolling ground) and synthesized retro-cartoon sound effects & looping background music. Optional audio assets fail gracefully if removed.
- **Complete UI Flow**: Start Screen (title, Play button, instructions, best score, sound toggle), Gameplay HUD (score + Get Ready prompt), and Game Over screen (final score, best score, New Best badge, medal, Restart button, Main Menu button).

---

## How to Run

1. Open **Godot Engine 4.8**.
2. Click **Import** and select `project.godot` in this folder.
3. Press **F5** (or click the **Run Project** button) to launch directly into `scenes/Main.tscn`.

---

## Controls

| Input | Action |
| :--- | :--- |
| `SPACE` | Flap / Launch from Ready |
| `UP` Arrow | Flap / Launch from Ready |
| `Left Mouse Click` | Flap / Launch from Ready |
| `R` | Restart immediately on Game Over |

---

## Project Structure

```text
Flappy Bird/
├── project.godot
├── icon.svg
├── README.md
├── scenes/
│   ├── Main.tscn          # Main entry scene (world, scrolling background, bird, spawner, UI)
│   ├── Bird.tscn          # Animated CharacterBody2D bird with circular collider
│   ├── Pipe.tscn          # Upper/lower pipe pair + single-use score zone
│   ├── MainMenu.tscn      # Start screen overlay (title, best score, Play, instructions, sound toggle)
│   └── GameOver.tscn      # Game-over overlay (final score, best score, medal, Restart, Main Menu)
├── scripts/
│   ├── main.gd            # World scrolling, input routing, collisions, camera shake
│   ├── bird.gd            # Bird physics, flapping, rotation, boundary checks, death animation
│   ├── pipe.gd            # Pipe movement, gap layout, hit & single-trigger score signals
│   ├── pipe_spawner.gd    # Timer-based pipe spawning, fair gap randomization, cleanup
│   ├── game_manager.gd    # Autoload: game states, score, difficulty curve, user:// persistence
│   ├── audio_manager.gd   # Autoload: SFX & looping BGM with graceful missing-asset fallback
│   └── ui_manager.gd      # HUD, MainMenu & GameOver coordination and smooth transitions
└── assets/
    ├── images/            # Original local cartoon PNG textures
    │   ├── bird_frame_0.png
    │   ├── bird_frame_1.png
    │   ├── bird_frame_2.png
    │   ├── pipe_body.png
    │   ├── pipe_cap.png
    │   ├── ground.png
    │   ├── cloud_1.png
    │   ├── cloud_2.png
    │   └── sky_bg.png
    ├── sounds/            # Local WAV sound effects and looping BGM
    │   ├── flap.wav
    │   ├── score.wav
    │   ├── hit.wav
    │   ├── click.wav
    │   └── bgm.wav
    └── fonts/
        └── game_font.tres # Clean bold SystemFont resource
```

---

## Performance Notes

- Uses the **GL Compatibility** renderer (`gl_compatibility`) for broad GPU support and smooth 60 FPS on Intel HD Graphics 520.
- Uses lightweight 2D sprites, tiled textures (`Sprite2D` region repeat), and automatic `queue_free()` cleanup for off-screen pipes to keep memory usage minimal.
