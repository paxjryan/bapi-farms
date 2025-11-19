/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module inputmanager;

import bindbc.sdl;
import std.stdio;

import gameapplication;
import sound;

/// Resource manager struct with static members to handle resource loading.
struct InputManager {
    static UpdateInputState() {
        // Handle keyboard events
        keyInputs = SDL_GetKeyboardState(null);
    }

    static IsPressed(int key) {
        return keyInputs[key];
    }

    private:
    /// A mapping of key names to booleans specifying if a given key is being pressed this frame.
    static const(bool)* keyInputs;
}