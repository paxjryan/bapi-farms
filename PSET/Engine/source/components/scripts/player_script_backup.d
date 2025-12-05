module components.scripts.player_script_backup;

// /**
//  * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
//  * Copyright: © 2025
//  * License:  
//  */

// // module components.scripts.player_script Back-up;

// import std.stdio, std.math;

// import bindbc.sdl;

// import gameapplication, gameobject, inputmanager;
// import scene;
// import component;
// import components;

// interface ICommand {
//     void Execute();
// }

// class MoveCommand : ICommand {
//     float mDx, mDy;

//     this(GameObject player, float dx, float dy) {
//         mDx = dx;
//         mDy = dy;
//     }

//     override void Execute() {
//     }
// }

// class RotateCommand : ICommand {
//     float mDr;

//     this(GameObject player, float dr) {
//         mDr = dr;
//     }

//     override void Execute() {
//     }
// }

// class PlantCommand : ICommand {
//     GameObject mPlayer;
//     int mGridSize;

//     GameApplication* mGameApplication;

//     this(GameObject player, int gridSize, GameApplication* gameApplication) {
//         mPlayer = player;
//         mGridSize = gridSize;

//         mGameApplication = gameApplication;
//     }

//     override void Execute() {
//         TransformComponent transform = cast(TransformComponent) mPlayer.GetComponent(ComponentType.TRANSFORM);
//         if (transform is null) return;

//         float rad = (-transform.mRotation) * (PI / 180.0);

//         double dx = cos(rad) * mGridSize;
//         double dy = sin(rad) * mGridSize;


//         float targetX = transform.mRectangle.x + dx;
//         float targetY = transform.mRectangle.y + dy;

//         targetX = (floor(targetX / mGridSize) * mGridSize) + mGridSize/2;
//         targetY = (floor(targetY / mGridSize) * mGridSize) + mGridSize/2;

// // // Changes the tile
// // //====================================
// //         int[2] tile = mGameApplication.mTileMap.WorldToTile(targetX, targetY);
// //         mGameApplication.mTileMap.SetTile(1, 3, tile[0], tile[1]);
// // //====================================

// // Adds a game object to the map
// //====================================
//         GameObject plant = new GameObject("plant");
//         TransformComponent plantTransform = new TransformComponent(plant, cast(int) targetX, cast(int) targetY, mGridSize, mGridSize);
//         plant.AddComponent!(ComponentType.TRANSFORM)(plantTransform);

//         TextureComponent tex = new TextureComponent(plant, mGameApplication.mRenderer, "playerSprite");
//         plant.AddComponent!(ComponentType.TEXTURE)(tex);

//         AnimationComponent anim = new AnimationComponent(plant, mGameApplication.mRenderer, mGameApplication.mScene.mCamera, "playerAnimData");
//         plant.AddComponent!(ComponentType.ANIMATION)(anim);

//         mGameApplication.mScene.AddGameObject(plant);
// //===================================
//     }
// }

// class MovementHelper {
//     private GameObject mOwner;

//     float mVelX = 0;
//     float mVelY = 0;
//     float mAccel;
//     float mMaxSpeed;
//     float mDrag;

//     this(GameObject owner, float accel, float maxSpeed, float drag) {
//         mOwner = owner;
//         mAccel = accel;
//         mMaxSpeed = maxSpeed;
//         mDrag = drag;
//     }

//     void Move(float inputX, float inputY) {
//         float magnitude = sqrt(inputX * inputX + inputY * inputY);
//         if (magnitude > 0) {
//             inputX = inputX / magnitude * mAccel;
//             inputY = inputY / magnitude * mAccel;
//         }

//         mVelX = (mVelX + inputX) * mDrag;
//         mVelY = (mVelY + inputY) * mDrag;

//         float speed = sqrt(mVelX * mVelX + mVelY * mVelY);
//         if (speed > mMaxSpeed) {
//             mVelX = (mVelX / speed) * mMaxSpeed;
//             mVelY = (mVelY / speed) * mMaxSpeed;
//         }

//         TransformComponent transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
//         transform.SetPosition(transform.mRectangle.x + mVelX, transform.mRectangle.y + mVelY);
//     }

//     void ClampPosition(float worldWidth, float worldHeight, float screenWidth, float screenHeight) {
//         TransformComponent transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);

//         float camXBound = worldWidth/2 - screenWidth/2;
//         float camYBound = worldHeight/2 - screenHeight/2;

//         float x = transform.mRectangle.x;
//         float y = transform.mRectangle.y;

//         if (x < -camXBound){
//             x = -camXBound;
//         }
        
//         else if(x > camXBound){
//             x = camXBound;
//         }

//         if (y < -camYBound){
//             y = -camYBound;
//         }
//         else if (y > camYBound){
//             y = camYBound;
//         }

//         transform.SetPosition(x, y);
//     }
// }

// class RotationHelper {
//     private GameObject mOwner;
//     float mVelRotation = 0;
//     float mAccelRotation;
//     float mMaxRotationSpeed;
//     float mDragRotation;

//     this(GameObject owner, float accel, float maxSpeed, float drag) {
//         mOwner = owner;
//         mAccelRotation = accel;
//         mMaxRotationSpeed = maxSpeed;
//         mDragRotation = drag;
//     }

//     void Rotate(float input) {
//         mVelRotation += input * mAccelRotation;

//         mVelRotation *= mDragRotation;

//         if (mVelRotation > mMaxRotationSpeed){
//             mVelRotation = mMaxRotationSpeed;
//         }
//         else if (mVelRotation < -mMaxRotationSpeed){
//             mVelRotation = -mMaxRotationSpeed;
//         }

//         TransformComponent transform = cast(TransformComponent)mOwner.GetComponent(ComponentType.TRANSFORM);
//         if (transform !is null){
//             transform.RotateBy(mVelRotation);
//         }
//     }
// }

// class PlayerInputHandler {
//     private PlayerScript mPlayer;

//     private float mPlantCooldown = 1; 
//     private float mPlantTimer = 0;


//     this(PlayerScript player) {
//         mPlayer = player;
//     }

//     ICommand[] HandleInput() {
//         InputManager.UpdateInputState();

//         ICommand[] commands;

//         if (mPlantTimer > 0)
//             mPlantTimer -= 1;

//         if (InputManager.IsPressed(SDL_SCANCODE_W)) commands ~= mPlayer.mMoveUp;
//         if (InputManager.IsPressed(SDL_SCANCODE_S)) commands ~= mPlayer.mMoveDown;
//         if (InputManager.IsPressed(SDL_SCANCODE_A)) commands ~= mPlayer.mMoveLeft;
//         if (InputManager.IsPressed(SDL_SCANCODE_D)) commands ~= mPlayer.mMoveRight;
//         if (InputManager.IsPressed(SDL_SCANCODE_LEFT)) commands ~= mPlayer.mRotateLeft;
//         if (InputManager.IsPressed(SDL_SCANCODE_RIGHT)) commands ~= mPlayer.mRotateRight;
//         if (InputManager.IsPressed(SDL_SCANCODE_SPACE) && mPlantTimer <= 0) {
//             commands ~= mPlayer.mPlantCommand;
//             mPlantTimer = mPlantCooldown;
//         }
//         return commands;
//     }
// }

// class PlayerScript : ScriptComponent {  
//     ICommand mMoveUp;
//     ICommand mMoveDown;
//     ICommand mMoveLeft;
//     ICommand mMoveRight;

//     ICommand mRotateLeft;
//     ICommand mRotateRight;

//     ICommand mPlantCommand;

//     PlayerInputHandler mInputHandler;
//     MovementHelper mMovementHelper;
//     RotationHelper mRotationHelper;

//     this(GameObject owner) {
//         super(owner);

//         mMoveUp = new MoveCommand(owner, 0, 1);
//         mMoveDown = new MoveCommand(owner, 0, -1);
//         mMoveLeft = new MoveCommand(owner, -1, 0);
//         mMoveRight = new MoveCommand(owner, 1, 0);

//         mRotateLeft = new RotateCommand(owner, -1);
//         mRotateRight = new RotateCommand(owner, 1);

//         mInputHandler = new PlayerInputHandler(this);
//         mMovementHelper = new MovementHelper(owner, 2, 8, .9);
//         mRotationHelper = new RotationHelper(owner, 2, 8, .6);
//     }

//     override void Update(GameApplication* app) {
//         if (mPlantCommand is null){
//             mPlantCommand = new PlantCommand(mOwner, 64, app);
//         }
//         float inputX = 0;
//         float inputY = 0;
//         float rotationInput = 0;

//         ICommand[] commands = mInputHandler.HandleInput();
//         foreach(command; commands) {
//             MoveCommand move = cast(MoveCommand) command;
//             if (move !is null) {
//                 inputX += move.mDx;
//                 inputY += move.mDy;
//             }

//             RotateCommand rotate = cast(RotateCommand) command;
//             if (rotate !is null) {
//                 rotationInput += rotate.mDr;
//             }

//             PlantCommand plant = cast(PlantCommand) command;
//             if (plant !is null){
//                 plant.Execute();
//             }
//         }
//         mMovementHelper.Move(inputX, inputY);
//         mMovementHelper.ClampPosition(WORLD_WIDTH, WORLD_HEIGHT, SCREEN_WIDTH, SCREEN_HEIGHT);
//         mRotationHelper.Rotate(rotationInput);
//     }
// }
