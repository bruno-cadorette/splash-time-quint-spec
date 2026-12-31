// Setups for splash_time.qnt: they give a value to its constants, like a .cfg file in TLA+.
//
// Quint uses the module named after the file by default. For another one, add --main=quick_setup.

// The board that comes in the box, clockwise.
module real_board {
  import splash_types.* from "./splash_time"

  pure val REAL_BOARD: List[Space] = [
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

// The real game: 2 to 4 players.
module game_setup {
  import real_board.*
  import splash_time(BOARD = REAL_BOARD, PLAYER_COUNTS = Set(2, 3, 4)).* from "./splash_time"
}

// A smaller check, to get an answer from "quint verify" in about a minute.
module quick_setup {
  import real_board.*
  import splash_time(BOARD = REAL_BOARD, PLAYER_COUNTS = Set(2, 3)).* from "./splash_time"
}
