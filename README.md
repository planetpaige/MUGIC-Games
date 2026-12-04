# MUGIC Games+ Capstone


A 3D co-op cooking game with MUGIC motion and gesture controls. You play as two goblins sharing a trench coat, each with different kitchen tasks. To finish a dish, you’ll need to communicate clearly and coordinate your actions.


## Problem Statement


Many games rely on precise button presses, fine motor control, and on-screen cues. These requirements can make it harder for older adults, young children, and players with motor disabilities to play together. Players who are blind or have low vision face additional barriers when instructions and feedback are available only on screen.


## How Might We?


How might we use MUGIC’s motion-based interaction to help older adults and young children with different movement abilities enjoy collaborating through play?


## Project Goals


- Explore cooking gestures that players with different movement abilities can perform comfortably.
- Give each player a distinct kitchen role so they can practice communicating and coordinating across generations.
- Explore spoken instructions and audio feedback to reduce reliance on visual cues.


## Tools and Assets


- **Godot** for game development. Our non-informatics members have, on average, more experience with Godot than Unity. Also, Godot is known for being beginner-friendly, which is helpful when our three informatics members have zero experience in any game engine. 
- **GDScript** as the coding language. GDScript is the native language for Godot. C# has Godot support, but not only one of our team members has C# experience. 
- **Git** for version control
- **Unity Asset Store** for 3D models
  - [Low Poly Kitchen Furniture](https://assetstore.unity.com/packages/3d/props/interior/low-poly-kitchen-furniture-405774)
- [**BLE Godot Plugin**](https://github.com/Fantety/GDBLE) to help handle connecting the MUGIC devices to the Godot application. It’s easier and faster to use an existing plugin and API to handle connection than it is to code it from scratch ourselves. 
- **2D/3D Artstyle/assets** for the game, with UI elements and some game sprites being in 2D, while the kitchen environment being in 3D. Making our own kitchen assets is too time consuming, so it’s easier to import a kitchen. The kitchen is 3D because it’s easier to convey motion through space in a 3D scene, as opposed to with 2D images, especially when the station screens themselves look fairly flat. It’s hard to find specific 3D assets for all the specific ingredients and recipes we need, so we plan to have some 2D sprites as well. If we can’t find 3D assets for all the recipes, we’ll have them in 2D. The same goes for the ingredients. Even though making our own 2D sprites is time consuming, each sprite shouldn’t take too long given our members’ experience with 2D. 


## Project Partner


- **Mari Kimura**, Founder of MUGIC Motion.


## Capstone Team Members


- **Paige Townsend**,
- **Tracy Vo**,
- **Nisha Patel**,
- **Kris Chen**,
- **Joy Yang**