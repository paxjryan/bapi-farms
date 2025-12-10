/// @file: enemies/enemytype.d
/// @brief Represents a static enemy type (data loaded from JSON)
/// 
/// Each `EnemyType` describes the properties of a specific type of enemy,
/// including its mobility, health, damage, size, and sprite. The JSON
/// file should include fields like name, type (bothersome, hostile, friendly),
/// health, speed, plant_damage, player_damage (if applicable), height, width, and spritePath.

module enemies.enemytype;

import std.stdio;
import std.json;
import std.file;
import std.array;
import std.algorithm; // DEBUG
import std.conv;

enum MobType {
    Passive,
    Bothersome,
    Hostile
}

/// Represents a static enemy type
class EnemyType {
    private string mName;          ///< Enemy name
    private MobType mMobType;       ///< Enemy type: "bothersome" | "hostile" | "friendly"
    private int mHealth;           ///< Health points; 0 = cannot be attacked
    private float mSpeed;          ///< Movement speed
    private int mPlantDamage;      ///< Damage dealt to plants (if applicable)
    private int mPlayerDamage;     ///< Damage dealt to player (if applicable)
    private float mTransZoom;
    private float mCollZoom;

    this(string name, MobType mobType, int health, float speed, int plantDamage = 0, int playerDamage = 0, float tZoom = 1, float cZoom = 1) 
    {
        mName = name;
        mMobType = mobType;
        mHealth = health;
        mSpeed = speed;
        mPlantDamage = plantDamage;
        mPlayerDamage = playerDamage;
        mTransZoom = tZoom;
        mCollZoom = cZoom;
    }

    /// @name Getters
    string GetName()        { return mName; }
    MobType GetMobType()     { return mMobType; }
    int GetHealth()         { return mHealth; }
    float GetSpeed()        { return mSpeed; }
    int GetPlantDamage()    { return mPlantDamage; }
    int GetPlayerDamage()   { return mPlayerDamage; }
    float GetTransZoom()   { return mTransZoom; }
    float GetCollZoom()   { return mCollZoom; }

    static EnemyType[] LoadEnemiesFromJSON(string jsonPath) {
        EnemyType[] enemies;

        try {
            string jsonText = cast(string) readText(jsonPath);
            JSONValue parsed = parseJSON(jsonText);

            foreach(e; parsed["enemies"].array) {
                string name = e["name"].str;
                string mobType = e["type"].str;
                int health = cast(int) (e["health"].integer);
                float speed = cast(float) (e["speed"].floating);
                float tZoom = e["transZoom"].str.to!float;
                float cZoom = e["collZoom"].str.to!float;


                // Validate fields based on mob type
                MobType mob;
                switch(mobType) {
                    case "bothersome": mob = MobType.Bothersome; break;
                    case "hostile": mob = MobType.Hostile; break;
                    case "friendly": mob = MobType.Passive; break;
                    default:
                        writeln("ERROR: unknown mob type '", mobType, "' for enemy '", name, "'");
                        continue;
                }
                
                int plant = 0;
                int player = 0;

                // Apply defaults based on mob type
                final switch (mob) {
                    case MobType.Bothersome:
                        plant = 1;
                        break;

                    case MobType.Hostile:
                        plant = 1;
                        player = 1;
                        break;

                    case MobType.Passive:
                        plant = 0;
                        player = 0;
                        break;
                }

                // Override defaults if JSON explicitly provides values
                if ("plant_damage" in e.object)
                    plant = cast(int)e["plant_damage"].integer;

                if ("player_damage" in e.object)
                    player = cast(int)e["player_damage"].integer;


                enemies ~= new EnemyType(name, mob, health, speed, plant, player, tZoom, cZoom);
            }
        } catch (Exception ex) {
            writeln("Error loading enemies from JSON: ", ex.msg);
        }
        writeln("Loaded enemy types: ", enemies.map!(x => x.GetName()).array);
        return enemies;
    }

    /// Prints debug information about this enemy type
    void DebugPrint() {
        writeln("EnemyType: ", mName,
                ", mobType: ", mMobType,
                ", health: ", mHealth,
                ", speed: ", mSpeed,
                ", plantDamage: ", mPlantDamage,
                ", playerDamage: ", mPlayerDamage);
    }
}