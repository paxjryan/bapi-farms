/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module components.texture_component;

import std.stdio, std.json;
import bindbc.sdl;

import gameapplication;
import gameobject;
import resourcemanager;
import component;

// Modified from pset 05, part1
/// A wrapper component to hold the texture associated with the game object.
class TextureComponent : IComponent {
    /// The texture associated with the game object.
    SDL_Texture* mTexture;
	alias mTexture this;

    /// Params:
    ///     owner = The game object associated with this texture
    ///     renderer = The SDL_Renderer used to render the game application
    ///     spriteName = The name (a string) of the texture resource to be loaded from the resource manager
	this(GameObject owner, SDL_Renderer* renderer, string spriteName){
		mOwner = owner;

		// Get texture
        mTexture = ResourceManager.LoadTextureResource(spriteName, renderer);
	}
    
    /// Destructor; destroy texture.
    ~this() {
        SDL_DestroyTexture(mTexture);
    }

    override JSONValue Serialize() {
        JSONValue j = JSONValue.init;
        j["type"] = "texture";
        return j;
    }

    override void Update(GameApplication* gameApp) { }
    override void Render() { }
}