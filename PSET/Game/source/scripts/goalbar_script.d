/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

/// @file: scripts/goalbar_script.d
module scripts.goalbar_script;

import bindbc.sdl;

import components.script_component;
import gameapplication;
import gameobject;
import ui_element;

import scripts.player_script;

class GoalbarScript : ScriptComponent {
    private UIElement[] mGoalbar;

    this(GameObject owner, UIElement[] goalbar) {
        super(owner);
        mGoalbar = goalbar;
    }

    override void Update(float deltaTime) {
        int playerHealth = mOwner.GetScript!PlayerScript.GetHealth;
        int maxPlayerHealth = mOwner.GetScript!PlayerScript.GetMaxHealth;
        // SDL_FRect scrRect = mHealthbar.mScreenRect;
        // mHealthbar.mScreenRect = SDL_FRect(scrRect.x, scrRect.y, (cast(float)playerHealth/maxPlayerHealth)*mMaxScreenWidth, scrRect.h);
    }
}