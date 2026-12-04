// >>>>>>>>>>>>>>>> Maze <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: Draws a maze using the Binary Tree Algorithm.
//
// Features
// - Maze :: Cell | Carve Up | Carve Right
// - Edge :: Top Row (Right Only) | Right Column (Up Only)
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
//
// __Maze__
// Size                          :: (31 x 31) => Walls and Cells are 1 Pixel
// Cells                         :: Odd (x, y) => 1 - 29 => (15 x 15) = 225
// Walls                         :: Even x or y between two Cells
// Border                        :: Left (x = 0) and Bottom (y = 0) are Walls
//                                  Right (x = 30) and Top (y = 30) are Walls
//                                  x = 31 and y = 31 are the spare Line (Dark)
// Lit Pixel                     :: Passage (In the Maze)
// Dark Pixel                    :: Wall    (Not in the Maze)
//
// __Cell__
// r13, r14                      :: Current Cell => Location (x, y)
// r12                           :: Last Cell Coordinate (29)
// r11                           :: End Coordinate (31)
// r1, r2                        :: Temporary
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
// 2. Row Loop (Bottom to Top)
// 3. Cell Loop (Left to Right)
// 4. Draw the Cell
// 5. Pick a Direction
//    1. Top Right Cell                     => Nothing
//    2. Right Column                       => Up
//    3. Top Row                            => Right
//    4. Anywhere Else                      => Random Up | Right
// 6. Carve the Wall in that Direction
// 7. Flush Screen Buffer
// 8. Goto (Cell Loop)
// - [Carve Up]
//   1. Draw the Pixel above the Cell (y + 1)
// - [Carve Right]
//   1. Draw the Pixel right of the Cell (x + 1)
//
// Example:
//     Cell:       A (3, 3) is not on an Edge
//     Random:     0 => Right | 1 => Up
//     Carve:      Wall (4, 3) is drawn
//     Result:     A - B (5, 3) are now connected
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
LDI r12 29         // last cell coordinate
LDI r11 31         // end coordinate
LDI r14 1          // first row
STR r15 r0 6       // clear screen buffer (246)

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.row
    LDI r13 1          // first column

    .cell
        // >>>>> Draw
        //
        STR r15 r13 0      // pixel X (240)
        STR r15 r14 1      // pixel Y (241)
        STR r15 r0 2       // write pixel (242)

        // >>>>> Direction
        //
        CMP r13 r12
        BRH EQ .right_column   // last column
        CMP r14 r12
        BRH EQ .carve_right    // top row
        LOD r0 r1 -2           // RNG (254)
        LDI r2 1
        AND r1 r2 r1           // random 0 - 1
        BRH EQ .carve_right    // 0 => right
        JMP .carve_up          // 1 => up

        .right_column
            CMP r14 r12
            BRH EQ .next_cell      // top right cell, nothing to carve

        // >>>>> Carve :: Up
        //
        .carve_up
            STR r15 r13 0          // pixel X
            ADI r14 1
            STR r15 r14 1          // pixel Y = y + 1
            STR r15 r0 2           // write pixel
            ADI r14 -1
            JMP .next_cell

        // >>>>> Carve :: Right
        //
        .carve_right
            ADI r13 1
            STR r15 r13 0          // pixel X = x + 1
            STR r15 r14 1          // pixel Y
            STR r15 r0 2           // write pixel
            ADI r13 -1

        // >>>>> Next Cell
        //
        .next_cell
            STR r15 r0 5           // flush screen buffer (245)
            ADI r13 2
            CMP r13 r11
            BRH LT .cell

    // >>>>> Next Row
    //
    ADI r14 2
    CMP r14 r11
    BRH LT .row

HLT