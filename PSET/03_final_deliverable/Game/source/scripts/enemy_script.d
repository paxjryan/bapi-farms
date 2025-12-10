/// @file: scripts/enemyscript.d
module scripts.enemy_script;
import bindbc.sdl;

import components.script_component;
import enemies.enemy;
import enemies.enemytype;
import crops.crop;
import crops.croptype;
import gameobject;
import std.math;
import std.random;
import components.transform_component, components.animation_component;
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
    private float isHurt = -1;

    this(Enemy enemy, Scene scene) {
        super(cast(GameObject)enemy);
        mEnemy = enemy; // Note: Minor redundancy
        mScene = scene;
    }


    override void Update(float deltaTime) {
        // DeltaTime for frame-independent movement (approx)

        // Check for nearby targets if bothersome/hostile
        if(mEnemy.GetEnemyType().GetMobType() == MobType.Hostile || mEnemy.GetEnemyType().GetMobType() == MobType.Bothersome) {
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

        auto animComp = cast(AnimationComponent) mEnemy.GetComponent(ComponentType.ANIMATION);
        if (isHurt > 0){
            isHurt--;
            animComp.PlayAnimSequence("hit");

        }
        else if (isHurt == 0){
            isHurt = -1;
        }
    }
    
    void StartHurtTimer(){
        isHurt = 10;
    }

    void OnCollision(GameObject* other) {
        if (other is null) return;

        GameObject go = *other;

        if (is(go : Crop) && attackTimer <= 0 && (mEnemy.GetEnemyType().GetMobType() == MobType.Hostile || mEnemy.GetEnemyType().GetMobType() == MobType.Bothersome)) {
            auto crop = cast(Crop)go;
            AttackTarget(crop);
            attackTimer = 1.0; // reset attack timer
            return;
        } 
        if (go.GetType() == "player" && attackTimer <= 0 && (mEnemy.GetEnemyType().GetMobType() == MobType.Hostile)) {
            AttackTarget(go);
            attackTimer = 1.0; // reset attack timer
        }
    }

    private void Wander(float deltaTime) {
        wanderTimer -= deltaTime;
        if(wanderTimer <= 0) {
            dirX = uniform(-1.0, 1.0);
            dirY = uniform(-1.0, 1.0);
            double length = sqrt(dirX*dirX + dirY*dirY);

            if(length > 0) {
                dirX /= length;
                dirY /= length;
            }

            wanderDuration = uniform(2.0, 10.0);
            wanderTimer = wanderDuration;
        }

        float speed = mEnemy.GetEnemyType().GetSpeed();
        auto tc = cast(TransformComponent)mEnemy.GetComponent(ComponentType.TRANSFORM);

        float oldX = tc.GetX();
        float oldY = tc.GetY();

        tc.SetPosition(oldX + dirX * speed * deltaTime,
                    oldY + dirY * speed * deltaTime);

        auto anim = cast(AnimationComponent)mEnemy.GetComponent(ComponentType.ANIMATION);

        string animName = GetDirectionAnimName("idle", dirX, dirY);
        ApplyFlip(anim, dirX);
        anim.PlayAnimSequence(animName);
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
            if(mEnemy.GetEnemyType().GetMobType() == MobType.Hostile && go.GetType() == "player") {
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
        auto eTC = cast(TransformComponent)mEnemy.GetComponent(ComponentType.TRANSFORM);
        auto tTC = cast(TransformComponent)tgt.GetComponent(ComponentType.TRANSFORM);

        float dx = tTC.GetX() - eTC.GetX();
        float dy = tTC.GetY() - eTC.GetY();
        float length = sqrt(dx*dx + dy*dy);

        if(length > 0) {
            dx /= length;
            dy /= length;
        }

        float speed = mEnemy.GetEnemyType().GetSpeed();
        eTC.SetPosition(
            eTC.GetX() + dx * speed * deltaTime,
            eTC.GetY() + dy * speed * deltaTime
        );

        auto anim = cast(AnimationComponent)mEnemy.GetComponent(ComponentType.ANIMATION);
        string animName = GetDirectionAnimName("moving", dx, dy);
        ApplyFlip(anim, dirX);
        anim.PlayAnimSequence(animName);
    }


    private void AttackTarget(GameObject tgt) {
        auto eTC = cast(TransformComponent)mEnemy.GetComponent(ComponentType.TRANSFORM);
        auto tTC = cast(TransformComponent)tgt.GetComponent(ComponentType.TRANSFORM);

        float dx = tTC.GetX() - eTC.GetX();
        float dy = tTC.GetY() - eTC.GetY();

        float length = sqrt(dx*dx + dy*dy);
        if (length > 0) {
            dx /= length;
            dy /= length;
        }

        auto anim = cast(AnimationComponent)mEnemy.GetComponent(ComponentType.ANIMATION);
        ApplyFlip(anim, dirX);
        anim.PlayAnimSequence(GetDirectionAnimName("attack", dx, dy));

        if (is(tgt : Crop)) {
            auto crop = cast(Crop)tgt;
            int dmg = mEnemy.GetEnemyType().GetPlantDamage();
            if (dmg > 0) {
                crop.Damage(dmg);
            }
        }
        else if (tgt.GetType() == "player") {
            int dmg = mEnemy.GetEnemyType().GetPlayerDamage();
            if (dmg > 0) {
                auto script = cast(PlayerScript)(tgt.GetComponent(ComponentType.SCRIPT));
                if (script !is null) {
                    script.TakeDamage(dmg);
                }
            }
        }
    }

    private string GetDirectionAnimName(string baseName, float dx, float dy){

        bool horizontal = fabs(dx) > fabs(dy);

        string suffix;
        
        if (horizontal)
        {
            suffix = "_side";
        }
        else if (dy > 0)
        {
            suffix = "_up";
        }
        else
        {
            suffix = "_down";
        }

        return baseName ~ suffix;
    }
    private void ApplyFlip(AnimationComponent anim, float dx){
        if (dx < 0)
            anim.SetFlipMode(SDL_FLIP_HORIZONTAL);
        else
            anim.SetFlipMode(SDL_FLIP_NONE);
    }
}