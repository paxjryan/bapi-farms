/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

module scenes.menu_config;

import bindbc.sdl;
import std.json;
import std.stdio;
import std.algorithm;
import engine_config;
import ui_element;
import resourcemanager;

/// Helper to get float from JSON (handles both integer and float)
float getFloat(JSONValue val) {
    try {
        return val.floating;
    } catch (JSONException) {
        return cast(float)val.integer;
    }
}

/// Parse color array from JSON
SDL_Color parseColor(JSONValue colorArray) {
    auto arr = colorArray.array;
    return SDL_Color(
        cast(ubyte)arr[0].integer,
        cast(ubyte)arr[1].integer,
        cast(ubyte)arr[2].integer,
        cast(ubyte)arr[3].integer
    );
}

/// Load menu configuration from JSON
JSONValue loadMenuConfig(string configPath = "./assets/menu_config.json") {
    auto file = File(configPath, "r");
    auto jsonContent = file.byLine.joiner("\n");
    return parseJSON(jsonContent);
}

/// Create title UI element from config
UIElement createMenuTitle(SDL_Renderer* renderer, JSONValue titleConfig) {
    float spriteX = getFloat(titleConfig["spriteX"]);
    float spriteY = getFloat(titleConfig["spriteY"]);
    float spriteWidth = getFloat(titleConfig["spriteWidth"]);
    float spriteHeight = getFloat(titleConfig["spriteHeight"]);
    float scaleFactor = getFloat(titleConfig["scaleToHeight"]);
    float y = getFloat(titleConfig["y"]);
    
    float targetHeight = SCREEN_HEIGHT * scaleFactor;
    float aspectRatio = spriteWidth / spriteHeight;
    float targetWidth = targetHeight * aspectRatio;
    float xPos = (SCREEN_WIDTH - targetWidth) / 2.0f;
    
    UIElement titleElement = new UIElement(renderer, SDL_Color(0, 0, 0, 0), SDL_FRect(xPos, y, targetWidth, targetHeight));
    titleElement.SetUIElementTexture(titleConfig["spriteSheet"].str ~ "Sprite", SDL_FRect(spriteX, spriteY, spriteWidth, spriteHeight));
    return titleElement;
}

/// Create background UI element from config
UIElement createMenuBackground(SDL_Renderer* renderer, JSONValue config) {
    auto bg = config["background"];
    float spriteX = getFloat(bg["spriteX"]);
    float spriteY = getFloat(bg["spriteY"]);
    float spriteWidth = getFloat(bg["spriteWidth"]);
    float spriteHeight = getFloat(bg["spriteHeight"]);
    float scaleFactor = getFloat(bg["scaleToHeight"]);
    
    float targetHeight = SCREEN_HEIGHT * scaleFactor;
    float aspectRatio = spriteWidth / spriteHeight;
    float targetWidth = targetHeight * aspectRatio;
    float xPos = (SCREEN_WIDTH - targetWidth) / 2.0f;
    float yPos = (SCREEN_HEIGHT - targetHeight) / 2.0f;
    
    UIElement background = new UIElement(renderer, SDL_Color(0, 0, 0, 0), SDL_FRect(xPos, yPos, targetWidth, targetHeight));
    background.SetUIElementTexture(bg["spriteSheet"].str ~ "Sprite", SDL_FRect(spriteX, spriteY, spriteWidth, spriteHeight));
    return background;
}

/// Calculate button dimensions and centered X position
struct ButtonLayout {
    float width;
    float height;
    float x;
}

ButtonLayout calculateButtonLayout(JSONValue buttonTemplate) {
    float buttonHeight = getFloat(buttonTemplate["height"]);
    float buttonAspectRatio = getFloat(buttonTemplate["spriteWidth"]) / getFloat(buttonTemplate["spriteHeight"]);
    float buttonWidth = buttonHeight * buttonAspectRatio;
    float buttonX = (SCREEN_WIDTH - buttonWidth) / 2.0f;
    return ButtonLayout(buttonWidth, buttonHeight, buttonX);
}

/// Create a button from config
UIElement createMenuButton(SDL_Renderer* renderer, JSONValue buttonConfig, JSONValue buttonTemplate, 
                           ButtonLayout layout, void function(void*) clickHandler) {
    string text = buttonConfig["text"].str;
    float y = getFloat(buttonConfig["y"]);
    
    float spriteX = getFloat(buttonTemplate["spriteX"]);
    float spriteY = getFloat(buttonTemplate["spriteY"]);
    float spriteW = getFloat(buttonTemplate["spriteWidth"]);
    float spriteH = getFloat(buttonTemplate["spriteHeight"]);
    
    int fontSize = cast(int)getFloat(buttonTemplate["textFontSize"]);
    SDL_Color textColor = parseColor(buttonTemplate["textColor"]);
    float textWidthPercent = getFloat(buttonTemplate["textWidthPercent"]);
    
    float textHeight = fontSize * 1.2f;
    float textYOffset = (layout.height - textHeight) / 2.0f;
    float textWidth = layout.width * textWidthPercent;
    float textXOffset = (layout.width - textWidth) / 2.0f;
    
    UIElement button = new UIButton(renderer, SDL_FRect(layout.x, y, layout.width, layout.height), text, fontSize);
    button.SetUIElementTexture(buttonTemplate["spriteSheet"].str ~ "Sprite", 
        SDL_FRect(spriteX, spriteY, spriteW, spriteH));
    button.SetUIElementText(text, textColor,
        ResourceManager.LoadFontResource("scoreFont", fontSize),
        SDL_FRect(layout.x + textXOffset, y + textYOffset, textWidth, textHeight));
    button.SetOnClickHandler(clickHandler);
    return button;
}

