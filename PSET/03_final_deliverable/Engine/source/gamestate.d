module gamestate;

import gameobject;

import std.json;

struct GameState {
    JSONValue Serialize() {
        JSONValue j = JSONValue.init;
        j["score"] = mScore;
        return j;
    }

    int mScore = 0;
}