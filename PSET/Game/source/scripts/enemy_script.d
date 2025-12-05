/// @file: scripts/enemyscript.d
module scripts.enemy_script;

import components.script_component;
import gameapplication;
import enemies.enemy;
import enemies.enemytype;
import crops.crop;
import crops.croptype;
import gameobject;
import std.math;
import std.random;
import components.transform_component;
import component;
import scripts.player_script;
import std.stdio; // DEBUG

enum float VISION_RADIUS = 10.0;

class EnemyScript : ScriptComponent {
    private Enemy mEnemy;
    private MobType mMobType;
    private GameApplication app;
    private double wanderTimer = 0.0;
    private double wanderDuration = 0.0;
    private float dirX = 0, dirY = 0;
    private GameObject target = null;

    this(Enemy enemy, MobType type, GameApplication application) {
        super(cast(GameObject)enemy);
        mEnemy = enemy;
        mMobType = type;
        app = application;
    }

    override void Update(float deltaTime) {
        // DeltaTime for frame-independent movement (approx)

        // Check for nearby targets if hostile
        if(mMobType == MobType.Hostile) {
            target = FindClosestTarget(app);
        }

        // Move either toward target or wander
        if(target !is null) {
            MoveTowardsTarget(target, deltaTime);
        } else {
            Wander(deltaTime);
        }

        // If on target, attack
        if(target !is null && IsAtTarget(target)) {
            AttackTarget(target);
            target = null; // stop chasing after attack
            wanderTimer = 0; // reset wander
        }
    }

    private void Wander(float deltaTime) {
        wanderTimer -= deltaTime;
        if(wanderTimer <= 0) {
            // Pick new direction
            dirX = uniform(-1.0, 1.0);
            dirY = uniform(-1.0, 1.0);
            double length = sqrt(dirX*dirX + dirY*dirY);
            if(length > 0) { dirX /= length; dirY /= length; } // normalize
            wanderDuration = uniform(2.0, 10.0);
            wanderTimer = wanderDuration;
        }

        // Move by speed * direction * dt
        float speed = mEnemy.GetType().GetSpeed();
        mEnemy.SetPosition(mEnemy.GetX() + cast(int)(dirX*speed * deltaTime * 60), mEnemy.GetY() + cast(int)(dirY*speed * deltaTime * 60));
    }

    private GameObject FindClosestTarget(GameApplication app) {
        GameObject closest = null;
        float closestDist = VISION_RADIUS;

        foreach(go; app.mScene.mSceneTree.GetGameObjects()) {
            if(go is null) continue;

            // Check crops if bothersome/hostile
            if((mMobType == MobType.Bothersome || mMobType == MobType.Hostile) &&
            is(go : crops.crop.Crop)) {

                auto crop = cast(crops.crop.Crop)go;
                float dist = mEnemy.DistanceTo(crop.GetX(), crop.GetY());
                if(dist < closestDist) {
                    closestDist = dist;
                    closest = crop;
                }
            }

            // Check player if hostile
            if(mMobType == MobType.Hostile && go.GetType() == "player") {
                float dist = mEnemy.DistanceTo((cast(TransformComponent)go.GetComponent(ComponentType.TRANSFORM)).GetX(), (cast(TransformComponent)go.GetComponent(ComponentType.TRANSFORM)).GetY());
                if(dist < closestDist) {
                    closestDist = dist;
                    closest = go;
                }
            }
        }

        return closest;
    }

    private void MoveTowardsTarget(GameObject tgt, float deltaTime) {
        float dx = (cast(TransformComponent)(tgt.GetComponent(ComponentType.TRANSFORM))).GetX() - (cast(TransformComponent)(mEnemy.GetComponent(ComponentType.TRANSFORM))).GetX();
        float dy = (cast(TransformComponent)(tgt.GetComponent(ComponentType.TRANSFORM))).GetY() - (cast(TransformComponent)(mEnemy.GetComponent(ComponentType.TRANSFORM))).GetY();
        float length = sqrt(dx*dx + dy*dy);
        if(length > 0) {
            dx /= length;
            dy /= length;
        }

        float speed = mEnemy.GetType().GetSpeed();
        mEnemy.SetPosition(
            mEnemy.GetX() + cast(int)(dx*speed*deltaTime * 60),
            mEnemy.GetY() + cast(int)(dy*speed*deltaTime * 60)
        );
    }

    private bool IsAtTarget(GameObject tgt) {
        // Consider "overlapping" if positions match or within some small tolerance
        float tol = 1.0;
        return abs(mEnemy.GetX() - (cast(TransformComponent)tgt.GetComponent(ComponentType.TRANSFORM)).GetX()) <= tol &&
            abs(mEnemy.GetY() - (cast(TransformComponent)tgt.GetComponent(ComponentType.TRANSFORM)).GetY()) <= tol;
    }

    private void AttackTarget(GameObject tgt) {
        // Check type of target
        import crops.crop;
        if(is(tgt : Crop)) {
            auto crop = cast(Crop)tgt;
            int dmg = mEnemy.GetType().GetPlantDamage();
            if(dmg > 0) {
                // Reduce crop growth or "health"
                crop.UpdateGrowth(); // or implement a Damage(int dmg) method in Crop
            }
        } else if(tgt.GetType() == "player") {
            int dmg = mEnemy.GetType().GetPlayerDamage();
            if(dmg > 0) {
                (cast(PlayerScript)tgt.GetComponent(ComponentType.SCRIPT)).TakeDamage(dmg);
            }
        }
    }
}