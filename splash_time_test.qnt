// Concrete scenarios for splash_time.qnt, played on the real board.
module splash_time_test {
  import splash_types.* from "./splash_time"
  import real_board.* from "./game_setup"
  import splash_time(BOARD = REAL_BOARD, PLAYER_COUNTS = Set(2)).* from "./splash_time"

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
