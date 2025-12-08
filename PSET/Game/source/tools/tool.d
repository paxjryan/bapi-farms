/// @file: tools/tool.d
/// @brief Represents a runtime instance of a tool in the game.

module tools.tool;

import std.stdio;
import gameobject;
import tools.tooltype;
import component;

/// Represents a tool instance the player can hold/use
class Tool : GameObject {
    private ToolType mType;

    alias GetType = GameObject.GetType;

    this(ToolType type) {
        super("tool");
        mType = type;
    }

    ToolType GetType() { return mType; }

    void DebugPrint() {
        writeln("Tool Instance: ",
            mType.GetName(),
            " (ID: ", GetID(), ")");
    }
}
