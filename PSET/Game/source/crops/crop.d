module crops.crop;

import std.stdio;
import gameobject;
import crops.croptype;
import scripts.crop_script;
import component;
import std.json;
import bindbc.sdl;
import components.texture_component;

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
    static Crop ParseFromJSON(JSONValue json, CropType[] cropTypes, int x, int y) {
        string typeName = json["type"].str;
        CropType cropType;

        foreach (t; cropTypes) {
            if (t.GetName() == typeName) {
                cropType = t;
                break;
            }
        }

        if (cropType is null) {
            writeln("ERROR: Crop ParseFromJSON — unknown crop type: ", typeName);
            return null;
        }

        Crop c = new Crop(cropType, x, y);

        if ("currentGrowth" in json.object)
            c.mCurrentGrowth = cast(int) json["currentGrowth"].integer;

        if ("stage" in json.object) {
            string st = json["stage"].str;
            switch (st) {
                case "Seed":      c.mStage = GrowthStage.Seed; break;
                case "Sprout":    c.mStage = GrowthStage.Sprout; break;
                case "Mature":    c.mStage = GrowthStage.Mature; break;
                case "Harvested": c.mStage = GrowthStage.Harvested; break;
                default:
                    writeln("WARNING: unknown crop stage in JSON: ", st);
                    break;
            }
        }

        return c;
    }

    override void Render(SDL_Renderer* renderer) {
        // Try to get the TextureComponent (if it exists)
        auto texComp = cast(TextureComponent) GetComponent(ComponentType.TEXTURE);
        if (texComp !is null && texComp.mTexture !is null) {
            texComp.Render(); // normal rendering path
            return;
        }

        // Fallback: draw a colored rectangle based on growth stage
        SDL_FRect rect;
        rect.x = cast(float)mX;
        rect.y = cast(float)mY;
        rect.w = 32; // TODO: Replace this with some tile size constant
        rect.h = 32;

        // Choose color by growth stage
        ubyte r, g, b;
        final switch(mStage) {
            case GrowthStage.Seed:      r = 139; g = 69;  b = 19;  break; // brown
            case GrowthStage.Sprout:    r = 34;  g = 139; b = 34;  break; // green
            case GrowthStage.Mature:    r = 0;   g = 100; b = 0;   break; // darker green
            case GrowthStage.Harvested: r = 128; g = 128; b = 128; break; // gray
        }

        SDL_SetRenderDrawColor(renderer, r, g, b, SDL_ALPHA_OPAQUE);
        SDL_RenderFillRect(renderer, &rect);
    }
}


