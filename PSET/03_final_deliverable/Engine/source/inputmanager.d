/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module inputmanager;

import bindbc.sdl;
import std.stdio;

import sound;

/// Resource manager struct with static members to handle resource loading.
struct InputManager {
    static UpdateInputState() {
        // Handle keyboard events
        keyInputs = SDL_GetKeyboardState(null);
        mouseMask = SDL_GetMouseState(&mouseX, &mouseY);
    }

    static IsPressed(int key) {
        return keyInputs[key];
    }

    static bool MouseIsClicked() {
        return (SDL_BUTTON_LMASK & mouseMask) > 0;
    }

    static SDL_FPoint GetMouseCoords() {
        return SDL_FPoint(mouseX, mouseY);
    }

    private:
    /// A mapping of key names to booleans specifying if a given key is being pressed this frame.
    static const(bool)* keyInputs;
    /// A bitmask of the mouse state (eg which buttons are pressed)
    static int mouseMask;
    /// X and Y coordinates in screen spaces of the mouse
    static float mouseX, mouseY;
}