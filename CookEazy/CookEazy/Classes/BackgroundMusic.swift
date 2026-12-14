// xcode: set sdk=iOS

// Matteo Piraino
// 991677520
// CookEazy background music.
// Plays the CookingMusic file from Assets.xcassets on an endless loop, and
// remembers if the user muted it so the choice stays after the app is closed.
//


import UIKit
import AVFoundation

// Plays CookEazy's background music on a loop and remembers whether the user
// muted it. The home screen keeps one copy for the whole time the app is open.
class BackgroundMusic: NSObject {

    // Stores the player that plays the music.
    // Optional because it stays empty if the music file can't be loaded.
    var musicPlayer : AVAudioPlayer?

    // The name of the music in Assets.xcassets.
    let musicAssetName : String = "CookingMusic"

    // The UserDefaults key the mute choice is saved under.
    let mutedKey : String = "musicMuted"

    // True when the user has turned the music off.
    var isMuted : Bool = false

    // Loads the music, sets it to loop forever and starts it, unless the user
    // muted it last time. Stops quietly if the music is missing from Assets.
    func setUpMusic() {

        // Reads the mute choice first so a user who muted the music last time
        // doesn't hear it start again when the app opens.
        let defaults = UserDefaults.standard
        isMuted = defaults.bool(forKey: mutedKey)

        // Uses "ambient" so the music mixes with other apps instead of stopping
        // them, and goes quiet when the phone's silent switch is on.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)

        // Stops here if the file is missing, because music is extra and the app
        // should keep working without it.
        guard let musicAsset = NSDataAsset(name: musicAssetName) else {
            print("Could not find \(musicAssetName) in Assets")
            return
        }

        // Prints the error instead of crashing, because a damaged music file
        // shouldn't stop the whole app.
        do {
            musicPlayer = try AVAudioPlayer(data: musicAsset.data)
        } catch {
            print("Could not load music: \(error)")
            return
        }

        // Sets the loops to -1 so the music never stops while the user is cooking.
        musicPlayer?.numberOfLoops = -1

        // Plays at half volume so the music stays in the background instead of
        // being louder than the rest of the phone's sounds.
        musicPlayer?.volume = 0.5

        // Loads the music now to avoid a delay the first time it plays.
        musicPlayer?.prepareToPlay()

        // iOS pauses the music when the app is closed or a call comes in, so
        // it is started again when the app comes back on screen.
        NotificationCenter.default.addObserver(self, selector: #selector(appBecameActive), name: UIApplication.didBecomeActiveNotification, object: nil)

        playIfNotMuted()
    }

    // Plays the music only if the user has not muted it.
    func playIfNotMuted() {
        if isMuted == false {
            musicPlayer?.play()
        }
    }

    // Runs when the app comes back on screen and restarts the music.
    // Needs @objc so iOS can find this method and call it.
    @objc func appBecameActive() {
        playIfNotMuted()
    }

    // Turns the music off if it is on, or on if it is off, and saves the
    // choice so it is remembered the next time the app opens.
    func toggleMute() {
        isMuted = !isMuted

        // Saves the choice right away so it is kept even if the app is closed next.
        let defaults = UserDefaults.standard
        defaults.set(isMuted, forKey: mutedKey)

        // Pauses instead of stopping so unmuting carries on where it left off.
        if isMuted == true {
            musicPlayer?.pause()
        } else {
            musicPlayer?.play()
        }
    }
}
