# splash-time-quint-spec

<p align="center">
  <img src="docs/game-box.jpg" alt="Back of the Bluey Splash Time game box: Bluey splashes in her bathtub, in the middle of the board" width="500">
</p>

A formal specification of the *Bluey Splash Time* board game, written in [Quint](https://quint-lang.org). It turns the game's rule sheet into a model that a computer can explore, to check that the rules hold together in every possible game.

This is an unofficial, personal project.

## The game

Two to four players race around a loop that starts and ends on the Bluey logo. In the middle, Bluey sits in a bathtub with two faucets, a Drop and a Star.

On your turn, you roll the die:

- **A color:** move to the next space of that color.
- **A Drop:** move just ahead of the leading pawn.
- **A Star:** stay where you are and turn the Star faucet once.

The space you land on tells you which faucet to use, and how many times. If Bluey shakes and splashes you, your pawn goes back to Start, unless you use your only token to stay in place. The first player back on the logo wins.

### Rule sheet

The sheet that came with the game is in French. Click a page to enlarge it.

| 1. Contents and goal | 2. Setup | 3. How to play |
| :---: | :---: | :---: |
| [![Rule sheet, page 1: contents and goal of the game](docs/rules-1-overview.jpg)](docs/rules-1-overview.jpg) | [![Rule sheet, page 2: setting up the bathtub, the board and the pawns](docs/rules-2-setup.jpg)](docs/rules-2-setup.jpg) | [![Rule sheet, page 3: playing a turn, using tokens and winning](docs/rules-3-how-to-play.jpg)](docs/rules-3-how-to-play.jpg) |

## How the spec reads the rules

The sheet leaves some cases open. These are the choices made here. The same numbers are used in the comments of `splash_time.qnt`.

| | Question | Choice |
| --- | --- | --- |
| H1 | What if no space of the rolled color is left before the logo? | The pawn goes to the logo, so the player wins |
| H2 | When can Bluey shake? | Only when the Star faucet is turned |
| H3 | What if she shakes before all the clicks are done? | The remaining clicks are cancelled and the turn ends |
| H4 | Is using the token mandatory? | No, the player chooses, once per game |
| H5 | What if the leader rolls a Drop? | They move one space ahead of themselves |
| H6 | Can pawns share a space? | Yes, anywhere, although the sheet says "first free space" |
| H7 | Is there anything to do on the logo? | No, reaching it wins the game |

## Files

- `splash_time.qnt`: the rules and the properties. The colors, the board and the number of players are constants, without a value.
- `game_setup.qnt`: the setups, which give those constants a value, like a `.cfg` file in TLA+
- `splash_time_test.qnt`: scenarios played on the real board
- `docs/`: photos of the box and the rule sheet

## Running it

You need Quint 0.34 or later (`npm install -g @informalsystems/quint`), and Java for `quint verify`.

Run the scenarios:

```sh
quint test splash_time_test.qnt
```

Simulate random games and check the invariants:

```sh
quint run game_setup.qnt --max-steps=80
```

Check the invariants in every reachable state:

```sh
quint verify game_setup.qnt --backend=tlc
```

Check the temporal properties:

```sh
quint verify game_setup.qnt --backend=tlc --temporal=tokenUsedOnce,neverStuck,onlyActivePawnMoves
```

These commands play with 2 players. For more, add `--main` with one of the setups below, for example `--main=three_players`.

## Setups

| Name | Players | Time for `quint verify` |
| --- | --- | --- |
| `game_setup` (default) | 2 | A few seconds |
| `three_players` | 3 | About a minute with the temporal properties |
| `four_players` | 4 | More than ten minutes |

To try another game, with your own colors and board, create a file next to the others:

```quint
module tiny_setup {
  import splash_types.* from "./splash_time"

  type Color = Red | Green

  import splash_time(
    COLORS = Set(Red, Green),
    BOARD = [Logo, star(Red, 1), drop(Green, 2), star(Green, 1), star(Red, 2)],
    PLAYER_COUNT = 2
  ).* from "./splash_time"
}
```

Then run `quint test` on it, to check that the setup respects what the rules expect: one logo, in first place, every color on the board, no unknown color, and at least one player.

## What is checked

Invariants, true in every state:

| Name | Meaning |
| --- | --- |
| `singleWinner` | The winner is on the logo, alone, and nobody gets there before the end |
| `validPositions` | Every pawn is between the start and the finish |
| `validFaucet` | A faucet always has one or two presses or clicks left |

Temporal properties, about how the game unfolds:

| Name | Meaning |
| --- | --- |
| `tokenUsedOnce` | A used token never comes back |
| `neverStuck` | Either an action is possible, or someone has won |
| `onlyActivePawnMoves` | Only the active player's pawn can move |

All of them hold for every possible game with 2 players (13,944 distinct states) and with 3 players (878,472).
