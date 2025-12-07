module components.animation_component;

import std.stdio, std.conv, std.json;
import bindbc.sdl;

import gameobject;
import component;
import components;
import engine_config;
import camera;
import resourcemanager;
import centeredRect;

// Modified from pset05, part1
/// Stores a series of frames and multiple animation sequences that can be played
class AnimationComponent : IComponent{
	/// Stores an individual animation frame for an animation
	struct Frame {
		/// Position and dimensions of frame in the sprite sheet
		SDL_FRect mRect;
		/// Animation frame duration (in number of game frames)
		float mElapsedTime;
	}

    /// Collection of all of the possible frames that are part of a sprite.
    Frame[] mFrames;
    /// Array of longs for the named sequence of an animation. 
    /// i.e. this is a map, with a name (e.g. 'walkUp') followed by frame numbers (e.g. [0,1,2,3] )
    long[][string] mFrameNumbers;

    SDL_Renderer* 		mRendererRef;
	CollisionComponent  mCollisionRef;
    TextureComponent 	mTextureRef;
    TransformComponent  mTransformRef;

	Camera*	mCamera;

    // Stateful information about the current animation sequence that is playing
	/// Name of the animation currently playing (e.g. "idle")
    string mCurrentAnimationName = "";
	/// Index of the frame currently playing, indexes into mFrames
    long mCurrentFramePlaying;
	/// What number this frame is in the sequence
	long mFrameInSequence = 0;

	/// Which axes across which the sprite should be flipped (mirrored)
	SDL_FlipMode mFlipMode = SDL_FLIP_NONE;

	void SetFlipMode(SDL_FlipMode f) { mFlipMode = f; }

    /// Hold a copy of the texture that is referenced
    this(GameObject owner, SDL_Renderer* r, Camera* camera, string animDataName) {
		mOwner = owner;
		mRendererRef = r;
		mCamera = camera;

		mCollisionRef = cast(CollisionComponent)mOwner.GetComponent(ComponentType.COLLISION);
		mTextureRef = cast(TextureComponent)mOwner.GetComponent(ComponentType.TEXTURE);
		mTransformRef = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);

		LoadMetaData(ResourceManager.GetFilepathForResource(animDataName));
    }

	/// Load animation metadata from corresponding animData.json file
    void LoadMetaData(string filename) {
		import std.json;
		import std.algorithm;

		// copied from pset01
		auto myFile = File(filename, "r");
		auto jsonFileContents = myFile.byLine.joiner("\n");
		auto j = parseJSON(jsonFileContents);

		auto format = j["format"];

		auto height = format["height"].integer;
		auto width = format["width"].integer;
		auto tileHeight = format["tileHeight"].integer;
		auto tileWidth = format["tileWidth"].integer;

		// Store list of frames in mFrames variable
		for (int y = 0; y < height; y += tileHeight) {
			for (int x = 0; x < width; x += tileWidth) {
				SDL_FRect r = SDL_FRect(x, y, cast(int)tileWidth, cast(int)tileHeight);
				Frame f;
				f.mRect = r;
				f.mElapsedTime = 1;
				mFrames ~= f;
			}
		}

		// Store sequences info in mFrameNumbers variable
		auto frames = j["frames"].object;
		foreach (key, val; frames) {
			foreach(l; val.array) {
				mFrameNumbers[key] ~= l.integer;
			}
		}

		mCurrentAnimationName = "idle";
		mCurrentFramePlaying = mFrameNumbers[mCurrentAnimationName][0];
    }
	
	/// Play the next frame in the sequence called animName, or switch to the first frame of that sequence if it was not already playing.
	void PlayAnimSequence(string animName) {
		if (animName != mCurrentAnimationName) {
			writeln();
			writeln(animName);
			writeln(mOwner.GetType());
			mCurrentAnimationName = animName;
			writeln(mFrameNumbers);
			mCurrentFramePlaying = mFrameNumbers[mCurrentAnimationName][0];

		}
	}

	/// Progress to next frame in sequence
	override void Update() {
		mFrameInSequence++;

		// wrap to beginning of animation if necessary
		if (mFrameInSequence >= mFrameNumbers[mCurrentAnimationName].length) 
			mFrameInSequence = 0;

		mCurrentFramePlaying = mFrameNumbers[mCurrentAnimationName][mFrameInSequence];
	}

    /// Play an animation based on the name of the animation sequence
    /// specified in the data file
    override void Render() {
		// Get transform component in screen space
		SDL_FRect screenRect = mCamera.WorldRectToScreen(mTransformRef);

		// The point around which to rotate the object
		SDL_FPoint rotateCenter = SDL_FPoint(mTransformRef.w/2 + mTransformRef.centerXOffset, 
											 mTransformRef.h/2 + mTransformRef.centerYOffset);

        SDL_RenderTextureRotated(
			mRendererRef, 
			mTextureRef, 
			&mFrames[mCurrentFramePlaying].mRect, 
			&screenRect, 
			mTransformRef.mRotation, 
			&rotateCenter, 
			mFlipMode
		);
		
		// dislay hitboxes, for visual debugging
		if (HITBOXES_VISIBLE) {
			// draw transform
			SDL_SetRenderDrawColor(mRendererRef,255,50,50,SDL_ALPHA_OPAQUE);
			SDL_RenderRect(mRendererRef, &screenRect);

			// draw hitbox
			SDL_FRect hitbox;
			if (mCollisionRef !is null) 
				hitbox = mCamera.WorldRectToScreen(mCollisionRef.GetHitbox);
			SDL_SetRenderDrawColor(mRendererRef,50,255,50,SDL_ALPHA_OPAQUE);
			SDL_RenderRect(mRendererRef, &hitbox);

			// draw center point of this game object
			SDL_FPoint center = mTransformRef.GetCenter();
			SDL_FRect centerRect = mCamera.WorldRectToScreen(CenteredRect(SDL_FRect(center.x-2, center.y+2, 4, 4)));
			SDL_SetRenderDrawColor(mRendererRef,50,50,255,SDL_ALPHA_OPAQUE);
			SDL_RenderRect(mRendererRef, &centerRect);

			// draw axes of world space
			SDL_SetRenderDrawColor(mRendererRef,255,255,255,SDL_ALPHA_OPAQUE);
			// x axis
			SDL_FPoint lineEndpoint1 = mCamera.WorldPointToScreen(SDL_FPoint(-1000, 0));
			SDL_FPoint lineEndpoint2 = mCamera.WorldPointToScreen(SDL_FPoint(1000, 0));
			SDL_RenderLine(mRendererRef, lineEndpoint1.x, lineEndpoint1.y, lineEndpoint2.x, lineEndpoint2.y);
			// y axis
			lineEndpoint1 = mCamera.WorldPointToScreen(SDL_FPoint(0, -1000));
			lineEndpoint2 = mCamera.WorldPointToScreen(SDL_FPoint(0, 1000));
			SDL_RenderLine(mRendererRef, lineEndpoint1.x, lineEndpoint1.y, lineEndpoint2.x, lineEndpoint2.y);
		}

		// ("playing frame: "~mCurrentFramePlaying.to!string).writeln;
		// ("hitbox height: "~hitbox.h.to!string).writeln;
    }

    override JSONValue Serialize() {
        JSONValue j = JSONValue.init;
        j["type"] = "animation";
        return j;
    }
}