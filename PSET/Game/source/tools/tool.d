/// @file: tools/tool.d
/// @brief Represents a runtime instance of a tool in the game.

module tools.tool;

import std.stdio;
import gameobject;
import tools.tooltype;
import component;

/// Represents a tool instance the player can hold/use
class Tool : GameObject {
    private ToolType mToolType;

    alias GetType = GameObject.GetType;

    this(ToolType type) {
        super("tool");
        mToolType = type;
    }

    ToolType GetToolType() { return mToolType; }

    void DebugPrint() {
        writeln("Tool Instance: ",
            mToolType.GetName(),
            " (ID: ", GetID(), ")");
    }
}
