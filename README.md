<h1 align="center">Disc Golf Game</h1>

<p align="center">
  A party app for the disc golf course, mainly made for playing with my friends.<br>
  Play offline on one phone, or host a room and let everyone join on their own.
</p>

<p align="center">
  <img width="250" alt="Main menu" src="https://github.com/user-attachments/assets/81a762ca-e27c-4b2b-ac4c-4d28abf0f927">
  <br>
  <sub>Main menu</sub>
</p>

## Contents

- [Spin the Wheel](#spin-the-wheel)
- [Card Game](#card-game)
- [Built with](#built-with)

---

## Spin the Wheel

A simple spinning wheel game. When playing online, players can only spin on their own turn.

### Hosting and joining

Play offline, or host a game. Hosting creates a unique room code that other players use to join.

<table align="center">
  <tr>
    <td align="center"><img width="250" alt="Wheel game menu" src="https://github.com/user-attachments/assets/bedd2668-9b73-48b1-8149-e6eb93754eac"><br><sub>Menu</sub></td>
    <td align="center"><img width="250" alt="Hosting a wheel game" src="https://github.com/user-attachments/assets/744e4e89-3bf3-49dd-981f-e9417a17895c"><br><sub>Hosting a room</sub></td>
    <td align="center"><img width="250" alt="Joining a wheel game" src="https://github.com/user-attachments/assets/63d25ff5-7dc4-48ff-8fad-81c531848b14"><br><sub>Joining with a code</sub></td>
  </tr>
</table>

### Setup

The host chooses the number of slots on the wheel, what each slot says, and one of three elimination modes:

| Mode | What happens |
| --- | --- |
| **Classic** | Slots are never removed. |
| **Shared Elimination** | When any player lands on a slot, it is removed for everyone. |
| **Per-User Pools** | Each player has their own pool, so a slot is only removed for the player who landed on it. |

<p align="center">
  <img width="250" alt="Wheel game setup" src="https://github.com/user-attachments/assets/841cfba9-1cf6-4f45-861c-5a2edcfe7e73">
  <br>
  <sub>Game setup</sub>
</p>

### Playing

<table align="center">
  <tr>
    <td align="center"><img width="250" alt="Wheel before spinning" src="https://github.com/user-attachments/assets/8fe59a45-dcaf-414a-abf8-979e519d26a6"><br><sub>Ready to spin</sub></td>
    <td align="center"><img width="250" alt="Wheel after spinning" src="https://github.com/user-attachments/assets/5ee48e7b-38c6-4ffe-93ec-c8c59f97f8b4"><br><sub>Result</sub></td>
  </tr>
</table>

---

## Card Game

Players get cards that they use on themselves or each other during the round. Offline and hosted play work the same way as in Spin the Wheel.

### Setup

<table align="center">
  <tr>
    <td align="center"><img width="250" alt="Card game setup" src="https://github.com/user-attachments/assets/1a38775f-ab8d-42f7-994b-d9a9026da786"><br><sub>Game setup</sub></td>
    <td align="center"><img width="250" alt="Starting cards" src="https://github.com/user-attachments/assets/781e3d2e-cf40-46a4-8e43-1336d23a0456"><br><sub>Starting cards</sub></td>
  </tr>
</table>

### Manage cards

Before a game starts you can change a card's rarity (how likely a player is to get it) or remove it from the pool.

<table align="center">
  <tr>
    <td align="center"><img width="250" alt="Swiping a card to change its rarity" src="https://github.com/user-attachments/assets/29045ceb-9eb0-4372-bcee-04c7207c7b81"><br><sub>Swipe to change rarity</sub></td>
    <td align="center"><img width="250" alt="Choosing a new rarity" src="https://github.com/user-attachments/assets/d803ca3f-6162-4b14-aac7-a50540181031"><br><sub>Pick the new tier</sub></td>
    <td align="center"><img width="250" alt="Swiping a card to remove it" src="https://github.com/user-attachments/assets/af1c10dd-8bae-4457-9840-05a1ad2d6b57"><br><sub>Swipe to remove</sub></td>
  </tr>
</table>

### During the round

<table align="center">
  <tr>
    <td align="center"><img width="250" alt="Introduction to the game" src="https://github.com/user-attachments/assets/d449a7d9-2404-4c14-8de8-26a352ea3de4"><br><sub>Introduction</sub></td>
    <td align="center"><img width="250" alt="Using a card on another player" src="https://github.com/user-attachments/assets/cf0ecc31-26c4-445e-84fe-03bb2bdd5f86"><br><sub>Using a card on another player</sub></td>
    <td align="center"><img width="250" alt="Cards used this hole" src="https://github.com/user-attachments/assets/dde52425-280f-4094-a879-eb8d2966a5c9"><br><sub>Cards used this hole, and when a card can be played</sub></td>
  </tr>
</table>

### Challenges

Each player gets challenges that reward them with a lower score. The host accepts or denies them at the end of the hole, and new ones are dealt halfway through the round.

<p align="center">
  <img width="250" alt="Challenges" src="https://github.com/user-attachments/assets/b6fad7ec-b667-4023-aeaf-89744dfa0062">
  <br>
  <sub>Challenges</sub>
</p>

### Hole events

Some holes have an event where every player spins a wheel to decide their throw.

<table align="center">
  <tr>
    <td align="center"><img width="250" alt="Hole event" src="https://github.com/user-attachments/assets/babc171d-ad8b-41d5-bcea-92a61aa29b6b"><br><sub>Hole event</sub></td>
    <td align="center"><img width="250" alt="Hole event wheel" src="https://github.com/user-attachments/assets/ab64cf3a-dc67-4ad7-a805-50eb989fed39"><br><sub>Spinning for a throw</sub></td>
  </tr>
</table>

### Finishing a hole

<p align="center">
  <img width="250" alt="Hole done" src="https://github.com/user-attachments/assets/a760e017-4bf0-4599-a4d1-ee838737df95">
  <br>
  <sub>Scoring the hole</sub>
</p>

---

## Built with

- Flutter and Dart
- Provider for state management
- Firebase (Cloud Firestore and anonymous authentication) for online rooms

The Firebase configuration files are not included in this repository, so online play requires your own Firebase project.
