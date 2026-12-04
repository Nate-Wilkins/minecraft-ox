// >>>>>>>>>>>>>>>> Rain <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: Raindrops fall from the top of the screen to the bottom.
//
// Features
// - Drop :: Spawn | Fall | Respawn
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
// r14                           :: Coordinate Mask (0b00011111)
//
// __Drops__
// r12                           :: Drop Count * 2 (Buffer Length)
// r13                           :: Pointer => Drop => Location (x, y)
// r1, r2                        :: Current Drop => Location (x, y)
//
// __Buffer__
// Mem[2i]                       :: Drop[i] X
// Mem[2i + 1]                   :: Drop[i] Y
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
//    - Assign Random Location to every Drop
// 2. Frame Loop
// 3. For each Drop
//    1. Erase Pixel at Drop Location
//    2. If Drop is at the Bottom (y == 0) => Respawn
//    3. If Drop is not at the Bottom      => Fall
//    4. Save Drop Location
//    5. Draw Pixel at Drop Location
// 4. Flush Screen Buffer
// 5. Goto (Frame Loop)
// - [Fall]
//   1. Decrease Y by One
// - [Respawn]
//   1. Assign Random X
//   2. Assign Y to the Top Row (31)
//
// Example:
//     Data Address:   |       0 |       1 |       2 |       3 |
//         Drop:       |  Drop 0 |  Drop 0 |  Drop 1 |  Drop 1 |
//         Location:   |  X = 4  |  Y = 9  |  X = 20 |  Y = 0  |
//     Next (Fall):
//         Location:   |  X = 4  |  Y = 8  |  X = 20 |  Y = 0  |
//     Next (Respawn):
//         Location:   |  X = 4  |  Y = 7  |  X = 11 |  Y = 31 | >> Drop 1 Respawned <<
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
LDI r14 31         // Mask for 5-bit coordinates
LDI r12 40         // DROPS * 2  (40 = 20 drops, max 240)

// >>>>> Drops
//
// Random X, Y for each Drop
LDI r13 0
.init
    LOD r0 r1 -2       // RNG (254)
    AND r1 r14 r1
    STR r13 r1 0       // x
    LOD r0 r2 -2
    AND r2 r14 r2
    STR r13 r2 1       // y
    ADI r13 2
    CMP r13 r12
    BRH LT .init

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.frame
    LDI r13 0

    .drop
        // >>>>> Load
        //
        LOD r13 r1 0       // r1 = x
        LOD r13 r2 1       // r2 = y

        // >>>>> Erase
        //
        STR r15 r1 0       // pixel X (240)
        STR r15 r2 1       // pixel Y (241)
        STR r15 r0 3       // clear old pixel (243)

        // >>>>> Fall
        //
        ADI r2 0           // set Z flag if y == 0 (bottom row)
        BRH EQ .respawn
            DEC r2             // fall one row (toward y = 0)
            JMP .draw

        // >>>>> Respawn
        //
        .respawn
            LOD r0 r1 -2       // new random column
            AND r1 r14 r1
            LDI r2 31          // back to the top row

        // >>>>> Draw
        //
        .draw
            STR r13 r1 0       // save x
            STR r13 r2 1       // save y
            STR r15 r1 0       // pixel X
            STR r15 r2 1       // pixel Y
            STR r15 r0 2       // write pixel (242)

        // >>>>> Next Drop
        //
        ADI r13 2
        CMP r13 r12
        BRH LT .drop

    // >>>>> Flush
    //
    STR r15 r0 5       // flush screen buffer (245)
    JMP .frame
