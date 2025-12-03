module crops.crop;

import std.stdio;
import gameobject;
import crops.croptype;
import scripts.crop_script;
import component;

enum GrowthStage {
    Seed,
    Sprout,
    Mature,
    Harvested
}

class Crop : GameObject {
    private CropType mType;
    private int mCurrentGrowth;
    private GrowthStage mStage;
    private int mX, mY;
    alias GetType = GameObject.GetType;
    this(CropType type, int x, int y) {
        super(type.GetName());  // use getter instead of raw field
        mType = type;
        mX = x;
        mY = y;

        mCurrentGrowth = 0;
        mStage = GrowthStage.Seed;

        auto cropScript = new CropScript(this);
        AddComponent!(ComponentType.SCRIPT)(cropScript);
    }

    CropType GetType() { return mType; }

    void UpdateGrowth() {
        mCurrentGrowth++;

        float ratio = cast(float)mCurrentGrowth / mType.GetGrowthTime();

        if      (ratio < 0.25) mStage = GrowthStage.Seed;
        else if (ratio < 0.75) mStage = GrowthStage.Sprout;
        else                   mStage = GrowthStage.Mature;
    }

    int Harvest() {
        if (mStage == GrowthStage.Mature) {
            mStage = GrowthStage.Harvested;
            return mType.GetYieldAmount();
        }
        return 0;
    }

    GrowthStage GetStage() { return mStage; }

    int GetX() { return mX; }
    int GetY() { return mY; }

    void DebugPrint() {
        writeln("Crop Instance at (", mX, ", ", mY, ")",
                " type: ", mType.GetName(),
                " growth: ", mCurrentGrowth, "/", mType.GetGrowthTime(),
                " stage: ", mStage);
    }
}


