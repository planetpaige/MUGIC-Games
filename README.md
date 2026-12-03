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

## Technology Choices and Assets

- **Godot** is our game engine. It’s free and open source, and its scene editor gives the team an approachable way to get started and quickly iterate on the kitchen and cooking interactions.
- **GDScript** is our primary programming language. Its integration with Godot’s scenes, nodes, and signals lets us wire up and test gameplay, UI, and controller input in the same editor.
- **GDBLE** is the open-source plugin we use to discover and connect to MUGIC controllers over Bluetooth Low Energy. It lets us subscribe to sensor notifications and receive motion data directly in Godot.
- **Open Sound Control (OSC)** is the format used by the controller’s motion messages. The project decodes those messages in GDScript and passes the values to `MugicParser`, which turns them into motion data the game can use.
- **Git** tracks changes and lets team members work on different parts of the project in parallel.
- **Unity Asset Store** provides 3D models so we can prototype the kitchen without modeling every asset from scratch. [Low Poly Kitchen Furniture](https://assetstore.unity.com/packages/3d/props/interior/low-poly-kitchen-furniture-405774)

### Plugin Links

| Plugin | Purpose | Source |
| --- | --- | --- |
| GodOSC | Godot plugin for parsing OSC packets. The current project uses its own GDScript parser. | [GodOSC on GitHub](https://github.com/dfcompose/godOSC) |
| GDBLE | Handles Bluetooth Low Energy connections and subscribes to sensor notifications. | [GDBLE on GitHub](https://github.com/Fantety/GDBLE) |

## Project Partner

- **Mari Kimura**, Founder of MUGIC Motion,

## Capstone Team Members

- **Paige Townsend**,
- **Tracy Vo**,
- **Nisha Patel**,
- **Kris Chen**,
- **Joy Yang**,
