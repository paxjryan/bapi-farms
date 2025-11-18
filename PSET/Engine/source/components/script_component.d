/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module components.script_component;

import component;
import gameapplication;
import gameobject;

import bindbc.sdl;
import std.stdio;

import std.json;

/// An abstract component representing a script that can be attached to a game object.
abstract class ScriptComponent : IComponent {
    this(GameObject owner) {
        mOwner = owner;
    }

    override JSONValue Serialize() {
        JSONValue j = JSONValue.init;
        j["type"] = "script";
        return j;
    }

    override void Update(GameApplication* gameApp) { }
    override void Render() { }
}