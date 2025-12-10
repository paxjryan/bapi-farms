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
import factory;

enum GrowthStage {
    Seed,
    Sprout,
    Baby,
    Mature
}
class FullGrownCrop : GameObject {
    this(string objectType){
        super(objectType);
    }
}

class Crop : TileEntity {
    this(Scene s, CropType type, TileMap* tilemap, int row, int col) {
        super(type.GetName(), tilemap, row, col);

        mScene = s;

        mCropType = type;

        mHealth = type.GetHealth();

        mCurrentGrowth = 0;
        mStage = GrowthStage.Seed;
        growthTimer = 0.0f;

        mGrowthMultiplier = 1;

        auto cropScript = new CropScript(this);
        AddComponent!(ComponentType.SCRIPT)(cropScript);
    }

    void UpdateGrowth(float deltaTime) {
        // Add multiplier to growth timer
        growthTimer += deltaTime * mGrowthMultiplier;

        if (growthTimer < 3.0f) return;
        growthTimer = 0.0f;
        mCurrentGrowth++;

        float ratio = cast(float)mCurrentGrowth / mCropType.GetGrowthTime();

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
        anim.PlayAnimSequence(mCropType.GetName()~"_"~stageName);

        if (mTempMultiplierActive) {
            mTempMultiplierTimer -= 1;
            if (mTempMultiplierTimer <= 0) {
                mGrowthMultiplier = mGrowthMultiplier;
                mTempMultiplierActive = false;
            }
        }
    }

    void SetTemporaryGrowthMultiplier(float multiplier, int durationTicks = 20) {
        mGrowthMultiplier = multiplier;
        mTempMultiplierTimer = durationTicks;
        mTempMultiplierActive = true;
    }

    int Harvest() {
        if (mStage == GrowthStage.Mature) {
            int yield = mCropType.GetYieldAmount();
            mScene.RemoveGameObject(GetID());
            for (int i = 0; i < yield; i++) {
                Factory.CreateFullyGrown(mCropType, mRow*mTileMap.mTileSize, mCol*mTileMap.mTileSize, 64);
            }
            mTileMap.SetEntityAt(mRow, mCol, null);
            mTileMap.SetOccupied(mRow, mCol, false);

            
            return yield;
        }
        else{
            Damage(100);
        }
        return 0;
    }

    void Damage(int dmg) {
        mHealth -= dmg;
        if (mHealth <= 0) {
            mScene.RemoveGameObject(GetID());
        }
    }

    int GetHealth() { return mHealth; }
    GrowthStage GetStage() { return mStage; }
    CropType GetCropType() { return mCropType; }

    void DebugPrint() {
        writeln("Crop Instance at (", mX, ", ", mY, ")",
                " type: ", mCropType.GetName(),
                " growth: ", mCurrentGrowth, "/", mCropType.GetGrowthTime(),
                " stage: ", mStage,
                " multiplier: ", mGrowthMultiplier);
    }

    private:
    Scene mScene;
    CropType mCropType;
    int mHealth;
    int mX, mY;
    GrowthStage mStage;
    float growthTimer;
    int mCurrentGrowth;

    float mGrowthMultiplier;

    bool mTempMultiplierActive = false;
    int mTempMultiplierTimer = 0;
}
