// xcode: set sdk=iOS

// Matteo Piraino
// 991677520
// CookEazy background music.
// Plays the CookingMusic file from Assets.xcassets on an endless loop, and
// remembers if the user muted it so the choice stays after the app is closed.
//


import UIKit
import AVFoundation

class BackgroundMusic: NSObject {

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
        let defaults = UserDefaults.standard
        isMuted = defaults.bool(forKey: mutedKey)

        // "ambient" lets the music mix with other apps and go quiet when the
        // phone's silent switch is on.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)

        guard let musicAsset = NSDataAsset(name: musicAssetName) else {
            print("Could not find \(musicAssetName) in Assets")
            return
        }

        do {
            musicPlayer = try AVAudioPlayer(data: musicAsset.data)
        } catch {
            print("Could not load music: \(error)")
            return
        }

        // -1 means the music loops with no end.
        musicPlayer?.numberOfLoops = -1
        musicPlayer?.volume = 0.5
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

    // Runs when the app comes back on screen.
    @objc func appBecameActive() {
        playIfNotMuted()
    }

    // Turns the music off if it is on, or on if it is off, and saves the
    // choice so it is remembered the next time the app opens.
    func toggleMute() {
        isMuted = !isMuted

        let defaults = UserDefaults.standard
        defaults.set(isMuted, forKey: mutedKey)

        if isMuted == true {
            musicPlayer?.pause()
        } else {
            musicPlayer?.play()
        }
    }
}
