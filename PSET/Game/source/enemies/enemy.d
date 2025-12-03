/// @file: enemies/enemy.d
/// @brief Represents a runtime instance of an enemy in the game.

module enemies.enemy;

import std.stdio;
import gameobject;
import enemies.enemytype;

/// Represents an enemy instance in the game world
class Enemy : GameObject {
    private EnemyType mType;
    private int mHealth;
    private int mX, mY;  // world position (tile coordinates or pixels)
    alias GetType = GameObject.GetType;

    /// Constructor
    /// Params:
    ///     type = the type of enemy (data from enemytype.d)
    ///     x = x position in the world
    ///     y = y position in the world
    this(EnemyType type, int x, int y) {
        super("enemy"); // all Enemy instances are GameObjects of type "enemy"
        mType = type;
        mX = x;
        mY = y;

        // Initialize health from the type
        mHealth = type.GetHealth();

        // Optionally, add a script component to handle AI/movement
        // auto enemyScript = new EnemyScript(this);
        // AddComponent!(ComponentType.SCRIPT)(enemyScript);
    }

    /// Get the EnemyType of this instance
    EnemyType GetType() { return mType; }

    /// Apply damage to the enemy
    void TakeDamage(int dmg) {
        mHealth -= dmg;
        if(mHealth <= 0) {
            mHealth = 0;
            Die();
        }
    }

    /// Called when enemy dies
    void Die() {
        writeln("Enemy ", mType.GetName(), " died at (", mX, ", ", mY, ")");
        // Optionally, mark object for removal from scene
    }

    /// Optional: print debug info
    void DebugPrint() {
        writeln("Enemy Instance at (", mX, ", ", mY, "), type: ", mType.GetName(),
                ", health: ", mHealth, "/", mType.GetHealth());
    }

    /// Optionally, expose position
    int GetX() { return mX; }
    int GetY() { return mY; }
}