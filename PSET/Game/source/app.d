/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module app;

/// Run with: 'dub'
import gameapplication;
import scene;
import scenes.level1;

/// Entry point to program
void main()
{
	GameApplication app = GameApplication("Farming sim");
	Scene firstScene = MakeLevel1Scene(app.mRenderer);
	app.SetActiveScene(firstScene);

	app.RunLoop();
}
