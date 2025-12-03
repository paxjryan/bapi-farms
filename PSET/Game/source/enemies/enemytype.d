/// @file: enemies/enemy.d
/// @brief Represents a type of enemy in the game, loaded from JSON.

module enemies.enemytype;

import std.stdio;
import std.json;
import std.file;
import std.array;
import std.conv;

/// Enum for enemy identifiers
enum EnemyID {
    Slime,
    Goblin,
    Wolf
}

enum MobType {
    Friendly,
    Bothersome,
    Hostile
}

/// Represents a type of enemy (data-driven, loaded from JSON)
class EnemyType {
    /// Private fields storing enemy data
    private string mName;
    private MobType mMobType;
    private int mHealth;
    private int mDamage;
    private float mSpeed;
    private string mSpritePath;

    /// Constructor
    /// Params:
    ///     id = identifier of the enemy (enum)
    this(EnemyID id) {
        // Load the JSON file
        JSONValue parsed;
        try {
            string jsonText = cast(string) readText("./game/resources/enemy_data.json");
            parsed = parseJSON(jsonText);
        } catch(Exception e) {
            writeln("Error loading enemy JSON: ", e.msg);
            return;
        }

        // Find the JSON entry matching the EnemyID
        foreach(enemyVal; parsed.array) {
            string name = enemyVal["name"].str;
            if(name == id.to!string) {
                mName = name;
                mHealth = cast(int) enemyVal["health"].integer;
                mDamage = cast(int) enemyVal["damage"].integer;
                mSpeed = cast(float) enemyVal["speed"].integer;
                mSpritePath = enemyVal["spritePath"].str;
                return;
            }
        }

        writeln("Warning: EnemyID ", id, " not found in JSON!");
    }

    /// Get the name of the enemy
    string GetName() { return mName; }

    /// Get the health of the enemy
    int GetHealth() { return mHealth; }

    /// Get the damage of the enemy
    int GetDamage() { return mDamage; }

    /// Get the speed of the enemy
    float GetSpeed() { return mSpeed; }

    /// Get the path to the enemy sprite
    string GetSpritePath() { return mSpritePath; }

    /// Print debug info
    void DebugPrint() {
        writeln("EnemyType: ", mName, ", health: ", mHealth,
                ", damage: ", mDamage, ", speed: ", mSpeed,
                ", sprite: ", mSpritePath);
    }
}