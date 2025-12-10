/// @file: tools/toolType.d
/// @brief Represents a static tool type (data loaded from JSON)
///
/// Each `ToolType` describes a specific usable tool in the game.
/// The JSON file should include fields like:
///     name

module tools.tooltype;

import std.stdio;
import std.json;
import std.file;
import std.array;
import std.algorithm;
import std.conv;

/// Represents a static tool type
class ToolType {

    private string mName;
    private int[2] mOffset = [0, 0];

    this(string name, int[2] offset)
    {
        mName = name;
        mOffset = offset;
    }

    string GetName() { return mName; }
    int[] GetOffset() { return mOffset; }

    static ToolType[] LoadToolsFromJSON(string jsonPath)
    {
        ToolType[] tools;

        try {
            string jsonText = cast(string) readText(jsonPath);
            JSONValue parsed = parseJSON(jsonText);
            int[2] offset = [0, 0];

            foreach (t; parsed["tools"].array)
            {
                string name = t["name"].str;
                offset[0] = cast (int) t["offsetX"].integer;
                offset[1] = cast (int) t["offsetY"].integer;

                tools ~= new ToolType(name, offset);
            }
        }
        catch (Exception ex) {
            writeln("Error loading tools from JSON: ", ex.msg);
        }

        writeln("Loaded tool types: ", tools.map!(x => x.GetName()).array);
        return tools;
    }

    /// Prints debug information about this tool
    void DebugPrint()
    {
        writeln("ToolType: ", mName);
    }
}
