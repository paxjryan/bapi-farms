/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module component;

import bindbc.sdl;

import gameapplication;
import gameobject;

import std.json;

enum ComponentType { ANIMATION, TEXTURE, COLLISION, TRANSFORM, SCRIPT };

/// Component interface extended by each ComponentType.
abstract class IComponent {
    void Update(GameApplication* gameApp);
    void Render();

    JSONValue Serialize();

    protected:
    GameObject mOwner;
}