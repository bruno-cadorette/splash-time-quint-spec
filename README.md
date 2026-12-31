# splash-time-quint-spec

A [Quint](https://quint-lang.org) specification of the *Bluey Splash Time* board game, written from its rule sheet. This is an unofficial, personal project.

`splash_time.qnt` holds two modules:

- `game_setup`: the board and the number of players
- `splash_time`: the rules, the properties and the test scenarios

The rule sheet leaves a few cases open. The choices made for them are numbered H1 to H7 at the top of the file.

## Requirements

- Quint 0.34 or later: `npm install -g @informalsystems/quint`
- Java, for `quint verify`

## Usage

Run the test scenarios:

```sh
quint test splash_time.qnt
```

Simulate random games and check the invariants:

```sh
quint run splash_time.qnt --max-steps=80
```

Check the invariants in every reachable state:

```sh
quint verify splash_time.qnt --backend=tlc
```

Check the temporal properties:

```sh
quint verify splash_time.qnt --backend=tlc --temporal=tokenUsedOnce,neverStuck,onlyActivePawnMoves
```

`quint verify` takes more than ten minutes with 4 players. For a quick check, set `PLAYER_COUNTS` to `Set(2, 3)` in `game_setup`.

## What is checked

| Property | Meaning |
| --- | --- |
| `singleWinner` | The winner is on the logo, alone, and nobody gets there before the end |
| `validPositions` | Every pawn is between the start and the finish |
| `validFaucet` | A faucet always has one or two presses or clicks left |
| `tokenUsedOnce` | A used token never comes back |
| `neverStuck` | Either an action is possible, or someone has won |
| `onlyActivePawnMoves` | Only the active player's pawn can move |
