# Kill the Frog

A colourful, fast-paced 2D arcade game built with **Godot Engine 4.8** and **GDScript** using the lightweight **Compatibility (`gl_compatibility`)** renderer.

---

## How the Game Works

Frogs pop up randomly across a sunny grass meadow. Your goal is to click or tap each frog before it escapes while avoiding empty grass!

### Gameplay Rules
- **Hit a frog:** `+10 points` with a cartoon squish animation, starburst effect, floating `+10` indicator, and hit sound.
- **Frog escapes:** `-1 life` when a frog's timer runs out before you click it.
- **Click empty grass:** `-1 life` if you miss and click an empty area of the playfield (clicking the top HUD bar does not penalize you).
- **Starting Lives:** `3` hearts.
- **Round Duration:** `30` seconds countdown.
- **Game Over:** The round ends when either all `3` lives are lost or the `30`-second timer reaches `0`.
- **Dynamic Pacing:** Spawn speed and frog lifetime gradually tighten as the 30-second round progresses.
- **Play Again:** Clicking **PLAY AGAIN** cleanly resets the score, lives, countdown timer, and playfield while keeping track of your session's Best Score.

---

## Controls

| Action | Input |
| --- | --- |
| Hit Frog | Left Mouse Click / Tap |
| Start / Restart Game | Click **START GAME** / **PLAY AGAIN** |

---

## Features

- **100% Manual Arcade Gameplay** — Pure player skill with responsive mouse and touch input.
- **Smooth Animations** — Godot `Tween` animations for frog pop-in, subtle idle bounce, hit squish + starburst, escape fade, and HUD pulse feedback.
- **Polished Cartoon UI** — Start screen with instructions, rounded score/timer/lives HUD panels, and Game Over summary screen.
- **Crash-Safe Audio** — Looping background music, frog hit, button click, miss, and game-over sounds loaded safely via `ResourceLoader.exists()` so missing audio files never crash the game.
- **Performance Optimized** — Uses Godot's `gl_compatibility` renderer, VSync, low-overhead 2D nodes, and automatic cleanup (`queue_free()`) for smooth performance on integrated graphics (e.g., Intel HD Graphics 520, 8 GB RAM).

---

## Project Structure

```text
Frog Game/
├── project.godot          # Godot 4.8 project configuration (GL Compatibility)
├── README.md              # Project documentation
├── .gitignore             # Git ignore rules for Godot 4
├── scenes/
│   ├── Main.tscn          # Main game scene, HUD, Start & Game Over overlays, Audio
│   └── Frog.tscn          # Frog Area2D scene with sprite, starburst, collision & timer
├── scripts/
│   ├── main.gd            # Game loop, spawning, scoring, input, HUD & safe audio
│   └── frog.gd            # Frog lifecycle, signals (hit/escaped), and Tween animations
└── assets/
    ├── images/            # Original cartoon PNG sprites, hearts, starburst & meadow background
    └── sounds/            # WAV background music and arcade sound effects
```

---

## Requirements

- **Godot Engine 4.8** (Standard GDScript version)
- **OS:** Windows PC (also compatible with Linux/macOS running Godot 4.8)
- **Renderer:** GL Compatibility (`gl_compatibility`)

---

## How to Run

### Option 1: Open in Godot Editor (Recommended)
1. Download and install **Godot Engine 4.8** from [godotengine.org](https://godotengine.org/).
2. Launch Godot and click **Import**.
3. Select the `project.godot` file inside this repository folder and click **Import & Edit**.
4. Press **F5** (or click the **Play** button in the top-right corner) to play.

### Option 2: Run from Command Line (Windows PowerShell)
```powershell
& "path\to\godot.exe" --path "path\to\Frog Game"
```

---

## Pushing to GitHub

From inside the `Frog Game` folder:

```bash
git init
git add .
git commit -m "Initial commit: Kill the Frog Godot 4.8 game"
git branch -M main
git remote add origin https://github.com/<your-username>/<your-repo>.git
git push -u origin main
```
