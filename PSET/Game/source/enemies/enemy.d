/// @file: enemies/enemy.d
/// @brief Represents a runtime instance of an enemy in the game.

module enemies.enemy;

import bindbc.sdl;
import std.stdio;
import std.json;
import scene;
import gameobject;
import enemies.enemytype;
import components.texture_component;
import component;
import std.math;
import components.transform_component;
import scripts.enemy_script;

/// Represents an enemy instance in the game world
class Enemy : GameObject {
    private EnemyType mType;   ///< The static enemy type
    private int mHealth;       ///< Current health of this enemy instance
    private Scene mScene;      ///< Reference to the scene this enemy is in

    alias GetType = GameObject.GetType;

    this(EnemyType type, int x, int y, Scene scene) {
        super("enemy");
        mType = type;
        mHealth = type.GetHealth();
        mScene = scene;

        // Attach enemy behavior script
        auto script = new EnemyScript(this, scene);
        AddComponent!(ComponentType.SCRIPT)(script);
    }

    EnemyType GetType() { return mType; }

    int GetHealth() { return mHealth; }

    void TakeDamage(int dmg) {
        if (mType.GetHealth() == 0) return; // invulnerable

        mHealth -= dmg;

        if (mHealth <= 0) {
            mHealth = 0;
            Die();
        }
    }

    /// Called when enemy dies
    void Die() {
        writeln("Enemy ", mType.GetName(), " died! (ID: ", GetID(), ")");
        // Remove from scene
        mScene.RemoveGameObject(GetID());
    }

    /// Prints debug information
    void DebugPrint() {
        writeln("Enemy Instance at (", (cast(TransformComponent)GetComponent(ComponentType.TRANSFORM)).GetX(), 
                ", ", (cast(TransformComponent)GetComponent(ComponentType.TRANSFORM)).GetY(), 
                "), type: ", mType.GetName(),
                ", health: ", mHealth, "/", mType.GetHealth(),
                ", mobType: ", mType.GetMobType());
    }
}