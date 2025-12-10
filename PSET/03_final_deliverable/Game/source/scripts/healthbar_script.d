/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

/// @file: scripts/healthbar_script.d
module scripts.healthbar_script;

import bindbc.sdl;

import components.script_component;
import gameapplication;
import gameobject;
import ui_element;

import scripts.player_script;

class HealthbarScript : ScriptComponent {
    private UIElement mHealthbar;
    private int mMaxScreenWidth;

    this(GameObject owner, UIElement healthbar, int maxScreenWidth) {
        super(owner);
        mHealthbar = healthbar;
        mMaxScreenWidth = maxScreenWidth;
    }

    override void Update(float deltaTime) {
        int playerHealth = mOwner.GetScript!PlayerScript.GetHealth;
        int maxPlayerHealth = mOwner.GetScript!PlayerScript.GetMaxHealth;
        SDL_FRect scrRect = mHealthbar.mScreenRect;
        mHealthbar.mScreenRect = SDL_FRect(scrRect.x, scrRect.y, (cast(float)playerHealth/maxPlayerHealth)*mMaxScreenWidth, scrRect.h);
    }
}