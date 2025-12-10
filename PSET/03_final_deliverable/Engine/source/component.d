/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module component;

import bindbc.sdl;

import gameobject;

import std.json;

enum ComponentType { ANIMATION, TEXTURE, COLLISION, TRANSFORM, SCRIPT };

/// Component interface extended by each ComponentType.
abstract class IComponent {
    abstract void Update();
    abstract void Render();

    JSONValue Serialize();

    protected:
    GameObject mOwner;
}