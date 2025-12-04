/// @file: scripts/crop_script.d
module scripts.crop_script;

import components.script_component;
import gameapplication;
import crops.crop;
import crops.croptype;

class CropScript : ScriptComponent {
    private Crop mCrop;

    this(Crop crop) {
        super(crop);  // Call ScriptComponent constructor
        mCrop = crop;
    }

    override void Update(float deltaTime) {
        // Simple growth update
        mCrop.UpdateGrowth();

        // Optionally: handle animation update here
    }
}