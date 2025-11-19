/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module components.scripts.player_script;

import std.stdio, std.math;

import bindbc.sdl;

import gameapplication, gameobject;
import scene;
import state;
import component;
import components;

class PlayerScript : ScriptComponent {
    this(GameObject owner) {
        super(owner);
        // mState = new StateIdle(owner, this);
    }
    
    override void Update(GameApplication* gameApp) {
        import std.stdio;
        "it's working!".writeln;
    }

    void SetState(IState s) {
        mState = s;
    }

    void CollideHandler(GameObject* other, GameApplication* gameApp) {
        // Example implementation
        // if (other.GetType == "fruit") {
        //     // increment score
        //     gameApp.RemoveFruit(other.GetID);
        //     gameApp.PlaySound("chomp");
        //     gameApp.IncrementScore(10);
        // }
    }

    private:
    IState mState;
}