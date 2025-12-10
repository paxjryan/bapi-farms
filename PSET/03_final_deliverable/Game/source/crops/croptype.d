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

    public:
        this(string name, int growthTime, int yieldAmount) {
            mName = name;
            mGrowthTime = growthTime;
            mYieldAmount = yieldAmount;
            mHealth = 100; // optional default
        }

        /// Getters
        string GetName()        { return mName; }
        int GetGrowthTime()     { return mGrowthTime; }
        int GetYieldAmount()    { return mYieldAmount; }
        int GetHealth()         { return mHealth; }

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
                        cast(int) (cropVal["yieldAmount"].integer)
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
                    ", yieldAmount: ", mYieldAmount);
        }
}