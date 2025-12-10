module scripts.objective_script;

import bindbc.sdl;
import std.stdio;
import std.algorithm;
import std.random;
import std.array;
import std.conv;
import gameobject;
import component;
import components;
import scene;
import gameapplication;
import scenes.menu_handlers;
import scripts.player_script;
import ui_element;
import factory;

class ObjectiveScript : ScriptComponent {
    int[string] mGoals;
    int[string] mInventory;
    bool mCompleted = false;
    PlayerScript mPlayerScript;
    Scene mScene;

    int mLevelCompleteTimer = 60;

    this(GameObject owner) {
        super(owner);
        mGoals["default"] = 0;
        mPlayerScript = owner.GetScript!(PlayerScript)();
        mInventory = mPlayerScript.mInventory;
        mScene = null;
    }

    void SetGoals(Scene scene = null) {
        if (mScene is null) {
            if (scene is null) {
                writeln("Warning: No scene provided to SetGoals; using owner's scene.");
                scene = Factory.mScene;
            }
            mScene = scene;
        }
        auto cropNames = Factory.mCropTypes.map!(ct => ct.GetName()).array();

        switch (mScene.mName) {
            case "level1":
            {
                auto names = cropNames.dup;

                // Pick first crop
                auto a_idx = uniform(0, names.length);
                auto a = names[a_idx];
                names = names.remove(a_idx);

                // Pick different second crop
                auto b_idx = uniform(0, names.length);
                auto b = names[b_idx];

                mGoals.clear();
                mGoals[a] = cast(int)uniform(3, 6);
                mGoals[b] = cast(int)uniform(3, 6);
                break;
            }

            case "level2":
            {
                auto names = cropNames.dup;

                // Pick first crop
                auto a_idx = uniform(0, names.length);
                auto a = names[a_idx];
                names = names.remove(a_idx);

                // Pick different second crop
                auto b_idx = uniform(0, names.length);
                auto b = names[b_idx];
                names = names.remove(b_idx);

                // Pick different third crop
                auto c_idx = uniform(0, names.length);
                auto c = names[c_idx];

                // Random amounts between 5 and 10
                mGoals.clear();
                mGoals[a] = cast(int)uniform(5, 11);
                mGoals[b] = cast(int)uniform(5, 11);
                mGoals[c] = cast(int)uniform(5, 11);
                break;
            }

            case "freeRoam":
            {
                mGoals.clear();
                mGoals["freeRoam"] = 1;
                break;
            }

            default:
            {
                mGoals.clear();
                mGoals["default"] = 0;
                break;
            }
        }

        writeln("Goals set: ", mGoals);
    }

    override void Update(float deltaTime) {
        if (mCompleted) {
            "completed objectives".writeln;
            mLevelCompleteTimer--;
            if (mLevelCompleteTimer <= 0) {
                // For now, just reload level 1 or go to level2
                switch (mScene.mName) {
                    case "level1": { GotoLevel2(mScene.mGameApp); break; }
                    case "level2": { GotoFreeRoam(mScene.mGameApp); break; }
                    default: {
                        // Should never get here
                        assert(false, "No completion action defined for scene "~mScene.mName);
                        break;
                    }
                }
                // mLevelCompleteTimer = 60;
            }
            return;
        }

        mInventory = mPlayerScript.mInventory;

        if (CheckGoals(mInventory)) {
            writeln(CheckGoals(mInventory));
            Complete(mScene);
        }
    }

    bool CheckGoals(int[string] inventory) {
        foreach (crop, needed; mGoals) {
            if (crop == "default") continue;
            if (!(crop in inventory)) return false;
            if (inventory[crop] < needed) return false;
        }
        return true;
    }

    void Complete(Scene scene) {
        if (mCompleted) return;
        mCompleted = true;

        writeln("Objective complete!");
        
        mPlayerScript.mLevelCompletePopup.Display();
    }
}