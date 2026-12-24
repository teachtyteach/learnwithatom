# Atom for iPhone and iPad

One app: the home page, Atom Reading and Atom Math. It opens learnwithatom.org full screen, so site updates show up by themselves.
Needs a new TestFlight build only when something in this folder changes.

1. Open `Atom.xcodeproj` in Xcode.
2. Atom target > Signing & Capabilities > pick your Team.
3. Raise the Build number for every upload.
4. Product > Archive > Distribute App > TestFlight.

Bundle ID: com.teachtyteach.atom
