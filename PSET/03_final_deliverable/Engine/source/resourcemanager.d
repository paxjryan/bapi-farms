/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module resourcemanager;

import bindbc.sdl;
import std.stdio;

import engine_config;
import sdl_abstraction;

import sound;

/// Resource manager struct with static members to handle resource loading.
struct ResourceManager {
    /// Load a texture resource with a certain name (resourceName~"Sprite").
    static SDL_Texture* LoadTextureResource(string resourceName, SDL_Renderer* renderer) {
        import std.string;
        const char* filepath = mResourceNames[resourceName].toStringz;
        resourceName.writeln;

        if (filepath !in mTextureResourceMap) {
            SDL_Surface* mSurface = SDL_LoadBMP(filepath);
            SDL_Texture* mTexture = SDL_CreateTextureFromSurface(renderer, mSurface);
            SDL_DestroySurface(mSurface);
            // Set texture scale mode to nearest neighbor for pixel-perfect rendering
            SDL_SetTextureScaleMode(mTexture, SDL_SCALEMODE_NEAREST);
            mTextureResourceMap[filepath] = mTexture;
        }
    
        return mTextureResourceMap[filepath];
    }

    /// Load a font resource with a certain name (resourceName~"Font"), with a certain font size.
    static TTF_Font* LoadFontResource(string resourceName, int fontSize) {
        import std.string;
        
        // Check if TTF is loaded before attempting to use it
        if (!isTTFLoaded()) {
            writeln("error: TTF library not loaded, cannot load font resource: ", resourceName);
            return null;
        }
        
        const char* filepath = mResourceNames[resourceName].toStringz;

        if (filepath !in mFontResourceMap) {
            TTF_Font* font = TTF_OpenFont(filepath, fontSize);
            if (font is null) {
                writeln("error loading UI font: ", filepath);
            }
            mFontResourceMap[filepath] = font;
        }
        return mFontResourceMap[filepath];
    }

    /// Load a sound resource with a certain name (resourceName~"Sound"). Instantiates a new Sound, which can be played with sound.PlaySound().
    static Sound* LoadSoundResource(string resourceName) {
        import std.string;
        const char* filepath = mResourceNames[resourceName].toStringz;

        if (filepath !in mSoundResourceMap) {
            Sound snd = Sound(mResourceNames[resourceName]);
            mSoundResourceMap[filepath] = &snd;
        }
        return mSoundResourceMap[filepath];
    }

    /// Parse a JSON file located at assetJsonFilepath to load all asset filepaths into mResourceNames dictionary.
    static void LoadAssetsFromJson(string assetJsonFilepath) {
        import std.json;
		import std.algorithm;

		// copied from pset01
		auto myFile = File(assetJsonFilepath, "r");
		auto jsonFileContents = myFile.byLine.joiner("\n");
		auto j = parseJSON(jsonFileContents);

        auto windowSize = j["WindowSize"];
        SCREEN_WIDTH = cast(int)windowSize[0].integer;
        SCREEN_HEIGHT = cast(int)windowSize[1].integer;

        foreach(string name, JSONValue filepath; j["Sprites"].object) {
            mResourceNames[name~"Sprite"] = filepath.str;
        }

        foreach(string name, JSONValue filepath; j["AnimationData"].object) {
            mResourceNames[name~"AnimData"] = filepath.str;
        }

        foreach(string name, JSONValue filepath; j["Sounds"].object) {
            mResourceNames[name~"Sound"] = filepath.str;
        }

        foreach(string name, JSONValue filepath; j["Fonts"].object) {
            mResourceNames[name~"Font"] = filepath.str;
        }
    }

    /// Returns the filepath associated with a resource from asset json file.
    static string GetFilepathForResource(string resourceName) {
        return mResourceNames[resourceName];
    }

    /// Dictionary mapping resource names to filepaths
    static string[string] mResourceNames;

    private:
    static SDL_Texture*[const char*] mTextureResourceMap;
    static TTF_Font*[const char *] mFontResourceMap;
    static Sound*[const char *] mSoundResourceMap;
}