/// @file: scripts/enemyscript.d
module scripts.enemy_script;

import components.script_component;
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
import scene;

enum float VISION_RADIUS = 400.0;

class EnemyScript : ScriptComponent {
    private Enemy mEnemy;
    private Scene mScene;
    private double wanderTimer = 0.0;
    private double wanderDuration = 0.0;
    private float dirX = 0, dirY = 0;
    private GameObject target = null;
    private float retargetTimer = 0.0;
    private float attackTimer = 0.0;

    this(Enemy enemy, Scene scene) {
        super(cast(GameObject)enemy);
        mEnemy = enemy; // Note: Minor redundancy
        mScene = scene;
    }


    override void Update(float deltaTime) {
        // DeltaTime for frame-independent movement (approx)

        // Check for nearby targets if bothersome/hostile
        if(mEnemy.GetType().GetMobType() == MobType.Hostile || mEnemy.GetType().GetMobType() == MobType.Bothersome) {
            attackTimer -= deltaTime;
            retargetTimer -= deltaTime;
            if(retargetTimer <= 0) {
                target = FindClosestTarget();
                retargetTimer = 1.0; // retarget every second
            }
            if(attackTimer <= 0) {
                attackTimer = 0.0; // stay at 0
            }
        }

        // Move either toward target or wander
        if(target !is null) {
            MoveTowardsTarget(target, deltaTime);
        } else {
            Wander(deltaTime);
        }
    }

    void OnCollision(GameObject* other) {
        if (other is null) return;

        GameObject go = *other;

        if (is(go : Crop) && attackTimer <= 0 && (mEnemy.GetType().GetMobType() == MobType.Hostile || mEnemy.GetType().GetMobType() == MobType.Bothersome)) {
            auto crop = cast(Crop)go;
            AttackTarget(crop);
            attackTimer = 1.0; // reset attack timer
            return;
        } 
        if (go.GetType() == "player" && attackTimer <= 0 && (mEnemy.GetType().GetMobType() == MobType.Hostile)) {
            AttackTarget(go);
            attackTimer = 1.0; // reset attack timer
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
        TransformComponent tc = cast(TransformComponent)(mEnemy.GetComponent(ComponentType.TRANSFORM));
        tc.SetPosition(tc.GetX() + cast(int)(dirX*speed*deltaTime), tc.GetY() + cast(int)(dirY*speed*deltaTime));
    }

    private GameObject FindClosestTarget() {
        GameObject closest = null;
        float closestDist = VISION_RADIUS;

        TransformComponent mTC = cast(TransformComponent)(mEnemy.GetComponent(ComponentType.TRANSFORM));

        foreach(go; mScene.mSceneTree.GetGameObjects()) {
            if(go is null) continue;


            // Check crops
            if(is(go : crops.crop.Crop)) {
                auto crop = cast(crops.crop.Crop)go;
                TransformComponent tc = cast(TransformComponent)(crop.GetComponent(ComponentType.TRANSFORM));
                float dist = mTC.DistanceTo(tc.GetX(), tc.GetY());
                if(dist < closestDist) {
                    closestDist = dist;
                    closest = crop;
                }
            }

            // Check player if hostile
            if(mEnemy.GetType().GetMobType() == MobType.Hostile && go.GetType() == "player") {
                TransformComponent tc = cast(TransformComponent)(go.GetComponent(ComponentType.TRANSFORM));
                float dist = mTC.DistanceTo(tc.GetX(), tc.GetY());
                if(dist < closestDist) {
                    closestDist = dist;
                    closest = go;
                }
            }
        }

        return closest;
    }

    private void MoveTowardsTarget(GameObject tgt, float deltaTime) {
        TransformComponent eTC = cast(TransformComponent)(mEnemy.GetComponent(ComponentType.TRANSFORM));
        TransformComponent tTC = cast(TransformComponent)(tgt.GetComponent(ComponentType.TRANSFORM));
        float dx = tTC.GetX() - eTC.GetX();
        float dy = tTC.GetY() - eTC.GetY();
        float length = sqrt(dx*dx + dy*dy);
        if(length > 0) {
            dx /= length;
            dy /= length;
        }

        float speed = mEnemy.GetType().GetSpeed();
        eTC.SetPosition(
            eTC.GetX() + cast(int)(dx*speed*deltaTime),
            eTC.GetY() + cast(int)(dy*speed*deltaTime)
        );
    }

    private void AttackTarget(GameObject tgt) {
        // Check type of target
        if(is(tgt : Crop)) {
            auto crop = cast(Crop)tgt;
            int dmg = mEnemy.GetType().GetPlantDamage();
            if(dmg > 0) {
                // Reduce crop growth or "health"
                crop.Damage(dmg);
            }
            return;
        } 
        if(tgt.GetType() == "player") {
            int dmg = mEnemy.GetType().GetPlayerDamage();
            if(dmg > 0) {
                auto script = cast(PlayerScript)(tgt.GetComponent(ComponentType.SCRIPT));
                if (script !is null) {
                    script.TakeDamage(dmg);
                }
            }
        }
    }
}