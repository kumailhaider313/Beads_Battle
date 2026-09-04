# 🎮 Beads Battle (12 Beads / Baro Guti)

**Beads Battle** is a modern, digital adaptation of the traditional board game known as **Baro Guti** (12 Beads). Built with Flutter, it features a polished wood-themed UI, smooth sliding animations, a challenging AI mode, and immersive sound effects.

Developed by **Kumails Computer**.

---

## ✨ Features

- **🏆 Dynamic Gameplay**: Full support for traditional rules, including single jumps and chain captures (multi-kills).
- **🤖 Smart AI Mode**: Play against a strategic computer opponent that prioritizes aggressive captures and board control.
- **🎨 Responsive UI**: Optimized for both mobile and desktop with a fixed-height startup screen and a beautiful game board.
- **🎥 Smooth Animations**: Pieces physically slide across the board, providing a professional and premium feel.
- **🔊 Immersive Audio**: Unique sound effects for bead selection, movement, captures, button clicks, and victories.
- **🧩 Custom Branding**: Includes a startup screen with a custom logo and player name entry.

---

## 🕹️ How to Play

The objective of the game is to capture all 12 of your opponent's beads.

1.  **Setup**: Each player starts with 12 beads (Red vs. Blue) positioned on their half of the board.
2.  **Movement**: 
    - Tokens can move to any adjacent empty intersection along the marked lines.
    - **Diagonal moves** are only allowed from intersections with diagonal line markings.
3.  **Capturing**:
    - Jump over an opponent's bead into an empty spot directly behind it.
    - Multiple captures (jumps) can be made in a single turn if a path exists.
4.  **Winning**: The first player to capture all 12 of the opponent's beads wins the battle!

---

## 🛠️ Tech Stack

- **Framework**: [Flutter](https://flutter.dev/)
- **Language**: [Dart](https://dart.dev/)
- **Audio**: [audioplayers](https://pub.dev/packages/audioplayers)
- **Icons**: [flutter_launcher_icons](https://pub.dev/packages/flutter_launcher_icons)

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) installed on your machine.
- An Android/iOS device or emulator.

### Installation
1.  **Clone the repository**:
    ```bash
    git clone https://github.com/kumailhaider313/Beads_Battle.git
    cd Beads_Battle
    ```
2.  **Fetch dependencies**:
    ```bash
    flutter pub get
    ```
3.  **Run the app**:
    ```bash
    flutter run
    ```

---

## 📁 Project Structure

- `lib/main.dart`: App entry point and theme configuration.
- `lib/startup_page.dart`: Name entry, computer mode toggle, and branding.
- `lib/game_page.dart`: Core game engine, AI logic, and interaction layer.
- `lib/models.dart`: Data structures for Players, Points, and Beads.
- `lib/board_painter.dart`: Custom board drawing logic.
- `assets/`: Contains the game logo and sound files.

---

## 🛡️ Attribution
Developed with ❤️ by **Kumails Computer**.
