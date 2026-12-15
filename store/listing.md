# Google Play listing: Rakkebha

Copy these into Play Console. Limits in brackets are Google's.

## Main store listing

**App name** [30]
Rakkebha: Block Puzzle

**Short description** [80]
A relaxing 8x8 block puzzle. Drag pieces, clear lines, beat your best score.

**Full description** [4000]
Rakkebha is a calm, satisfying block puzzle for any moment you have a minute to spare.

Drag the three pieces from the tray onto the 8x8 board. Fill a whole row or column to clear it. The game ends when none of the remaining pieces fits, so plan ahead and keep the board open.

HOW TO PLAY
- Drag a piece onto the board and let go to place it.
- Complete rows and columns to clear them. Clear several lines at once for bigger scores.
- Chain clears into combos to multiply your points.
- Empty the whole board for a big bonus.
- Pieces cannot be rotated, so think before you drop.

FEATURES
- Easy one-finger play, with simple rules that are hard to master.
- Colourful glossy blocks, soft sound effects and gentle vibration, each of which can be switched off in one tap.
- Your game is saved automatically. Close the app and pick up exactly where you left off.
- Tracks your best score.
- Works fully offline. No ads, no sign-up, no account.
- Collects no personal data.

Download Rakkebha and clear the board.

## Graphics

| Item | File | Spec |
| --- | --- | --- |
| App icon | `store/icon-512.png` | 512x512, 32-bit PNG |
| Feature graphic | `store/feature-graphic.png` | 1024x500, 24-bit PNG |
| Phone screenshots | `store/screenshots/01-home.png` to `05-game-over.png` | 1080x1920, 24-bit PNG, 16:9. Upload in this order: home, mid-game, dragging a piece over a line, line-clear burst with combo, game over with new best. |

Regenerate the two graphics with `dart run tool/make_assets.dart store` and
the screenshots with `flutter test tool/store_screenshots_test.dart`.
The graphics are text-free on purpose; add a tagline in a design tool if you like.

The screenshots are rendered from the real game screens by a script, not taken
on a phone, so they have no status bar or navigation bar, and the scores and
board positions are scripted. They show only things the game really does. If
you prefer device captures, replace them with screenshots from a phone or
emulator of 1080x1920 or similar (16:9, longest side at most twice the shortest).

## App content answers

| Section | Answer |
| --- | --- |
| App or game | Game |
| Category | Puzzle |
| Free or paid | Free (cannot be changed to paid later) |
| Contains ads | No |
| Privacy policy URL | host `store/privacy-policy.md` on a public page and paste the URL |
| Data safety | Collects no data, shares no data. The app has no INTERNET permission and no analytics, ads or accounts. Best score, saved game and the sound/vibration settings stay on the device. |
| App access | All functionality available without login |
| Content rating (IARC) | Answer "No" to violence, sexual content, language, controlled substances, gambling, user interaction and location sharing. Expected: Everyone / PEGI 3. |
| Target audience | Pick the age groups yourself. Including under 13 brings the Families policy; the app has no ads or data collection, so it is compatible, but 13+ is the simpler path. |
| Government app / financial features / health | No |
| Contact email | Kamalelmagouri@gmail.com (also shown in the app's About dialog) |

## Release notes (first release)

Welcome to Rakkebha, a relaxing 8x8 block puzzle.
