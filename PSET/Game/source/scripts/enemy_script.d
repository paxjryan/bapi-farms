/// @file: scripts/enemyscript.d
module scripts.enemy_script;

import components.script_component;
import gameapplication;
import enemies.enemy;
import enemies.enemytype;
import gameapplication;

class EnemyScript : ScriptComponent {
    private Enemy mEnemy;
    private MobType mMobType;
    private GameApplication app;

    this(Enemy enemy, MobType type, GameApplication application) {
        super(enemy);
        mEnemy = enemy;
        mMobType = type;
        app = application;
    }

    override void Update() {
        // Example: simple movement logic (random or towards crops/player)
        Move();

        // Check collisions or interactions
        if(mMobType == MobType.Bothersome || mMobType == MobType.Hostile) {
            DamageCrops(app);
        }
        if(mMobType == MobType.Hostile) {
            DamagePlayer(app);
        }
    }

    private void Move() {
        // TODO: implement movement AI
    }

    private void DamageCrops(GameApplication app) {
        // TODO: find crops near this enemy and reduce their health/growth
    }

    private void DamagePlayer(GameApplication app) {
        // TODO: reduce player's health if near
    }
}