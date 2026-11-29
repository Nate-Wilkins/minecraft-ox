// >>>>>>>>>>>>>>>> Snake <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: Slither around the board collecting apples to score points and grow bigger!
//
// Features
// - Player   :: Spawn | Head  | Body | Tail | Move | Grow 
// - Apple    :: Spawn | Eaten
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Score__
// r6                            :: 0 - 255
// 
// __Board__
// W x H                         :: (32 x 32) = 1024
//                              
// __Player__                   
// r1                            :: Pointer => Head => Location (x, y)
// r2                            :: Pointer => Tail => Location (x, y)
// r3                            :: Move Direction
// r7, r8                        :: Next Move => Location (x, y) 
//                  
// __Apple__        
// r4, r5                        :: Location (x, y)
// 
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup Game
//    - Assign Initial Data
//    - Draw Board Border
//    - Draw Apple
//    - Draw Snake
// 2. Game Loop
// 3. Poll Game Input                       => Movment
// 3. Check Next Move (Head + Movement)
//    If Next Move is backwards ignore it.
//    1. If Apple                           => Grow
//    2. If Empty        (Not Occupied)     => Move
//    3. If Board Border (Occupied)         => Crashed => Game Over => Lose   
//    4. If Self         (Occupied)         => Crashed => Game Over => Lose
// - [Grow] 
//   1. Move Head Pointer Forward (Wraps)
//   2. Assign New Position to Head Pointer 
//   3. Increase Score Counter by One
//   4. Draw Score
// - [Move]
//   1. Move Head Pointer Forward (Wraps)
//   2. Assign New Position to Head Pointer
//   3. Erase Pixel of Tail Pointer
//   4. Move Tail Pointer Forward (Wraps)
// 4. If Head Pointer Equals Tail Pointer   => Game Over => Win!
// 5. Draw Head Pointer
// 6. Goto (Game Loop)
// - [Game Over :: Lose] 
//   1. End Program
// - [Game Over :: Win]
//   1. End Program
//
// Example:
//     Data Address:   |       0 |       1 |       2 |       3 |       4 |       5 |
//         Location X: |       3 |       4 |       5 |       - |       - |       - |
//         Location Y: |       3 |       3 |       3 |       - |       - |       - |
//     Pointers:       |  (Tail) |         |  (Head) |         |         |         |
//     Movement: Right (X + 1)
//     Next (Move):  
//         Location X: |       3 |       4 |       5 |       6 |       - |       - |
//         Location Y: |       3 |       3 |       3 |       3 |       - |       - |
//     Pointers:       |         |  (Tail) |         |  (Head) |         |         |
//     Movement: Right (X + 1)
//     Next (Grow):
//         Location X: |       3 |       4 |       5 |       6 |       7 |       - |
//         Location Y: |       3 |       3 |       3 |       3 |       3 |       - |
//     Pointers:       |         |  (Tail) |         |         |  (Head) |         |
//     Movement: Down (Y - 1)
//     Next (Move):
//         Location X: |       3 |       4 |       5 |       6 |       7 |       7 |
//         Location Y: |       3 |       3 |       3 |       3 |       3 |       2 |
//     Pointers:       |         |         |  (Tail) |         |         |  (Head) |
//     Movement: Left (X - 1)
//     Next (Move):
//         Location X: |       6 |       4 |       5 |       6 |       7 |       7 |
//         Location Y: |       2 |       3 |       3 |       3 |       3 |       2 |
//     Pointers:       |  (Head) |         |         |  (Tail) |         |         | >> Pointers Wrap <<
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
define POINTER_SNAKE_BUFFER_START                  0
define POINTER_SNAKE_BUFFER_END                    118
define POINTER_START_SNAKE_HEAD                    0
define POINTER_START_SNAKE_TAIL                    0
define VALUE_MAP_START                             0
define VALUE_MAP_LENGTH                            32
define POINTER_START_SNAKE_BUFFER_X                0
define POINTER_START_SNAKE_BUFFER_Y                118
define VALUE_START_SNAKE_HEAD_X                    2
define VALUE_START_SNAKE_HEAD_Y                    2
define VALUE_START_SNAKE_MOVEMENT_DIRECTION        2
define ENUM_MOVEMENT_DIRECTION_UP                  3
define ENUM_MOVEMENT_DIRECTION_RIGHT               2
define ENUM_MOVEMENT_DIRECTION_DOWN                1
define ENUM_MOVEMENT_DIRECTION_LEFT                0
                                                   // 0b00001000
define ENUM_CONTROLLER_W                           8 
                                                   // 0b00000100
define ENUM_CONTROLLER_D                           4 
                                                   // 0b00000010
define ENUM_CONTROLLER_S                           2 
                                                   // 0b00000001
define ENUM_CONTROLLER_A                           1

// >>>>> Environment
//
// Borders
CAL .graphics_draw_border
// Apple
CAL .spawn_apple

// >>>>> Player
//
// Head (X, Y)
LDI r1 POINTER_START_SNAKE_HEAD
LDI r15 POINTER_START_SNAKE_BUFFER_X
ADD r1 r15 r14
LDI r15 VALUE_START_SNAKE_HEAD_X
STR r14 r15
MOV r15 r7
LDI r15 POINTER_START_SNAKE_BUFFER_Y
ADD r1 r15 r14
LDI r15 VALUE_START_SNAKE_HEAD_Y
STR r14 r15
MOV r15 r8
// Pointers
LDI r1 POINTER_START_SNAKE_HEAD
LDI r2 POINTER_START_SNAKE_TAIL
// Movement
LDI r3 VALUE_START_SNAKE_MOVEMENT_DIRECTION
// Draw
CAL .graphics_draw_head
CAL .next_move
CAL .grow
CAL .graphics_draw_head
CAL .next_move
CAL .grow
CAL .graphics_draw_head

// >>>>> Game
//
CAL .graphics_draw_score
CAL .game_loop
HLT

// >>>>>>>>>>>>>>>> Movement <<<<<<<<<<<<<<<<
//
.next_move
    // Load X
    LDI r15 POINTER_START_SNAKE_BUFFER_X
    ADD r1 r15 r14
    LOD r14 r7
    // Load Y
    LDI r15 POINTER_START_SNAKE_BUFFER_Y
    ADD r1 r15 r14
    LOD r14 r8
    
    // >>>>> Move :: UP
    LDI r15 ENUM_MOVEMENT_DIRECTION_UP
    CMP r3 r15
    BRH ne .skip_move_up
        INC r8
    .skip_move_up
    
    // >>>>> Move :: RIGHT
    LDI r15 ENUM_MOVEMENT_DIRECTION_RIGHT
    CMP r3 r15
    BRH ne .skip_move_right
        INC r7
    .skip_move_right
    
    // >>>>> Move :: DOWN
    LDI r15 ENUM_MOVEMENT_DIRECTION_DOWN
    CMP r3 r15
    BRH ne .skip_move_down
        DEC r8
    .skip_move_down
    
    // >>>>> Move :: LEFT
    LDI r15 ENUM_MOVEMENT_DIRECTION_LEFT
    CMP r3 r15
    BRH ne .skip_move_left
        DEC r7
    .skip_move_left
    RET

// >>>>>>>>>>>>>>>> Buffer <<<<<<<<<<<<<<<<
//
.next_pointer
    LDI r14 POINTER_SNAKE_BUFFER_END
    INC r10
    CMP r10 r14
    BRH lt .skip_pointer_wrap
        LDI r10 POINTER_SNAKE_BUFFER_START
    .skip_pointer_wrap
    RET
.next_pointer_head
    MOV r1 r10
    CAL .next_pointer
    MOV r10 r1
    RET
.next_pointer_tail
    MOV r2 r10
    CAL .next_pointer
    MOV r10 r2
    RET
.check_winner
    MOV r1 15
    INC r15
    CMP r15 r2
    BRH eq .win
    RET
.set_head
    // Set X
    LDI r15 POINTER_START_SNAKE_BUFFER_X
    ADD r1 r15 r13
    STR r13 r7
    // Set Y
    LDI r15 POINTER_START_SNAKE_BUFFER_Y
    ADD r1 r15 r14
    STR r14 r8
    RET
.grow
    CAL .next_pointer_head
    CAL .set_head
    RET
.move
    CAL .next_pointer_head
    CAL .set_head
    CAL .graphics_draw_head
    CAL .graphics_erase_tail
    CAL .next_pointer_tail
    RET
.spawn_apple
    LDI r4  rng
        LOD r4 r4
        LDI r15 0b00011111
        AND r4 r15 r4
    LDI r5  rng
        LOD r5 r5
        LDI r15 0b00011111
        AND r5 r15 r5
    // Occupied?
    LDI r15 pixel_x
    STR r15 r4 
    LDI r15 pixel_y
    STR r15 r5
    LDI r15 load_pixel
    LOD r15 r14
    CMP r14 r0
    BRH ne .spawn_apple
    CAL .graphics_draw_apple
    RET
.inc_score
    INC r6
    RET
.assign_input
    // >>>>> Move :: UP
    //
    LDI r15 controller_input
    LOD r15 r15 0
    LDI r14 ENUM_CONTROLLER_W
    AND r15 r14 r13
    CMP r13 r0 
    BRH eq .skip_set_move_up
        LDI r15 ENUM_MOVEMENT_DIRECTION_DOWN
        CMP r3 r15
        BRH eq .skip_set_move_up
        LDI r3 ENUM_MOVEMENT_DIRECTION_UP
        JMP .skip_set_move_assigned
    .skip_set_move_up
    
    // >>>>> Move :: RIGHT
    //
    LDI r15 controller_input
    LOD r15 r15 0
    LDI r14 ENUM_CONTROLLER_D
    AND r15 r14 r13
    CMP r13 r0 
    BRH eq .skip_set_move_right
        LDI r15 ENUM_MOVEMENT_DIRECTION_LEFT
        CMP r3 r15
        BRH eq .skip_set_move_right
        LDI r3 ENUM_MOVEMENT_DIRECTION_RIGHT
        JMP .skip_set_move_assigned
    .skip_set_move_right
    
    // >>>>> Move :: DOWN
    //
    LDI r15 controller_input
    LOD r15 r15 0
    LDI r14 ENUM_CONTROLLER_S
    AND r15 r14 r13
    CMP r13 r0 
    BRH eq .skip_set_move_down
        LDI r15 ENUM_MOVEMENT_DIRECTION_UP
        CMP r3 r15
        BRH eq .skip_set_move_down
        LDI r3 ENUM_MOVEMENT_DIRECTION_DOWN
        JMP .skip_set_move_assigned
    .skip_set_move_down

    // >>>>> Move :: LEFT
    //
    LDI r15 controller_input
    LOD r15 r15 0
    LDI r14 ENUM_CONTROLLER_A
    AND r15 r14 r13
    CMP r13 r0 
    BRH eq .skip_set_move_left
        LDI r15 ENUM_MOVEMENT_DIRECTION_RIGHT
        CMP r3 r15
        BRH eq .skip_set_move_left
        LDI r3 ENUM_MOVEMENT_DIRECTION_LEFT
        JMP .skip_set_move_assigned
    .skip_set_move_left
    
    .skip_set_move_assigned
    RET
.has_ate_apple
    CMP r7 r4
    BRH ne .skip_eat_apple
        CMP r8 r5
        BRH ne .skip_eat_apple
            CAL .graphics_erase_apple
            CAL .inc_score
            CAL .graphics_draw_score
            CAL .spawn_apple
            CAL .grow
    .skip_eat_apple
    RET
.has_crashed
    LDI r15 pixel_x
    STR r15 r7 
    LDI r15 pixel_y
    STR r15 r8
    LDI r15 load_pixel
    LOD r15 r14
    CMP r14 r0
    BRH ne .lose
    CAL .move
    RET

// >>>>>>>>>>>>>>>> Graphics <<<<<<<<<<<<<<<<
//
.graphics_draw_border
    // Edge
    LDI r12 VALUE_MAP_LENGTH
    DEC r12
    // X :: Columns
    LDI r13 VALUE_MAP_LENGTH
    // Y :: Rows
    LDI r14 VALUE_MAP_LENGTH
    .graphics_draw_border_row
        DEC r14
        LDI r13 VALUE_MAP_LENGTH
        .graphics_draw_border_column
            DEC r13
            CMP r13 r0
            BRH eq .graphics_draw_border_fill
            CMP r13 r12
            BRH eq .graphics_draw_border_fill
            CMP r14 r0
            BRH eq .graphics_draw_border_fill
            CMP r14 r12
            BRH eq .graphics_draw_border_fill
            JMP .skip_graphics_draw_border_fill
            .graphics_draw_border_fill
                LDI r15 pixel_x
                STR r15 r13
                LDI r15 pixel_y
                STR r15 r14
                LDI r15 draw_pixel
                STR r15 r0
            .skip_graphics_draw_border_fill
                CMP r13 r0
                BRH ne .graphics_draw_border_column
        CMP r14 r0
        BRH ne .graphics_draw_border_row
    LDI r15 buffer_screen
    STR r15 r0
    RET
.graphics_draw_apple
    LDI r15 pixel_x
    STR r15 r4 
    LDI r15 pixel_y
    STR r15 r5
    LDI r15 draw_pixel
    STR r15 r0
    LDI r15 buffer_screen
    STR r15 r0
    RET
.graphics_erase_apple
    LDI r15 pixel_x
    STR r15 r4 
    LDI r15 pixel_y
    STR r15 r5
    LDI r15 clear_pixel
    STR r15 r0
    LDI r15 buffer_screen
    STR r15 r0
    RET
.graphics_draw_head
    LDI r15 pixel_x
    STR r15 r7 
    LDI r15 pixel_y
    STR r15 r8
    LDI r15 draw_pixel
    STR r15 r0
    LDI r15 buffer_screen
    STR r15 r0
    RET
.graphics_erase_tail
    // Load X
    LDI r15 POINTER_START_SNAKE_BUFFER_X
    ADD r2 r15 r13
    LOD r13 r13
    // Load Y
    LDI r15 POINTER_START_SNAKE_BUFFER_Y
    ADD r2 r15 r14
    LOD r14 r14
    LDI r15 pixel_x
    STR r15 r13
    LDI r15 pixel_y
    STR r15 r14
    LDI r15 clear_pixel
    STR r15 r0
    LDI r15 buffer_screen
    STR r15 r0
    RET
.graphics_draw_score
    LDI r15 show_number
    STR r15 r6
    RET
.graphics_draw_chars_you_lose
    LDI r15 clear_chars_buffer
    STR r15 r0
    LDI r15 write_char
    LDI r14 "Y"
    STR r15 r14
    LDI r14 "O"
    STR r15 r14
    LDI r14 "U"
    STR r15 r14
    LDI r14 " "
    STR r15 r14
    LDI r14 "L"
    STR r15 r14
    LDI r14 "O"
    STR r15 r14
    LDI r14 "S"
    STR r15 r14
    LDI r14 "E"
    STR r15 r14
    LDI r15 buffer_chars
    STR r15 r0 
    RET
.graphics_draw_chars_you_win
    LDI r15 clear_chars_buffer
    STR r15 r0
    LDI r15 write_char
    LDI r14 "Y"
    STR r15 r14
    LDI r14 "O"
    STR r15 r14
    LDI r14 "U"
    STR r15 r14
    LDI r14 " "
    STR r15 r14
    LDI r14 "W"
    STR r15 r14
    LDI r14 "I"
    STR r15 r14
    LDI r14 "N"
    STR r15 r14
    LDI r15 buffer_chars
    STR r15 r0 
    RET

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.game_loop
    CAL .check_winner
    CAL .assign_input
    CAL .next_move
    CAL .has_ate_apple
    CAL .has_crashed
    JMP .game_loop
.lose
    CAL .graphics_draw_chars_you_lose
    HLT
.win
    CAL .graphics_draw_chars_you_win
    HLT