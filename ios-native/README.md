# Atom for iPhone and iPad (native app)

Real SwiftUI screens. No web page. Version 2.1 has Atom Math and Atom Reading.

- `Atom/*.swift`: the screens.
- `Atom/Resources/site.js`: the website's own problem makers, ranks and rewards. Made by `engine/pull.py` from `math/index.html`. Do not edit by hand.
- `Atom/Resources/shim.js` and `api.js`: let that code run with no web page, and answer the screens with plain data.
- `Atom/Resources/Art`: gear, ranks, stamps and themes as pictures.
- `Atom/Resources/Takeoff`: the loading screen, played by `Takeoff.swift` while the problem makers load.
- `Atom/Resources/read.js` and `api_read.js`: the same for Atom Reading. Made by `engine/pull_read.py` from `read/index.html`.
- `engine/rbot.js`: reads a whole book and opens every Reading screen.
- `engine/bot.js`: plays every mode with Node to check nothing breaks (`cd engine`, copy site.js next to it, `node bot.js`).

After changing problems on the website: `python3 engine/pull.py <repo folder> Atom/Resources/site.js`, `python3 engine/pull_read.py <repo folder> engine/api_read.js Atom/Resources/read.js`, then a new build.

Upload: open `Atom.xcodeproj`, pick your Team, raise the Build number, Product > Archive > Distribute App.
Everything a student earns is in one file on the device. Nothing is sent anywhere.
