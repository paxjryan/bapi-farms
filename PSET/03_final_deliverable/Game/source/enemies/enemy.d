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
    private EnemyType mEnemyType;   ///< The static enemy type
    private int mHealth;       ///< Current health of this enemy instance
    private Scene mScene;      ///< Reference to the scene this enemy is in

    alias GetType = GameObject.GetType;

    this(EnemyType type, int x, int y, Scene scene) {
        super("enemy");
        mEnemyType = type;
        mHealth = type.GetHealth();
        mScene = scene;

        // Attach enemy behavior script
        auto script = new EnemyScript(this, scene);
        AddComponent!(ComponentType.SCRIPT)(script);
    }

    EnemyType GetEnemyType() { return mEnemyType; }

    int GetHealth() { return mHealth; }

    void TakeDamage(int dmg) {
        if (mEnemyType.GetHealth() == 0) return; // invulnerable
        writeln("AMHIT");
        mHealth -= dmg;

        if (mHealth <= 0) {
            mHealth = 0;
            Die();
        }
    }

    /// Called when enemy dies
    void Die() {
        writeln("Enemy ", mEnemyType.GetName(), " died! (ID: ", GetID(), ")");
        // Remove from scene
        mScene.RemoveGameObject(GetID());
    }

    /// Prints debug information
    void DebugPrint() {
        writeln("Enemy Instance at (", (cast(TransformComponent)GetComponent(ComponentType.TRANSFORM)).GetX(), 
                ", ", (cast(TransformComponent)GetComponent(ComponentType.TRANSFORM)).GetY(), 
                "), type: ", mEnemyType.GetName(),
                ", health: ", mHealth, "/", mEnemyType.GetHealth(),
                ", mobType: ", mEnemyType.GetMobType());
    }
}