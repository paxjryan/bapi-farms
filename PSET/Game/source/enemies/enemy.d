/// @file: enemies/enemy.d
/// @brief Represents a runtime instance of an enemy in the game.

module enemies.enemy;

import bindbc.sdl;
import std.stdio;
import std.json;
import gameobject;
import enemies.enemytype;
import components.texture_component;
import component;
import std.math;
import components.transform_component;

/// Represents an enemy instance in the game world
class Enemy : GameObject {
    private EnemyType mType;   ///< The static enemy type
    private int mHealth;       ///< Current health of this enemy instance

    alias GetType = GameObject.GetType;

    this(EnemyType type, int x, int y) {
        super("enemy"); // all Enemy instances are GameObjects of type "enemy"
        mType = type;
        // Set transform component
        (cast(TransformComponent)(this.GetComponent(ComponentType.TRANSFORM))).SetTransform(cast(float)x, cast(float)y, type.GetWidth(), type.GetHeight());

        // Initialize health from the type
        mHealth = type.GetHealth();
    }

    /// @return The EnemyType of this instance
    EnemyType GetType() { return mType; }

    void TakeDamage(int dmg) {
        if (mType.GetHealth() == 0) return; // invulnerable
        mHealth -= dmg;
        if (mHealth <= 0) {
            mHealth = 0;
            Die();
        }
    }

    int GetHealth() { return mHealth; }

    void SetPosition(int x, int y) {
        (cast(TransformComponent)(this.GetComponent(ComponentType.TRANSFORM))).SetPosition(cast(float)x, cast(float)y);
    }

    float DistanceTo(float x, float y) {
        return (cast(TransformComponent)(this.GetComponent(ComponentType.TRANSFORM))).DistanceTo(x, y);
    }

    /// Called when enemy dies
    void Die() {
        writeln("Enemy ", mType.GetName(), " died at (", GetX(), ", ", GetY(), ")");
        // Optionally, mark object for removal from scene
    }

    /// @return X position
    int GetX() { return cast(int) (cast(TransformComponent)(this.GetComponent(ComponentType.TRANSFORM))).GetX(); }

    /// @return Y position
    int GetY() { return cast(int) (cast(TransformComponent)(this.GetComponent(ComponentType.TRANSFORM))).GetY(); }

    /// @return Height of this enemy (from type)
    float GetHeight() { return mType.GetHeight(); }

    /// @return Width of this enemy (from type)
    float GetWidth() { return mType.GetWidth(); }

    /// Prints debug information
    void DebugPrint() {
        writeln("Enemy Instance at (", GetX(), ", ", GetY(), "), type: ", mType.GetName(),
                ", health: ", mHealth, "/", mType.GetHealth(),
                ", mobType: ", mType.GetMobType(),
                ", size: ", mType.GetWidth(), "x", mType.GetHeight());
    }

    /// Returns true if this enemy should be rendered as a default SDL box
    bool UseDefaultSprite() { return mType.UseDefaultSprite(); }

    /// Parses an Enemy instance from JSON data
    static Enemy ParseFromJSON(JSONValue json, EnemyType[] enemyTypes, int x = 0, int y = 0) {
        string typeName = json["type"].str;
        EnemyType type = null;

        // Find matching EnemyType
        foreach(t; enemyTypes) {
            if (t.GetName() == typeName) {
                type = t;
                break;
            }
        }

        if (type is null) {
            writeln("ERROR: Enemy ParseFromJSON — unknown enemy type: ", typeName);
            return null;
        }

        auto enemy = new Enemy(type, x, y);

        // Optionally override current health
        if ("health" in json.object)
            enemy.mHealth = cast(int) json["health"].integer;

        return enemy;
    }

    override void Render(SDL_Renderer* renderer) {
        // Try to get TextureComponent (if it exists)
        auto texComp = cast(TextureComponent) GetComponent(ComponentType.TEXTURE);
        if (texComp !is null && texComp.mTexture !is null) {
            texComp.Render(); // normal rendering path
            return;
        }

        // Fallback: draw a rectangle based on enemy type
        SDL_FRect rect;
        rect.x = cast(float)GetX();
        rect.y = cast(float)GetY();
        rect.w = GetWidth();
        rect.h = GetHeight();

        // Pick a color based on mob type or other property
        ubyte r, g, b;

        MobType mobType = mType.GetMobType();
        static if (is(MobType == enum)) {} // ensure MobType is visible here
        switch (mobType) {
            case MobType.Passive:  r = 0;   g = 0;   b = 255; break; // blue
            case MobType.Bothersome: r = 255; g = 255; b = 0; break; // yellow
            case MobType.Hostile:  r = 255; g = 0;   b = 0; break; // red
            default:               r = 128; g = 128; b = 128; break; // gray
        }

        SDL_SetRenderDrawColor(renderer, r, g, b, SDL_ALPHA_OPAQUE);
        SDL_RenderFillRect(renderer, &rect);
    }
}