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
    private float mHeight;         ///< Height in game units
    private float mWidth;          ///< Width in game units
    private int mPlantDamage;      ///< Damage dealt to plants (if applicable)
    private int mPlayerDamage;     ///< Damage dealt to player (if applicable)
    private string mSpritePath;    ///< Path to the sprite; empty = default SDL box

    this(string name, MobType mobType, int health, float speed,
         float height, float width,
         int plantDamage = 0, int playerDamage = 0,
         string spritePath = "") {
        mName = name;
        mMobType = mobType;
        mHealth = health;
        mSpeed = speed;
        mHeight = height;
        mWidth = width;
        mPlantDamage = plantDamage;
        mPlayerDamage = playerDamage;
        mSpritePath = spritePath;
    }

    /// @name Getters
    string GetName()        { return mName; }
    MobType GetMobType()     { return mMobType; }
    int GetHealth()         { return mHealth; }
    float GetSpeed()        { return mSpeed; }
    float GetHeight()       { return mHeight; }
    float GetWidth()        { return mWidth; }
    int GetPlantDamage()    { return mPlantDamage; }
    int GetPlayerDamage()   { return mPlayerDamage; }
    string GetSpritePath()  { return mSpritePath; }

    static EnemyType[] LoadEnemiesFromJSON(string jsonPath) {
        EnemyType[] enemies;

        try {
            string jsonText = cast(string) readText(jsonPath);
            JSONValue parsed = parseJSON(jsonText);

            foreach(e; parsed["enemies"].array) {
                string name = e["name"].str;
                string mobType = e["type"].str;
                int health = cast(int) (e["health"].integer);
                int speed = cast(int) (e["speed"].integer);
                float height = cast(float) (e["height"].floating);
                float width = cast(float) (e["width"].floating);
                string sprite = e["spritePath"].str;

                int plantDamage = 0;
                int playerDamage = 0;

                // Validate fields based on mob type
                MobType mobTypeEnum;
                switch(mobType) {
                    case "bothersome":
                        if (!("plant_damage" in e.object)) {
                            writeln("ERROR: bothersome enemy '", name, "' missing plant_damage");
                            continue;
                        }
                        plantDamage = cast(int) e["plant_damage"].integer;
                        mobTypeEnum = MobType.Bothersome;
                        break;
                    case "hostile":
                        if (!("plant_damage" in e.object) || !("player_damage" in e.object)) {
                            writeln("ERROR: hostile enemy '", name, "' missing damage fields");
                            continue;
                        }
                        plantDamage = cast(int) e["plant_damage"].integer;
                        playerDamage = cast(int) e["player_damage"].integer;
                        mobTypeEnum = MobType.Hostile;
                        break;
                    case "friendly":
                        plantDamage = 0;
                        playerDamage = 0;
                        mobTypeEnum = MobType.Passive;
                        break;
                    default:
                        writeln("ERROR: unknown mob type '", mobType, "' for enemy '", name, "'");
                        continue;
                }

                enemies ~= new EnemyType(name, mobTypeEnum, health, speed,
                                         height, width, plantDamage, playerDamage, sprite);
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
                ", height: ", mHeight,
                ", width: ", mWidth,
                ", plantDamage: ", mPlantDamage,
                ", playerDamage: ", mPlayerDamage,
                ", sprite: ", mSpritePath);
    }

    /// Returns true if the enemy should be rendered as a default SDL box
    bool UseDefaultSprite() { return mSpritePath.length == 0; }
}