/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module gameobject;

import core.atomic;
import std.json, std.algorithm, std.array;

import bindbc.sdl;

import component;
import components;

class GameObject {
    /// Construct a new game object. Note that all game objects have a transform component.
    /// Params:
    ///     type = The type (a string) of this game object.
    this(string objectType) {
        mCountGameObjs.atomicOp!"+="(1);
        this.mID = mCountGameObjs;
        this.mType = objectType;

        auto transform = new TransformComponent(this);
        AddComponent!(ComponentType.TRANSFORM)(transform);
    }

    size_t GetID() { return mID; }

    string GetThing() { return mType; }

    string GetType() { return mType; }

    /// Get the non-script component matching compType for this game object.
    IComponent GetComponent(ComponentType compType) {
        if (compType in mComponents)
            return mComponents[compType];
        return null;
    }

    ScriptComponent[] GetScripts() {
        return mScripts;
    }

    T GetScript(T)() if (is(T : ScriptComponent)) {
        foreach(s; mScripts)
            if (cast(T) s) return cast(T) s;
        return null;
    }

    /// Add a component (script or non-script) to this game object.
    void AddComponent(ComponentType compType)(IComponent comp) {
        if (compType == ComponentType.SCRIPT) {
            mScripts ~= cast(ScriptComponent)comp; // more than one script allowed
        } else {
            mComponents[compType] = comp; // one component per type
        }
    }

    /// Removes a non-script component from this GameObject.
    /// Returns: true if removed, false if not found.
    bool RemoveComponent(ComponentType compType)
    {
        if (compType in mComponents)
        {
            mComponents.remove(compType);
            return true;
        }
        return false;
    }

    void Input() { } 
    void Update() { }
    void Render(SDL_Renderer *renderer) { }

    JSONValue Serialize() {
        JSONValue j = JSONValue.init;
        j["type"] = mType;
        j["components"] = JSONValue(mComponents.values.array.map!(o => o.Serialize()).array);
        return j;
    }

    protected:
    /// A dictionary of this object's components. Each game object can only have one of each non-script component type.
    IComponent[ComponentType] mComponents;
    /// A dynamic array of scripts which will be run for this object each frame.
    ScriptComponent[] mScripts;

    private:
    /// The (auto-incrementing) ID of the game object.
    size_t mID;
    /// The type of the game object. This is an arbitrary string, useful for quickly finding a game object without an ID.
    string mType;
    static shared size_t mCountGameObjs = 0;
}