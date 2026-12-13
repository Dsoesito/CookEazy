// xcode: set sdk=iOS

//
//  ViewController.swift
//  CookEazy
//
//  Created by Daniel Soesito on 2026-11-09.
//  Background music and mute button added by Matteo Piraino on 2026-12-12.
//

import UIKit

class ViewController: UIViewController {

    // The speaker button at the top right that mutes or unmutes the music.
    // Author: Matteo Piraino
    @IBOutlet var muteButton : UIButton!

    // Plays the CookingMusic file on a loop. Lives on the home screen because it
    // stays open under every other page, so the music plays while the user browses.
    // Author: Matteo Piraino
    let backgroundMusic : BackgroundMusic = BackgroundMusic.init()

    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.

        // Starts the music here because the home screen is the first page the
        // user sees, and sets the icon so it matches a mute saved last time.
        // Added by Matteo Piraino.
        backgroundMusic.setUpMusic()
        updateMuteButton()
    }

    @IBAction func unwindToHomeVC(segue: UIStoryboardSegue) {
        // This method is intentionally left empty to serve as an unwind action.
    }

    // Turns the music off or on when the speaker button is tapped.
    // Author: Matteo Piraino
    @IBAction func muteTapped(_ sender: Any) {
        backgroundMusic.toggleMute()
        updateMuteButton()
    }

    // Shows a crossed-out speaker when muted, and a speaker with sound waves
    // when the music is playing.
    // Author: Matteo Piraino
    func updateMuteButton() {
        if backgroundMusic.isMuted == true {
            muteButton.configuration?.image = UIImage(systemName: "speaker.slash.fill")
        } else {
            muteButton.configuration?.image = UIImage(systemName: "speaker.wave.2.fill")
        }
    }

}
