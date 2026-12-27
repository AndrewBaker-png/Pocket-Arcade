# Pocket Arcade

Three portrait games for iPhone, built with SwiftUI and Canvas. Scores are saved locally for each game.

## Games

- **Snake** — Swipe on the board or use the arrows to start and turn. Eat berries for 10 points each. Every five berries increase your speed until you reach the limit. Avoid the walls and your body. Fill the board to win. The gear sets starting speed and haptics.
- **Prism Drop** — Drag with your left thumb to move, swipe sideways with your right thumb to rotate, and swipe down to drop. Complete rows or connect five gems of one color. Chain clears for bonus points.
- **Orbit Rush** — Drag to steer your ship. Cannons fire automatically. Catch green stars for triple shots and survive successive waves.

## Run locally

Open `Pocket.xcodeproj` in Xcode and run the **Pocket** scheme on an iPhone simulator with iOS 17 or newer. For a physical device, select your development team and a unique bundle identifier in Signing & Capabilities.

Run `Tests/run.sh` on macOS with Xcode installed to check the game rules and input handling.
