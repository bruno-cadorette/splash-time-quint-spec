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
