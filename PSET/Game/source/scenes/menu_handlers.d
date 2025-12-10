/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */

module scenes.menu_handlers;

import bindbc.sdl;
import std.stdio;
import std.process;
import std.file;
import std.path;

import gameapplication;
import scene;
import scenes.level1;
import scenes.level2;
import scenes.freeRoam;

// Static variables to track tile editor process
static Pid sTileEditorPid;
static bool sIsEditorRunning = false;

/// Get the map of handler names to handler functions
void function(void*)[string] getMenuHandlers() {
    return [
        "GotoLevel1": &GotoLevel1,
        "GotoLevelEditor": &GotoLevelEditor,
        "QuitGame": &QuitGame
    ];
}

void GotoLevel1(void* app) {
    GameApplication* gameApp = cast(GameApplication*) app;
    Scene firstScene = MakeLevel1Scene(gameApp.mRenderer, gameApp);
    gameApp.SetActiveScene(firstScene);
}

void GotoLevel2(void* app) {
    GameApplication* gameApp = cast(GameApplication*) app;
    Scene secondScene = MakeLevel2Scene(gameApp.mRenderer, gameApp);
    gameApp.SetActiveScene(secondScene);
}

void GotoFreeRoam(void* app) {
    GameApplication* gameApp = cast(GameApplication*) app;
    Scene freeRoamScene = MakeFreeRoamScene(gameApp.mRenderer, gameApp);
    gameApp.SetActiveScene(freeRoamScene);
}

void GotoLevelEditor(void* app) {
    GameApplication* gameApp = cast(GameApplication*) app;
    
    // Check if tile editor is already running
    if (sIsEditorRunning) {
        // Check if the process is still alive
        version(Windows) {
            // On Windows, check if process is still running
            import core.sys.windows.windows;
            import core.sys.windows.psapi;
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
            // On Unix, check if process is still alive
            import core.sys.posix.signal;
            import core.sys.posix.sys.types;
            import core.sys.posix.sys.wait;
            // Access the underlying process ID from the Pid struct
            pid_t pid = cast(pid_t)sTileEditorPid.processID;
            
            // First try waitpid with WNOHANG to check process status without blocking
            int status;
            pid_t waitResult = waitpid(pid, &status, WNOHANG);
            
            if (waitResult == pid) {
                // Process has ended (waitpid successfully reaped it)
                writeln("Previous tile editor process has ended, allowing new instance");
                sIsEditorRunning = false;
            } else if (waitResult == 0) {
                // Process is still running (WNOHANG returned 0 means process exists)
                writeln("Tile editor is already running");
                return;
            } else {
                // waitpid failed (process doesn't exist or was already reaped)
                // Use kill as a double-check to verify process status
                int killResult = kill(pid, 0);
                if (killResult == 0) {
                    // Process is still alive
                    writeln("Tile editor is already running");
                    return;
                } else {
                    // Process has ended or doesn't exist
                    writeln("Previous tile editor process has ended, allowing new instance");
                    sIsEditorRunning = false;
                }
            }
        }
    }
    
    writeln("TileEditCommand executing");
    
    // Use venv Python interpreter to run tile_editor.py
    // This ensures PyQt6 and other dependencies from the venv are used
    string cwd = getcwd();
    string editorRoot = buildPath(cwd, "tile_editor");

    string exePath;
    string tileEditorPath;
    version(Windows) {
        exePath = buildPath(editorRoot, "windows", "tile_editor.exe");
    }
    version(linux) {
        exePath = buildPath(editorRoot, "linux", "tile_editor");
    }
    version(OSX) {
        exePath = buildPath(cwd, "venv", "bin", "python");
        tileEditorPath = buildPath(cwd, "tile_editor.py");
    }

    string mapPath = buildPath(cwd, "assets", "maps", "default_map.json");
    version(OSX) {
        if(exists(exePath)) {
            sTileEditorPid = spawnProcess([exePath, tileEditorPath, mapPath]);
        }
        else {
            writeln("Warning: venv Python not found at ", exePath, "using system python3");
            sTileEditorPid = spawnProcess(["python3", tileEditorPath, mapPath]);
        }
    }

    else {
        // Start the editor
        sTileEditorPid = spawnProcess([exePath, mapPath]);
    }
    
    sIsEditorRunning = true;
}

void QuitGame(void* app) {
    GameApplication* gameApp = cast(GameApplication*) app;
    gameApp.mGameIsRunning = false;
}

