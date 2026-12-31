// Setups for splash_time.qnt: they give a value to its constants, like a .cfg file in TLA+.
//
// Quint uses the module named after the file by default: game_setup, with 2 players. For another
// one, add for example --main=three_players.

// What comes in the box: the colors, and the board, clockwise.
module real_board {
  import splash_types.* from "./splash_time"

  pure val REAL_COLORS: Set[Color] = Set("light blue", "yellow", "navy", "orange")

  pure val REAL_BOARD: List[Space] = [
    Logo,                  // 0
    drop("light blue", 1), // 1
    star("yellow", 1),     // 2
    drop("navy", 2),       // 3
    star("orange", 2),     // 4
    star("light blue", 2), // 5
    drop("yellow", 1),     // 6
    star("navy", 2),       // 7
    star("orange", 2),     // 8
    drop("light blue", 2), // 9
    star("yellow", 2),     // 10
    drop("navy", 1),       // 11
    star("orange", 1),     // 12
    star("light blue", 2), // 13
    star("yellow", 1),     // 14
    star("navy", 2),       // 15
    drop("orange", 2),     // 16
    star("light blue", 2), // 17
    star("yellow", 1),     // 18
    drop("navy", 1),       // 19
    star("orange", 2)      // 20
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
