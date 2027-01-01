# Slave of Disco — Game Design

What the game is, what the player can do, and the rules behind it. How it looks is in [visual-design.md](visual-design.md) and how it sounds is in [audio-design.md](audio-design.md).

## 1. The experience

It is late, it is loud, and the floor is moving. The player loses themselves in a nightclub for a few minutes: music, flashing lights and strangers.

- **No goal.** There is nothing to win, lose or unlock, and no ending. The player leaves when they have had enough.
- **The club responds.** Music, lights, camera and crowd react to what the player does and where they stand.
- **Strangers are kind.** Every encounter is a small shared gesture: a dance, a glass, a cigarette. Nobody rejects or attacks the player.
- **Nothing is explained twice.** The room, one line of hint text and the crowd are enough to find everything.

It is inspired by *Slave of God* (increpare, 2012), but it is an independent reinterpretation. Its code, notes and drawings are its own.

## 2. A visit

1. **Entry.** The player reads the flashing lights warning and chooses gentle mode or intense strobes.
2. **Hallway.** The music is muffled. A stripe on the floor leads around the corners.
3. **Dance floor.** Sound and light open up all at once. This contrast is the most important moment of the game.
4. **Wandering.** Bar, dancers, smoking room and restroom, in any order and for as long as the player wants.

## 3. The rooms

| Room | Who is there | What the player can do |
| --- | --- | --- |
| Entrance | Nobody | Follow the stripe |
| Dance floor | 22 dancers and the DJ | Dance, tap the beat, share a glass, watch the big screen |
| Bar | Bartender and two seated guests | Order a glass, sit on the empty stool |
| Smoking room | One person on the far bench | Share a cigarette |
| Restroom | Nobody | Drink water, use the toilet, watch the small screen |

The farther the player is from the dance floor, the more muffled the music. The other rooms are places to rest.

## 4. The rules

Exact values live in `player_rules.gd`, `rhythm_rules.gd` and `club_layout.gd`. If one changes, update it here too.

### Rhythm

- A tap counts when it lands within `0.15 s` of a beat on the built-in soundtrack (`0.21 s` on shared tab or microphone music, which also adapts to steady headphone latency, allows two-beat halftime cadence, and accepts half-beats when a fast song locks below `100 BPM`). Any tap also starts dancing.
- Hitting consecutive beats builds a combo. The multiplier rises every 10 hits, from `x1` up to `x4`. It is only shown on screen: there is no score.
- Each hit adds `13%` energy; an early or late tap removes `18%` and ends the combo. Skipping a beat restarts the combo without losing energy.
- After `1.2 s` without a hit (`1.85 s` on external music), the combo ends and energy fades.
- Energy makes the lights and the music more intense. Dancing also drives the music, even without tapping.

### Drinks

- The player holds one glass at a time. It has 6 sips, and drinks are free.
- Each sip adds `22%` tipsiness, so five in a row reach the maximum.
- Tipsiness slurs and echoes the music and blurs the view. With strobes on, it also sways the camera.
- It wears off on its own in about a minute and a half. Water removes `30%` and the toilet `55%`.
- With a glass in hand, interacting with a dancer gives it to them and starts a dance together. Without one, it only starts the dance.

### Smoking

- The person on the bench lights a cigarette for the player. It lasts 6 drags, with a short pause between them.
- Walking out puts it out at the door. Another one is always available.

### Restroom

- Standing still at a sink or toilet for about a second starts the action, and so does interacting. Walking away cancels it.

### The screens

- With no video, each screen shows an Eye of Horus. It rarely blinks, and only at someone who keeps looking at it. The game never mentions this: it is a secret for people who stop and stare.

## 5. Music and the room

The club moves to the music that is playing, whatever its source: the built-in soundtrack, another browser tab on a computer, or the music around the phone. Tapping, dancing and every encounter work the same with all three. Only the built-in soundtrack also reacts to energy and tipsiness, and music heard through the microphone is never muffled by the rooms.

## 6. Safety and comfort

These limits come before any effect:

- **Always warn.** Public builds show the flashing lights warning before anything flashes. Only debug builds skip it.
- **Gentle mode is a full way to play,** not a reduced one. It keeps every room and action, turns off flashes and camera sway from drinking, and can be switched on at any time with one key or button.
- **Nothing is drawn locked to the view.** Shapes that follow the camera instead of the room cause motion sickness.
- **Screens stay clean.** Strobe effects never cover them.
- **The microphone is private.** Sound is analyzed on the device, never recorded or sent.

## 7. Adding something new

A new idea fits when most of these are true:

1. It is a small gesture that belongs in a real nightclub.
2. It works without reading instructions.
3. The music, the lights or a stranger respond to it.
4. It cannot be failed.
5. It works with keyboard, mouse and touch, and in gentle mode.
6. Its rule is a small class in `godot/core/` with its own test.

Out of scope: scores and rankings, levels, money, combat, and chat between players.
