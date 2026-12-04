// >>>>>>>>>>>>>>>> Marquee <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: Scrolls the text "Hello World!" across the screen.
//
// Features
// - Text   :: Font | Columns | Gap
// - Scroll :: Window | Wrap
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
//
// __Text__
// Length                        :: 42 Columns (Letters and 1 Column Gaps)
// Mem[i]                        :: Column[i] => Bit r is the Pixel at Row r (Bit 0 is the Bottom)
// Baseline                      :: y = 13 (Rows 13 - 17 are the Text, Centered)
//
// __Scroll__
// r12                           :: Scroll Offset (0 - 73)
// r11                           :: Screen Column => X (0 - 31)
// r10                           :: Text Column => Index (Offset + X - 32)
//
// __Column__
// r9                            :: Column Bits (Shifts Right as each Row is Drawn)
// r8                            :: Rows Left
// r7                            :: Row => Y
// r13                           :: Pointer => Buffer (Setup Only)
// r1                            :: Temporary
//
// __Font__                      :: Rows Top to Bottom => Columns (Left to Right)
//
//     H  #.#  e  ###  l  #.  o  ###  W  #...#  r  ###  d  ..#  !  #
//        #.#     ###     #.     #.#     #...#     ##.     ..#     #
//        ###     #..     #.     #.#     #.#.#     #..     ###     #
//        #.#     ###     #.     ###     #.#.#     #..     #.#     .
//        #.#                            .#.#.             ###     #
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
//    - Write every Column of the Text to RAM
// 2. Frame Loop
// 3. Clear Screen Buffer
// 4. For each Screen Column (0 - 31)
//    1. Text Column = Offset + Screen Column - 32
//    2. If Text Column is outside the Text (Unsigned)   => Blank
//    3. Load the Column Bits
//    4. For each of the 5 Rows, Draw a Pixel if its Bit is set
// 5. Flush Screen Buffer
// 6. Advance Offset (Wraps after the Text has left the Screen)
// 7. Goto (Frame Loop)
// - [Window]
//   1. Offset 0  => Text starts just off the Right Edge
//   2. Offset 32 => Text starts at the Left Edge
//   3. Offset 73 => Last Column of the Text is at the Left Edge
// - [Outside]
//   1. A negative Text Column wraps to 224 - 255 in 8 Bits
//   2. So a single Unsigned compare against 42 covers both Sides
//
// Example:
//     Offset:         |      0 |     10 |     32 |
//     Text Column 0:  | X = 32 | X = 22 | X =  0 |
//     Result:         Text enters from the Right and moves Left
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
LDI r12 0          // scroll offset

// >>>>> Text
//
// Write the Columns of "Hello World!" to RAM (8 per Group)
LDI r13 0

// H e (0 - 7)
LDI r1 31
STR r13 r1 0       // H
LDI r1 4
STR r13 r1 1
LDI r1 31
STR r13 r1 2
STR r13 r0 3       // gap
LDI r1 15
STR r13 r1 4       // e
LDI r1 13
STR r13 r1 5
STR r13 r1 6
STR r13 r0 7       // gap
ADI r13 8

// l l o (8 - 15)
LDI r1 16
STR r13 r1 0       // l
LDI r1 31
STR r13 r1 1
STR r13 r0 2       // gap
LDI r1 16
STR r13 r1 3       // l
LDI r1 31
STR r13 r1 4
STR r13 r0 5       // gap
LDI r1 15
STR r13 r1 6       // o
LDI r1 9
STR r13 r1 7
ADI r13 8

// o, space, W (16 - 23)
LDI r1 15
STR r13 r1 0       // o (last column)
STR r13 r0 1       // gap
STR r13 r0 2       // space
STR r13 r0 3
LDI r1 30
STR r13 r1 4       // W
LDI r1 1
STR r13 r1 5
LDI r1 6
STR r13 r1 6
LDI r1 1
STR r13 r1 7
ADI r13 8

// W o r (24 - 31)
LDI r1 30
STR r13 r1 0       // W (last column)
STR r13 r0 1       // gap
LDI r1 15
STR r13 r1 2       // o
LDI r1 9
STR r13 r1 3
LDI r1 15
STR r13 r1 4
STR r13 r0 5       // gap
STR r13 r1 6       // r
LDI r1 12
STR r13 r1 7
ADI r13 8

// r l d (32 - 39)
LDI r1 8
STR r13 r1 0       // r (last column)
STR r13 r0 1       // gap
LDI r1 16
STR r13 r1 2       // l
LDI r1 31
STR r13 r1 3
STR r13 r0 4       // gap
LDI r1 7
STR r13 r1 5       // d
LDI r1 5
STR r13 r1 6
LDI r1 31
STR r13 r1 7
ADI r13 8

// gap ! (40 - 41)
STR r13 r0 0       // gap
LDI r1 29
STR r13 r1 1       // !

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.frame
    // >>>>> Clear
    //
    STR r15 r0 6       // clear screen buffer (246)

    // >>>>> Columns
    //
    LDI r11 0
    .column
        // Text Column = Offset + Screen Column - 32
        ADD r12 r11 r10
        ADI r10 -32
        LDI r1 42
        CMP r10 r1
        BRH GE .next_column    // outside the text (unsigned)

        LOD r10 r9 0           // column bits
        CMP r9 r0
        BRH EQ .next_column    // blank column

        // >>>>> Rows
        //
        LDI r7 13              // baseline
        LDI r8 5               // rows left
        .row
            LDI r1 1
            AND r9 r1 r1       // bottom bit
            BRH EQ .skip_pixel
                STR r15 r11 0      // pixel X (240)
                STR r15 r7 1       // pixel Y (241)
                STR r15 r0 2       // write pixel (242)
            .skip_pixel
            RSH r9 r9          // next bit
            INC r7             // next row up
            DEC r8
            BRH NE .row

        .next_column
        INC r11
        LDI r1 32
        CMP r11 r1
        BRH LT .column

    // >>>>> Flush
    //
    STR r15 r0 5       // flush screen buffer (245)

    // >>>>> Scroll
    //
    INC r12
    LDI r1 74
    CMP r12 r1
    BRH LT .frame
    LDI r12 0          // wrap, the text re-enters from the right
    JMP .frame