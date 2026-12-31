// Setups for splash_time.qnt: they give a value to its constants, like a .cfg file in TLA+.
//
// Quint uses the module named after the file by default: game_setup, with 2 players. For another
// one, add for example --main=three_players.

// What comes in the box: the colors, and the board, clockwise.
module real_board {
  import splash_types.* from "./splash_time"

  type Color = LightBlue | Yellow | Navy | Orange

  pure val REAL_COLORS: Set[Color] = Set(LightBlue, Yellow, Navy, Orange)

  pure val REAL_BOARD: List[Space[Color]] = [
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
}

// 2 players: the default, and the fastest to verify.
module game_setup {
  import real_board.*
  import splash_time(
    COLORS = REAL_COLORS,
    BOARD = REAL_BOARD,
    PLAYER_COUNT = 2
  ).* from "./splash_time"
}

// 3 players.
module three_players {
  import real_board.*
  import splash_time(
    COLORS = REAL_COLORS,
    BOARD = REAL_BOARD,
    PLAYER_COUNT = 3
  ).* from "./splash_time"
}

// 4 players, the most the game allows. "quint verify" takes more than ten minutes.
module four_players {
  import real_board.*
  import splash_time(
    COLORS = REAL_COLORS,
    BOARD = REAL_BOARD,
    PLAYER_COUNT = 4
  ).* from "./splash_time"
}
