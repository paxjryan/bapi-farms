/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

module scenes.menu;

import bindbc.sdl;
import std.random, std.stdio;
import std.process;


import gameapplication;
import scene;
import tilemap;
import gameobject;
import engine_config;
import ui_element;
import resourcemanager;

import scripts.block_script;
import scripts.tool_script;
import enemies.enemy;
import enemies.enemytype;

import factory;
import scenes.level1;
import crops.crop;
import crops.croptype;

// Static variables to track tile editor process
static Pid sTileEditorPid;
static bool sIsEditorRunning = false;

Scene MakeMenuScene(SDL_Renderer* renderer) {
    Scene s = new Scene("menu"); 

    // Initialize factory
    Factory.mScene = s;

    // GUI elements
    UIElement startGameBut = new UIButton(renderer, SDL_FRect(300, 100, 300, 100), "Start Game", 72);
    startGameBut.SetOnClickHandler(&GotoLevel1);
    s.mUIElements ~= startGameBut;
    
    UIElement levelEditBut = new UIButton(renderer, SDL_FRect(300, 300, 300, 100), "Level Editor", 72);
    levelEditBut.SetOnClickHandler(&GotoLevelEditor);
    s.mUIElements ~= levelEditBut;
    
    UIElement quitGameBut = new UIButton(renderer, SDL_FRect(300, 500, 300, 100), "Quit Game", 72);
    quitGameBut.SetOnClickHandler(&QuitGame);
    s.mUIElements ~= quitGameBut;

    return s;
}

void GotoLevel1(void* app) {
    GameApplication* gameApp = cast(GameApplication*) app;
	Scene firstScene = MakeLevel1Scene(gameApp.mRenderer);
	gameApp.SetActiveScene(firstScene);
}

void GotoLevelEditor(void* app) {
    GameApplication* gameApp = cast(GameApplication*) app;
    // ... OPEN LEVEL EDITOR

    // Check if tile editor is already running
    if (sIsEditorRunning) {
        // Check if the process is still alive
        version(Windows) {
            // On Windows, check if process is still running
            import core.sys.windows.windows;
            import core.sys.windows.process;
            DWORD exitCode;
            HANDLE hProcess = OpenProcess(PROCESS_QUERY_INFORMATION, false, cast(DWORD)sTileEditorPid.processID);
            if (hProcess != null) {
                if (GetExitCodeProcess(hProcess, &exitCode) != 0) {
                    if (exitCode == STILL_ACTIVE) {
                        CloseHandle(hProcess);
                        writeln("Tile editor is already running");
                        return;
                    }
                }
                CloseHandle(hProcess);
            }
            // Process has ended or doesn't exist, allow new one to spawn
            sIsEditorRunning = false;
        } else {
            // On Unix, send signal 0 to check if process exists
            import core.sys.posix.signal;
            import core.sys.posix.sys.types;
            // Access the underlying process ID from the Pid struct
            pid_t pid = cast(pid_t)sTileEditorPid.processID;
            if (kill(pid, 0) == 0) {
                writeln("Tile editor is already running");
                return;
            }
            // Process has ended (errno == ESRCH) or doesn't exist, allow new one to spawn
            sIsEditorRunning = false;
        }
    }
    
    writeln("TileEditCommand executing");
    
    // Use venv Python interpreter to run tile_editor.py
    // This ensures PyQt6 and other dependencies from the venv are used
    import std.file : exists, getcwd;
    import std.path : buildPath;
    import std.process : spawnProcess;
    
    // Build paths relative to current working directory (Game/)
    string cwd = getcwd();
    string engineDir = buildPath(cwd, "..", "Engine");
    
    // Build venv Python path (platform-specific)
    string venvPython;
    version(Windows) {
        venvPython = buildPath(engineDir, "venv", "Scripts", "python.exe");
    } else {
        venvPython = buildPath(engineDir, "venv", "bin", "python");
    }
    
    // tile_editor.py is in Game/ directory, assets are in Game/assets/
    string tileEditorPath = buildPath(cwd, "tile_editor.py");
    string mapFilePath = buildPath(cwd, "assets", "maps", "default_map.json");
    
    // Use venv Python if available, otherwise fall back to system python3
    // No need to change working directory - game already runs from Game/
    if (exists(venvPython)) {
        sTileEditorPid = spawnProcess([venvPython, tileEditorPath, mapFilePath]);
    } else {
        writeln("Warning: venv Python not found at ", venvPython, ", using system python3");
        sTileEditorPid = spawnProcess(["python3", tileEditorPath, mapFilePath]);
    }
    
    sIsEditorRunning = true;
}


void QuitGame(void* app) {
    GameApplication* gameApp = cast(GameApplication*) app;
	gameApp.mGameIsRunning = false;
}