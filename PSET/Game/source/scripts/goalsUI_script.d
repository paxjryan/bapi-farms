module scripts.goals_ui;

import std.conv;
import components.script_component;
import gameobject;
import scripts.player_script;
import scripts.objective_script;
import ui_element;
import bindbc.sdl;

class GoalsUI : ScriptComponent {
    UIElement[] mLines;
    ObjectiveScript mObjective;

    this(GameObject owner, ObjectiveScript obj, UIElement[] lines) {
        super(owner);
        mObjective = obj;
        mLines = lines;
    }

    override void Update(float deltaTime) {
        UpdateText();
    }

    void UpdateText() {
        string[] text;

        text ~= "Goals:";

        auto inv = mObjective.mInventory;

        foreach (crop, needed; mObjective.mGoals) {
            if (crop == "default") continue;
            int have = (crop in inv) ? inv[crop] : 0;
            text ~= " - Collect " ~ needed.to!string ~ " " ~ crop ~ " (" ~ have.to!string ~ "/" ~ needed.to!string ~ ")";
        }

        // write lines into UI elements
        for (int i = 0; i < mLines.length; i++) {
            if (i < text.length) {
                mLines[i].SetUIElementText(
                    text[i],
                    SDL_Color(255,255,255,255),
                    mLines[i].mFont,
                    mLines[i].mTextRect
                );
            } else {
                mLines[i].SetUIElementText(
                    "",
                    SDL_Color(255,255,255,255),
                    mLines[i].mFont,
                    mLines[i].mTextRect
                );
            }
        }
    }
}