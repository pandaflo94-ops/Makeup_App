# Lexi's Princess Vanity

A pretend princess makeup table for iPad, iPhone and the web. The mirror is the front
camera, and the makeup sticks to Lexi's face and moves with her, like a
camera filter.

## Web version

`index.html` is the whole web version. It runs in Chrome, Edge and Safari, using
MediaPipe face tracking in the browser. Open the GitHub Pages link (or the file
itself in Chrome on a computer), tap **Turn on the magic mirror** and allow the camera.
The camera only works from an https link or a file on your own computer.

## What's in it

- **Crown mirror** with glowing bulbs. It shows the live front camera.
- **Lipsticks**: Bubblegum, Rose, Cherry, Coral, Grape, Sparkle (Sparkle twinkles).
- **Eyeshadow palette** with 10 colors (some have shimmer).
- **Blush**: Rosy and Peachy.
- **Brush cup**: lip wand, fluffy blush brush, eyeshadow brush, glitter brush.
- **Sparkle drawer**: crown, stars and hearts stickers that sit on her face.
- **Wash face** clears everything with soap bubbles.
- **Take a photo** saves a framed "Princess Lexi" picture into **My photos**
  inside the app.
- If there's no camera (or it isn't allowed), a cartoon princess face shows
  in the mirror instead, and the makeup goes on her.

Face tracking uses Apple's Vision face landmarks, so it works on any iPad or
iPhone with a front camera, not only ones with Face ID.

## How to put it on the iPad (no Mac needed)

The app is a **Swift Playgrounds** project (the folder `ios/PrincessVanity.swiftpm`).
Swift Playgrounds is a free Apple app that can open and run it right on the iPad.

1. On the iPad, install **Swift Playgrounds** from the App Store (free).
2. Get `PrincessVanity.zip` onto the iPad. Easy ways from a Windows PC:
   - Upload it to iCloud Drive at icloud.com (or with iCloud for Windows), or
   - Email it to yourself and open the attachment on the iPad, then "Save to Files".
3. In the iPad's **Files** app, tap the zip once. It unzips into a
   `PrincessVanity` folder with `PrincessVanity.swiftpm` inside.
4. Tap `PrincessVanity.swiftpm`. It opens in Swift Playgrounds.
5. Tap the **Run** (play) button. Allow the camera when it asks.

Lexi opens Swift Playgrounds and taps the project each time to play.

## iPhone, or a real home-screen icon

Swift Playgrounds isn't on iPhone. To install it on an iPhone, or to give the
iPad its own home-screen icon, you need a Mac with Xcode (free):

1. Open `PrincessVanity.swiftpm` in Xcode.
2. Plug in the iPhone or iPad, pick it at the top of the window.
3. Under Signing, choose your Apple ID as the team.
4. Press Run.

With a free Apple ID the app works for 7 days, then you press Run again.

## iOS app files (in `ios/PrincessVanity.swiftpm`)

| File | What it does |
| --- | --- |
| `Package.swift` | App settings: name, icon, iPhone and iPad, camera permission |
| `VanityView.swift` | The screen layout (iPad sideways vs iPhone tall) |
| `MirrorView.swift` | The crown mirror, speech bubble, photos, wash bubbles |
| `FaceCamera.swift` | Front camera and face tracking |
| `MakeupLayer.swift` | Draws lipstick, eyeshadow, blush, glitter, stickers on the face |
| `Controls.swift` | Lipsticks, brushes, palette pans, sticker buttons, bulbs |
| `Theme.swift` | Colors, fonts and the makeup shade list |
| `CartoonFace.swift` | The pretend face when there's no camera |
| `PhotoBookView.swift` | "My photos" |
| `VanityModel.swift` | What makeup is on right now, and saved photos |
