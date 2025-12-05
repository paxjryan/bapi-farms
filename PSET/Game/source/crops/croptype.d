module crops.croptype;

import std.stdio;
import std.json;
import std.file;
import std.array;

/// Represents the type of a crop (static data loaded from JSON)
class CropType {
    private:
        string mName;
        int mGrowthTime;
        int mYieldAmount;
        int mHealth;
        string mSpritePath;

    public:
        this(string name, int growthTime, int yieldAmount, string spritePath) {
            mName = name;
            mGrowthTime = growthTime;
            mYieldAmount = yieldAmount;
            mSpritePath = spritePath;
            mHealth = 100; // optional default
        }

        /// Getters
        string GetName()        { return mName; }
        int GetGrowthTime()     { return mGrowthTime; }
        int GetYieldAmount()    { return mYieldAmount; }
        int GetHealth()         { return mHealth; }
        string GetSpritePath()  { return mSpritePath; }

        /// Load CropTypes from JSON
        static CropType[] LoadCropsFromJSON(string jsonPath) {
            CropType[] crops;

            try {
                string jsonText = cast(string) readText(jsonPath);
                JSONValue parsed = parseJSON(jsonText);

                foreach(cropVal; parsed["crops"].array) {
                    crops ~= new CropType(
                        cropVal["name"].str,
                        cast(int) (cropVal["growthTime"].integer),
                        cast(int) (cropVal["yieldAmount"].integer),
                        cropVal["spritePath"].str
                    );
                }
            } catch (Exception e) {
                writeln("Error loading crops from JSON: ", e.msg);
            }

            return crops;
        }

        void DebugPrint() {
            writeln("CropType: ", mName, 
                    ", growthTime: ", mGrowthTime,
                    ", yieldAmount: ", mYieldAmount,
                    ", sprite: ", mSpritePath);
        }
}