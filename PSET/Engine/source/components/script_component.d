/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module components.script_component;

import component;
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
    // Update method called every frame with deltaTime in seconds
    abstract void Update(float deltaTime);
    override void Update() { }
    override void Render() { }
}