# Building Slave of Disco: from a first sketch to an open club

*⚠️ The game has flashing lights. Choose "Enter in gentle mode" to play without them.*

Slave of Disco is a short first-person visit to a nightclub, inspired by increpare's *Slave of God*. There is nothing to win: you follow a stripe down a hallway and see where the night goes. This is how it got here.

## November: the first club

The project started as **OpenSlaved**, a small club built with Three.js that runs in the browser. Over about ten days it grew:

- **A place to walk through:** an entrance passage, the dance floor, a restroom and a smoking room. The music turns muffled when you step away from the floor.
- **People:** dancers with their own builds, outfits and moves, a DJ mixing at the console, and someone on a bench who will share a cigarette.
- **Small gestures:** dance together, hand a stranger your glass, tap along to the beat.
- **Phones:** a touch joystick and gyro look.

## December: rebuilt in Godot

We moved the club to **Godot 4.8**, with flat low-poly dancers and a four-ink, risograph-style strobe. The old Three.js version is still kept in the repository.

The soundtrack is now generated live: a distorted acid line at 135 BPM with its own bass riff, a maraca and a dirty, echoing lead. It changes with where you are, how you dance and how much you have had to drink.

## Your own music

On a computer, the [full version](https://cangrejometralleta.github.io/openslaved/) can play another browser tab inside the club, with its video on the big screen. Phones cannot share tabs, so they can listen to the room through the microphone instead: the game finds the tempo, and lights and dancers follow. The sound is analyzed only on your phone, never recorded or sent.

## Making it easier to be in

A strobing club can easily become unpleasant, so some rules now come before any effect:

- Gentle mode keeps every room and action, without the flashes.
- We removed black strobe rays that were stuck to the camera and caused motion sickness.
- The club's screens stay free of strobe effects.
- Ceiling bars became soft light beams that never cross a screen.

## The doors are open

The game got its new name, **Slave of Disco**, and is playable here on itch.io. It is free software (GPL v3 or later), with the [source on GitHub](https://github.com/cangrejometralleta/openslaved). Generative AI was used to help create the code, visuals, sound and texts.

## Latest update

- Solid, faceted 3D hearts that light up with the club's colors when you land a beat.
- A tidier on-screen display, with one look for every panel.
- A new sustained, fuzzier lead melody that sometimes goes off on its own.

## Tell us about your night

How does it run on your phone? Does the microphone find the beat of your music? What would you like to stumble upon in the club?
