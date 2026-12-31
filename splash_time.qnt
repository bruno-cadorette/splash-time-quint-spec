// Quint spec of the "Bluey Splash Time" board game, based on its rule sheet.
//
//   quint test   splash_time.qnt                        concrete scenarios (the "run"s at the end)
//   quint run    splash_time.qnt --max-steps=80         random simulation + invariants
//   quint verify splash_time.qnt --backend=tlc          every reachable state, no exception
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

// What comes in the box: the board and the number of players. No rule here.
module game_setup {

  // The sheet allows 2 to 4 players. For "verify", use Set(2, 3): under a minute, versus more
  // than ten minutes with 4 players.
  pure val PLAYER_COUNTS: Set[int] = Set(2, 3, 4)

  // ------------------------------------------------------------------ Types

  type Color = LightBlue | Yellow | Navy | Orange
  type Faucet = Drop | Star
  type Effect = { faucet: Faucet, times: int }

  type Space =
    | Logo                                // Start and finish: no color, no faucet
    | ColorSpace({ color: Color, effect: Effect })

  // ------------------------------------------------------------------ Board

  pure def drop(color: Color, n: int): Space =
    ColorSpace({ color: color, effect: { faucet: Drop, times: n } })

  pure def star(color: Color, n: int): Space =
    ColorSpace({ color: color, effect: { faucet: Star, times: n } })

  // The real board, clockwise. It is a loop: after the last space comes the logo again.
  pure val BOARD: List[Space] = [
    Logo,                // 0
    drop(LightBlue, 1),  // 1
    star(Yellow, 1),     // 2
    drop(Navy, 2),       // 3
    star(Orange, 2),     // 4
    star(LightBlue, 2),  // 5
    drop(Yellow, 1),     // 6
    star(Navy, 2),       // 7
    star(Orange, 2),     // 8
    drop(LightBlue, 2),  // 9
    star(Yellow, 2),     // 10
    drop(Navy, 1),       // 11
    star(Orange, 1),     // 12
    star(LightBlue, 2),  // 13
    star(Yellow, 1),     // 14
    star(Navy, 2),       // 15
    drop(Orange, 2),     // 16
    star(LightBlue, 2),  // 17
    star(Yellow, 1),     // 18
    drop(Navy, 1),       // 19
    star(Orange, 2)      // 20
  ]

  // A position counts the spaces walked since the logo, so START and FINISH are both the logo,
  // one lap apart.
  pure val START = 0
  pure val LAST = BOARD.length() - 1
  pure val FINISH = BOARD.length()

  pure def spaceAt(position: int): Space = BOARD[position % BOARD.length()]

  pure def hasColor(space: Space, color: Color): bool =
    match space {
      | ColorSpace(s) => s.color == color
      | Logo => false
    }

  pure val COLORS: Set[Color] = Set(LightBlue, Yellow, Navy, Orange)

  // ------------------------------------------------------------ Setup tests

  run logoIsFirstTest =
    assert(BOARD[0] == Logo)

  run onlyOneLogoTest =
    assert(BOARD.select(s => s == Logo).length() == 1)

  run everyColorOnBoardTest =
    assert(COLORS.forall(c => BOARD.select(s => s.hasColor(c)) != []))

  run atLeastOnePlayerTest =
    assert(PLAYER_COUNTS != Set() and PLAYER_COUNTS.forall(n => n >= 1))
}

// The rules of the game.
module splash_time {
  import game_setup.*

  // ------------------------------------------------------------------ Types

  type Player = int                       // 0 = the youngest, then going left
  type Face = ColorFace(Color) | DropFace | StarFace

  type Phase =
    | RollDie
    | AtFaucet(Effect)                    // "times" = presses or clicks still to do
    | BlueyShaking
    | Won(Player)                         // final state: this player has won

  pure val FACES: Set[Face] = COLORS.map(c => ColorFace(c)).union(Set(DropFace, StarFace))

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

  val players: Set[Player] = state.positions.keys()
  def position(p: Player): int = state.positions.get(p)
  val activePosition: int = position(state.turn)
  val leaderPosition: int = maximum(players.map(p => position(p)), START)

  val gameOver: bool =
    match state.phase {
      | Won(_) => true
      | _ => false
    }

  // Spaces of a color ahead of the active player, occupied or not (H6).
  def spacesAhead(color: Color): Set[int] =
    (activePosition + 1).to(LAST).filter(i => spaceAt(i).hasColor(color))

  // The next space of that color, or the logo if there is none left (H1).
  def destination(color: Color): int = minimum(spacesAhead(color), FINISH)

  // Pure functions: they take a state and return a new one.
  pure def movePawn(s: State, target: int): State =
    { ...s, positions: s.positions.set(s.turn, target) }

  pure def nextPlayer(s: State): State =
    { ...s, turn: (s.turn + 1) % s.positions.keys().size(), phase: RollDie }

  // --------------------------------------------------------------- Actions

  action initWith(count: int): bool =
    state' = {
      positions: 0.to(count - 1).mapBy(_ => START),
      tokens: 0.to(count - 1),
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

  action rollDie(face: Face): bool = all {
    state.phase == RollDie,
    match face {
      | ColorFace(color) => advanceTo(destination(color))
      | DropFace => advanceTo(leaderPosition + 1)
      // the pawn does not move: a single click
      | StarFace => state' = { ...state, phase: AtFaucet({ faucet: Star, times: 1 }) }
    },
  }

  // ONE press or ONE click. "shakes" is Bluey's unpredictable decision, only possible at the
  // Star faucet (H2).
  action useFaucet(shakes: bool): bool =
    match state.phase {
      | AtFaucet(e) => all {
          shakes implies e.faucet == Star,
          state' =
            if (shakes) { ...state, phase: BlueyShaking }
            else if (e.times > 1) { ...state, phase: AtFaucet({ ...e, times: e.times - 1 }) }
            else nextPlayer(state),
        }
      | _ => all { false, state' = state }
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

  action init = {
    nondet count = PLAYER_COUNTS.oneOf()
    initWith(count)
  }

  action step = any {
    { nondet face = FACES.oneOf()
      rollDie(face) },
    { nondet shakes = Set(true, false).oneOf()
      useFaucet(shakes) },
    { nondet useToken = Set(true, false).oneOf()
      getSplashed(useToken) },
    stayFinished,
  }

  // ------------------------------------ Invariants: must ALWAYS be true

  // If a player has won, they are on the logo, alone. Otherwise, nobody is there yet.
  invariant singleWinner =
    match state.phase {
      | Won(winner) => players.filter(p => position(p) == FINISH) == Set(winner)
      | _ => players.forall(p => position(p) != FINISH)
    }

  invariant validPositions =
    players.forall(p => START <= position(p) and position(p) <= FINISH)

  invariant validFaucet =
    match state.phase {
      | AtFaucet(e) => e.times == 1 or e.times == 2
      | _ => true
    }

  // ------- Temporal properties: about what happens next, not a single state

  // "Only once": a player who no longer has their token never gets it back.
  temporal tokenUsedOnce =
    0.to(3).forall(p =>
      always(not(state.tokens.contains(p)) implies always(not(state.tokens.contains(p)))))

  // The game never gets stuck: either an action is possible, or someone has won.
  // TLC only: Apalache and "quint run" do not support "enabled".
  temporal neverStuck =
    always(enabled(step) or gameOver)

  // Only the active player's pawn can move. This is about a STEP: "next(...)" is the value after
  // the step, and "orKeep(..., state)" allows steps where nothing changes.
  temporal onlyActivePawnMoves =
    always(orKeep(
      0.to(3).forall(p =>
        (players.contains(p) and p != state.turn) implies next(position(p)) == position(p)),
      state))

  // ------------------------- Observations: situations that must be POSSIBLE

  // Two pawns share a space other than Start (H6).
  observation sharedSpace =
    tuples(players, players).exists(((a, b)) =>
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

  // ------------------------------------------------------------- Scenarios

  run tokenUsedTest =
    initWith(2)
      .then(rollDie(ColorFace(Yellow)))       // player 0: space 2, one star
      .then(useFaucet(true))
      .then(getSplashed(true))
      .expect(position(0) == 2 and state.tokens == Set(1) and state.turn == 1)

  run tokenKeptTest =
    initWith(2)
      .then(rollDie(ColorFace(Yellow)))
      .then(useFaucet(true))
      .then(getSplashed(false))               // keeps their token and starts over
      .expect(position(0) == START and state.tokens == Set(0, 1) and state.turn == 1)

  run noTokenBackToStartTest =
    initWith(2)
      .then(rollDie(ColorFace(Yellow)))
      .then(useFaucet(true))
      .then(getSplashed(true))                // player 0: token used, stays on space 2
      .then(rollDie(StarFace))                // player 1: stays on Start, one click
      .then(useFaucet(false))
      .then(rollDie(StarFace))                // player 0: Bluey shakes again
      .then(useFaucet(true))
      .expect(position(0) == 2)
      .then(getSplashed(false))               // no token left: back to Start
      .expect(position(0) == START and state.turn == 1)

  run secondTokenUseRefusedTest =
    initWith(2)
      .then(rollDie(ColorFace(Yellow)))
      .then(useFaucet(true))
      .then(getSplashed(true))                // player 0: token used
      .then(rollDie(StarFace))                // player 1: stays on Start, one click
      .then(useFaucet(false))
      .then(rollDie(StarFace))                // player 0: Bluey shakes again
      .then(useFaucet(true))
      .then(getSplashed(true).fail())         // not allowed: no token left

  run dropIsSafeTest =                        // H2
    initWith(2)
      .then(rollDie(ColorFace(LightBlue)))    // space 1: one drop
      .then(useFaucet(true).fail())           // Bluey cannot shake here

  run sharedSpaceTest =                       // H6
    initWith(2)
      .then(rollDie(ColorFace(Yellow)))
      .then(useFaucet(false))
      .then(rollDie(ColorFace(Yellow)))       // space 2 is occupied: go there anyway
      .expect(position(0) == 2 and position(1) == 2)

  run dropAheadOfLeaderTest =
    initWith(2)
      .then(rollDie(ColorFace(Orange)))       // space 4: two clicks
      .then(useFaucet(false))
      .expect(state.turn == 0)
      .then(useFaucet(false))
      .expect(state.turn == 1)
      .then(rollDie(DropFace))
      .expect(position(1) == 5)

  run colorExhaustedWinsTest =                // H1
    (state' = { positions: Map(0 -> 19, 1 -> START), tokens: Set(), turn: 0, phase: RollDie })
      .then(rollDie(ColorFace(Yellow)))
      .expect(position(0) == FINISH and state.phase == Won(0))

  run comebackTest =
    (state' = { positions: Map(0 -> START, 1 -> LAST), tokens: Set(), turn: 0, phase: RollDie })
      .then(rollDie(DropFace))
      .expect(position(0) == FINISH and state.phase == Won(0))
}
