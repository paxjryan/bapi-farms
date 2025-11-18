/**
 * Authors: Aya Kasim, Isai Melendez, Pax Ryan, Bradley Rodriguez
 * Copyright: © 2025
 * License:  
 */
module app;

/// Run with: 'dub'
import gameapplication;

/// Entry point to program
void main()
{
	GameApplication app = GameApplication("Farming sim");
	app.RunLoop();
}
