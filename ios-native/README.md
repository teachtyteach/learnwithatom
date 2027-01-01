# Atom for iPhone and iPad (native app)

Real SwiftUI screens. No web page. Version 3.2 has Atom Math, Atom Reading, Honors units and Spanish.

- `Atom/*.swift`: the screens.
- `Atom/Resources/site.js`: the website's own problem makers, ranks and rewards. Made by `engine/pull.py` from `math/index.html`. Do not edit by hand.
- `Atom/Resources/shim.js` and `api.js`: let that code run with no web page, and answer the screens with plain data.
- `Atom/Resources/Art`: gear, ranks, stamps and themes as pictures.
- `Atom/AtomLive.swift`: Atom himself. It draws what `Resources/Live/core.js` works out, 60 times a second. The website runs the same core.js, so he acts the same everywhere.
- `Atom/Resources/Live`: his pieces, his colors and his gear, standing up. `live.json` says where each one goes.
- `Atom/Resources/read.js` and `api_read.js`: the same for Atom Reading. Made by `engine/pull_read.py` from `read/index.html`.
- `Atom/Resources/article.js`: finds the article on a web page. `Article.swift` shows topics and gets pages.
- `engine/contract.js`: checks that every answer has all the parts the screens need. Run it after any change to api.js (`node contract.js <repo folder>`).
- `engine/rbot.js`: reads a whole book and opens every Reading screen.
- `engine/bot.js`: plays every mode with Node to check nothing breaks (`cd engine`, copy site.js next to it, `node bot.js`).

After changing problems on the website: `python3 engine/pull.py <repo folder> Atom/Resources/site.js`, `python3 engine/pull_read.py <repo folder> engine/api_read.js Atom/Resources/read.js`, then a new build.

Upload: open `Atom.xcodeproj`, pick your Team, raise the Build number, Product > Archive > Distribute App.
Everything a student earns is in one file on the device. Only two things use the internet: Find free books, and Topics and articles. They send the words searched and the page or book picked.
