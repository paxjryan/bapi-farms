/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module scenetree;

import gameobject;
import component, components;

import std.stdio, std.algorithm, std.array, std.json;

/// Node class used in SceneTree. Each node has a game object and a dynamic array of children.
class TreeNode {
    TreeNode[] children;
    GameObject mGameObject;

    JSONValue Serialize() {
        JSONValue j = JSONValue.init;
        j["gameObject"] = mGameObject.Serialize;
        j["children"] = JSONValue(children.map!(o => o.Serialize()).array);
        return j;
    }
}

/// The scene tree, a hierarchy of all the game objects in the current scene.
struct SceneTree {
    this(string name) {
        mRoot = new TreeNode();
        GameObject rootGameObject = new GameObject(name); // empty GameObject as a root node
        mRoot.mGameObject = rootGameObject; 
    }

    /// Returns all game objects in the SceneTree.
    GameObject[] GetGameObjects() { 
        return mGameObjects; 
    }

    /** 
     * Returns a reference to the GameObject matching the provided id in the SceneTree.
    */
    GameObject GetGameObjectById(size_t goId, TreeNode n = null) {
        TreeNode node = GetGameObjectNodeById(goId, n);
        return node.mGameObject ? node.mGameObject : null;
    }

    /** 
     * Returns a reference to the TreeNode containing the GameObject matching the provided id.
    */
    TreeNode GetGameObjectNodeById(size_t goId, TreeNode n = null) {
        if (n is null) n = mRoot;

        if (n.mGameObject.GetID == goId) return n;

        foreach (child; n.children) {
            TreeNode r = GetGameObjectNodeById(goId, child);
            if (r !is null) return r; 
        }

        // not found
        return null;
    }

    /** 
     * Returns a reference to the first GameObject matching the provided type in the SceneTree. 
     * Most useful when there is only one object of a type.
    */
    GameObject GetGameObjectByType(string type, TreeNode n = null) {
        TreeNode node = GetGameObjectNodeByType(type, n);
        return node.mGameObject ? node.mGameObject : null;
    }

    /** 
     * Returns a reference to the TreeNode containing the first GameObject matching the provided type. 
     * Most useful when there is only one object of a type.
    */
    TreeNode GetGameObjectNodeByType(string type, TreeNode n = null) {
        if (n is null) n = mRoot;

        if (n.mGameObject.GetType == type) return n;

        foreach (child; n.children) {
            TreeNode r = GetGameObjectNodeByType(type, child);
            if (r !is null) return r; 
        }

        // not found
        return null;
    }

    /// Add a game object to the SceneTree as a child of the node whose game object matches parentId 
    /// (or under the root node, if there is no such node.)
    void AddGameObject(GameObject go, size_t parentId = 0) {
        mGameObjects ~= go;

        TreeNode n = new TreeNode();
        n.mGameObject = go;

        TreeNode parentNode = GetGameObjectNodeById(parentId);
        if (parentNode is null) parentNode = mRoot;

        parentNode.children ~= n;

        // mGameObjects.sort!((a, b) => (cast(TransformComponent)a.GetComponent(ComponentType.TRANSFORM)).y < (cast(TransformComponent)b.GetComponent(ComponentType.TRANSFORM)).y).array;
    }

    /// Remove the node from the SceneTree whose game object matches goId.
    void RemoveGameObject(size_t goId, TreeNode n = null) {
        mGameObjects = mGameObjects.filter!(go => go.GetID != goId).array;

        if (n is null) n = mRoot;

        n.children = n.children.filter!(c => c.mGameObject.GetID != goId).array;
        foreach(child; n.children) {
            RemoveGameObject(goId, child);
        }
    }

    /// Returns the number of game objects in the SceneTree.
    size_t GetSceneTreeSize(TreeNode n = null) {
        if (n is null) n = mRoot;

        size_t count = 1;
        foreach (child; n.children) {
            count += GetSceneTreeSize(child);
        }
        return count;
    }

    /// Returns a string representation of the SceneTree hierarchy, where more indented objects are children
    /// of less indented objects.
    string TreeToString(TreeNode n = null, size_t depth = 0) {
        if (n is null) n = mRoot;

        string result = "";
        for (size_t i = 0; i < depth; i++) result ~= "  ";
        result ~= n.mGameObject.GetType~"\n";
        foreach (child; n.children) {
            result ~= TreeToString(child, depth+1);
        }
        return result;
    }

    JSONValue Serialize() {
        JSONValue j = JSONValue.init;
        j["root"] = mRoot.Serialize;
        return j;
    }

    /// The root node of the SceneTree. Usually contains a dummy game object.
    TreeNode mRoot;
    /// Dynamic array of game objects (for ease iterating through all game objects.)
    GameObject[] mGameObjects;
}