// Quint spec of the "Bluey Splash Time" board game, based on its rule sheet.
//
// This file cannot run by itself: COLORS, BOARD and PLAYER_COUNT get their values from
// a setup.
//
//   quint test   splash_time_test.qnt                   concrete scenarios
//   quint run    game_setup.qnt --max-steps=80          random simulation + invariants
//   quint verify game_setup.qnt --backend=tlc           every reachable state, with 2 players
//   ... --main=three_players                            the same, with 3 players
//   ... --temporal=tokenUsedOnce,neverStuck,onlyActivePawnMoves
//                                                       the temporal properties, with TLC
//
// The "invariant" and "observation" keywords need Quint 0.34 or later.
// With an older version: replace them with "val" and pass --invariants <names>.
//
// CONFIRMED INTERPRETATIONS: what the rule sheet leaves out or leaves unclear.
//
//   H1  No space of the rolled color is left before the logo: the pawn goes to the logo, so the
//       player wins.
//   H2  Bluey can only shake when the Star faucet is turned, never with the Drop faucet.
//   H3  As soon as Bluey shakes, the remaining clicks are cancelled and the turn ends.
//       The click that calms her down is implicit: it is part of "getSplashed", takes no die
//       roll, and cannot set her off again.
//   H4  The player CHOOSES whether to use their token, once per game. If they would rather keep
//       it, their pawn goes back to Start, as if they had none left.
//   H5  A leader who rolls a Drop moves one space ahead of themselves.
//   H6  Several pawns can share a space, anywhere. So a pawn moves to the next space of the
//       rolled color, occupied or not (the sheet says "first free space").
//
// SETTLED BY THE RULE SHEET
//
//   H7  A player wins on reaching the logo, without touching the faucets: that space has no symbol.

// What a board is made of. Setups need it to describe theirs.
//
// "c" is a type variable, like in Haskell: each setup defines its own type for the colors.
module splash_types {

  type Faucet = Drop | Star
  type Effect = { faucet: Faucet, times: int }

  type Space[c] =
    | Logo                                // Start and finish: no color, no faucet
    | ColorSpace({ color: c, effect: Effect })

  pure def drop(color: c, n: int): Space[c] =
    ColorSpace({ color: color, effect: { faucet: Drop, times: n } })

  pure def star(color: c, n: int): Space[c] =
    ColorSpace({ color: color, effect: { faucet: Star, times: n } })

  pure def hasColor(space: Space[c], color: c): bool =
    match space {
      | ColorSpace(s) => s.color == color
      | Logo => false
    }
}

// The rules of the game.
module splash_time {
  import splash_types.*

  // -------------------------------------------------------------- Constants

  // The die has one face for each color, plus a Drop and a Star.
  const COLORS: Set[c]

  // It must start with the logo. It is a loop: after the last space comes the logo again.
  const BOARD: List[Space[c]]

  const PLAYER_COUNT: int

  // A position counts the spaces walked since the logo, so START and FINISH are both the logo,
  // one lap apart.
  pure val START = 0
  pure val LAST = BOARD.length() - 1
  pure val FINISH = BOARD.length()

  pure def spaceAt(position: int): Space[c] = BOARD[position % BOARD.length()]

  // ------------------------------------------------------------------ Types

  type Player = int
  type Face[c] = ColorFace(c) | DropFace | StarFace

  type Phase =
    | RollDie
    | AtFaucet(Effect)                    // "times" = presses or clicks still to do
    | BlueyShaking
    | Won(Player)                         // final state: this player has won

  // Player 0 is the youngest, then going left.
  pure val PLAYERS: Set[Player] = 0.to(PLAYER_COUNT - 1)

  pure val FACES: Set[Face[c]] = COLORS.map(c => ColorFace(c)).union(Set(DropFace, StarFace))

  pure def minimum(s: Set[int], default: int): int =
    s.fold(default, (m, x) => if (x < m) x else m)

  pure def maximum(s: Set[int], default: int): int =
    s.fold(default, (m, x) => if (x > m) x else m)

  // ------------------------------------------------------------------ State

  type State = {
    positions: Player -> int,             // START, 1 to LAST, or FINISH
    tokens: Set[Player],                  // players who have not used their token yet
    turn: Player,
    phase: Phase,
  }

  // A single variable: "{ ...state, turn: 2 }" copies the state and only changes "turn".
  var state: State

  def position(p: Player): int = state.positions.get(p)
  val activePosition: int = position(state.turn)
  val leaderPosition: int = maximum(PLAYERS.map(p => position(p)), START)

  val gameOver: bool =
    match state.phase {
      | Won(_) => true
      | _ => false
    }

  // Presses or clicks still to do on a faucet, 0 if it is not in use.
  def clicksLeft(faucet: Faucet): int =
    match state.phase {
      | AtFaucet(e) => if (e.faucet == faucet) e.times else 0
      | _ => 0
    }

  // Spaces of a color ahead of the active player, occupied or not (H6).
  def spacesAhead(color: c): Set[int] =
    (activePosition + 1).to(LAST).filter(i => spaceAt(i).hasColor(color))

  // The next space of that color, or the logo if there is none left (H1).
  def destination(color: c): int = minimum(spacesAhead(color), FINISH)

  // Pure functions: they take a state and return a new one.
  pure def movePawn(s: State, target: int): State =
    { ...s, positions: s.positions.set(s.turn, target) }

  pure def nextPlayer(s: State): State =
    { ...s, turn: (s.turn + 1) % PLAYER_COUNT, phase: RollDie }

  // --------------------------------------------------------------- Actions

  action init =
    state' = {
      positions: PLAYERS.mapBy(_ => START),
      tokens: PLAYERS,
      turn: 0,
      phase: RollDie,
    }

  // Puts the active pawn on a space. Landing on the logo wins the game (H7).
  action advanceTo(target: int): bool =
    state' = {
      ...movePawn(state, target),
      phase: match spaceAt(target) {
        | Logo => Won(state.turn)
        | ColorSpace(s) => AtFaucet(s.effect)
      },
    }

  action rollDie(face: Face[c]): bool = all {
    state.phase == RollDie,
    FACES.contains(face),
    match face {
      | ColorFace(color) => advanceTo(destination(color))
      | DropFace => advanceTo(leaderPosition + 1)
      // the pawn does not move: a single click
      | StarFace => state' = { ...state, phase: AtFaucet({ faucet: Star, times: 1 }) }
    },
  }

  // ONE press or ONE click, without a splash.
  action useFaucet(faucet: Faucet): bool = all {
    clicksLeft(faucet) > 0,
    state' =
      if (clicksLeft(faucet) == 1) nextPlayer(state)
      else { ...state, phase: AtFaucet({ faucet: faucet, times: clicksLeft(faucet) - 1 }) },
  }

  // Bluey can shake at any click of the Star faucet, never with the Drop faucet (H2).
  action blueyShakes: bool = all {
    clicksLeft(Star) > 0,
    state' = { ...state, phase: BlueyShaking },
  }

  // Bluey has shaken. Three cases (H4):
  //   - the player has their token and uses it: their pawn stays where it is;
  //   - they have their token but keep it: their pawn goes back to Start;
  //   - they have no token left: "useToken" can only be false, back to Start.
  action getSplashed(useToken: bool): bool = all {
    state.phase == BlueyShaking,
    useToken implies state.tokens.contains(state.turn),
    state' = nextPlayer(
      if (useToken) { ...state, tokens: state.tokens.exclude(Set(state.turn)) }
      else movePawn(state, START)
    ),
  }

  // The game is over: nothing changes anymore. This is for Apalache, which would otherwise take
  // the end for a deadlock. Allowed ONLY once a player has won, so it never hides a real one.
  action stayFinished: bool = all {
    gameOver,
    state' = state,
  }

  action step = any {
    { nondet face = FACES.oneOf()
      rollDie(face) },
    useFaucet(Drop),
    useFaucet(Star),
    blueyShakes,
    { nondet useToken = Set(true, false).oneOf()
      getSplashed(useToken) },
    stayFinished,
  }

  // ------------------------------------ Invariants: must ALWAYS be true

  // If a player has won, they are on the logo, alone. Otherwise, nobody is there yet.
  invariant singleWinner =
    match state.phase {
      | Won(winner) => PLAYERS.filter(p => position(p) == FINISH) == Set(winner)
      | _ => PLAYERS.forall(p => position(p) != FINISH)
    }

  invariant validPositions =
    PLAYERS.forall(p => START <= position(p) and position(p) <= FINISH)

  invariant validFaucet =
    match state.phase {
      | AtFaucet(e) => e.times == 1 or e.times == 2
      | _ => true
    }

  // ------- Temporal properties: about what happens next, not a single state

  // "Only once": a player who no longer has their token never gets it back.
  temporal tokenUsedOnce =
    PLAYERS.forall(p =>
      always(not(state.tokens.contains(p)) implies always(not(state.tokens.contains(p)))))

  // The game never gets stuck: either an action is possible, or someone has won.
  // TLC only: Apalache and "quint run" do not support "enabled".
  temporal neverStuck =
    always(enabled(step) or gameOver)

  // Only the active player's pawn can move. This is about a STEP: "next(...)" is the value after
  // the step, and "orKeep(..., state)" allows steps where nothing changes.
  temporal onlyActivePawnMoves =
    always(orKeep(
      PLAYERS.forall(p => p != state.turn implies next(position(p)) == position(p)),
      state))

  // ------------------------- Observations: situations that must be POSSIBLE

  // Two pawns share a space other than Start (H6).
  observation sharedSpace =
    tuples(PLAYERS, PLAYERS).exists(((a, b)) =>
      a != b and position(a) != START and position(a) == position(b))

  // Rule H1 really matters: one of the colors has no space left ahead of the player.
  observation colorExhausted =
    state.phase == RollDie and COLORS.exists(c => spacesAhead(c) == Set())

  // A player still on Start can win in a single roll: the leader is on the last space, and the
  // Drop face puts them right in front of the leader.
  observation comebackPossible =
    state.phase == RollDie and activePosition == START and leaderPosition == LAST

  // The player has a real choice to make: they still have their token and something to lose.
  observation tokenChoice =
    state.phase == BlueyShaking and state.tokens.contains(state.turn) and activePosition != START

  observation gameWon = gameOver

  // --------------------------- Requirements: what every setup must respect

  run logoIsFirstTest =
    assert(BOARD[0] == Logo)

  run onlyOneLogoTest =
    assert(BOARD.select(s => s == Logo).length() == 1)

  run everyColorOnBoardTest =
    assert(COLORS.forall(c => BOARD.select(s => s.hasColor(c)) != []))

  run noUnknownColorTest =
    assert(BOARD.select(s => s != Logo and not(COLORS.exists(c => s.hasColor(c)))) == [])

  run atLeastOnePlayerTest =
    assert(PLAYER_COUNT >= 1)
}
