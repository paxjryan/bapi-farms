module crops.crop;

import std.stdio;
import gameobject;
import tileentity;
import tilemap;
import scene;
import crops.croptype;
import scripts.crop_script;
import component;
import std.json;
import bindbc.sdl;
import components.texture_component, components.animation_component;

enum GrowthStage {
    Seed,
    Sprout,
    Baby,
    Mature
}

class Crop : TileEntity {
    private CropType mType;
    private int mCurrentGrowth;
    private int mHealth;
    private GrowthStage mStage;
    private int mX, mY;
    private float growthTimer;
    alias GetType = GameObject.GetType;
    this(CropType type, TileMap* tilemap, Scene scene, int x, int y) {
        super(type.GetName(), EntityType.CROP, tilemap, scene, x, y);
        mType = type;
        writeln(type.GetName());
        mHealth = type.GetHealth();

        mCurrentGrowth = 0;
        mStage = GrowthStage.Seed;
        growthTimer = 0.0f;

        auto cropScript = new CropScript(this);
        AddComponent!(ComponentType.SCRIPT)(cropScript);
    }

    CropType GetType() { return mType; }

    void UpdateGrowth(float deltaTime) {
        // Enforce growth to accumulate every second
        growthTimer += deltaTime;
        if (growthTimer < 1.0f) return;
        growthTimer = 0.0f;
        mCurrentGrowth++;

        float ratio = cast(float)mCurrentGrowth / mType.GetGrowthTime();

        auto anim = cast(AnimationComponent)this.GetComponent(ComponentType.ANIMATION);
        if (anim is null) return;

        if      (ratio < 0.25) mStage = GrowthStage.Seed;
        else if (ratio < 0.5)  mStage = GrowthStage.Sprout;
        else if (ratio < 0.75) mStage = GrowthStage.Baby;
        else                   mStage = GrowthStage.Mature;

        string stageName;
        final switch (mStage) {
            case GrowthStage.Seed:   stageName = "seed"; break;
            case GrowthStage.Sprout: stageName = "sprout"; break;
            case GrowthStage.Baby:   stageName = "baby"; break;
            case GrowthStage.Mature: stageName = "mature"; break;
        }
        anim.PlayAnimSequence(mType.GetName()~"_"~stageName);
    }
    int Harvest() {
        if (mStage == GrowthStage.Mature) {
            int yield = mType.GetYieldAmount();
            RemoveTile();
            return yield;
        }
        return 0;
    }

    void Damage(int dmg) {
        mHealth -= dmg;
        if (mHealth <= 0) {
            RemoveTile();
        }
    }


    int GetHealth() { return mHealth; }
    GrowthStage GetStage() { return mStage; }
    CropType GetCropType() { return mType; }

    void DebugPrint() {
        writeln("Crop Instance at (", mX, ", ", mY, ")",
                " type: ", mType.GetName(),
                " growth: ", mCurrentGrowth, "/", mType.GetGrowthTime(),
                " stage: ", mStage);
    }
}


