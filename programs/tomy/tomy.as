// >>>>>>>>>>>>>>>> Tamagotchi <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: A little pet. Press W to drop food on it from the top of the screen.
//
// Features
// - Pet    :: Idle (Bob | Blink) | Eat (Chomp)
// - Food   :: Spawn | Fall | Eaten
// - Score  :: Times Fed => Number Display
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
// Ground                        :: Row y = 2
//
// __Pet__
// Size                          :: 8 x 8 Pixels at x = 12 - 19, y = 3 - 10
// r11                           :: Frame on Screen => 0 Idle | 1 Bob | 2 Blink | 3 Mouth Open
// r10                           :: Chomps Left (0 => Idle)
//
// __Food__
// Size                          :: 4 x 4 Pixels at x = 14 - 17 (plus a Blank Row above to erase the Trail)
// r13                           :: Y => Bottom Row (0 => No Food, 27 Spawn, 11 Reached the Pet)
//
// __Rate__
// r9                            :: Tick Counter (The Button is read every Tick)
// r12                           :: Step Counter (A Step is every 16 Ticks)
// r14                           :: Times Fed (0 - 255)
//
// __Memory__
// Mem[0]                        :: Previous State of the Button (W)
// Mem[2], Mem[3]                :: Saved r1, r2 while the Button is read (Poll Feed)
// Mem[8 - 12]                   :: Food Bitmap, Rows from Bottom to Top (5 Rows)
// Mem[16 - 20]                  :: Blank Bitmap, to Erase the Food (5 Rows)
// Mem[24 + Frame * 8 + Row]     :: Pet Bitmap, Rows from Bottom to Top (8 Rows)
//                                  A Row is 8 Bits, Bit 7 is the Left most Pixel
//
// __Draw__
// r1                            :: Pointer => Bitmap (Draw Bitmap), Frame (Animation)
// r2, r3                        :: X (Left), Y (Bottom)
// r4, r5                        :: Width, Rows
// r6, r7, r8                    :: Temporary (Row Bits, X, Columns Left)
//
// __Controller__
// Feed :: Up (W) 8
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Assign Initial Data
//    - Write the Bitmaps to RAM
//    - Draw the Ground and the Pet
// 2. Game Loop
// 3. Poll Game Input                       => Feed
//    (Every Tick, and between the Rows of every Bitmap so a short Tap is not missed)
//    1. If W is Pressed (New Press only)
//    2. And nothing is Falling or being Eaten => Spawn Food at the Top
// 4. Every 16 Ticks (a Step)
// 5. Food
//    1. If Food reached the Pet (y == 11)  => Erase Food, Times Fed + 1, Show it
//                                             Start Chomping, Say "YUM"
//    2. Else If Food is Falling            => Draw Food, Move Down One Pixel
// 6. Animation (Pick the Frame)
//    1. Chomping                           => Mouth Open | Closed (Every other Step)
//                                             Last Chomp => Say "FED"
//    2. Idle                               => Bob Up every 8 Steps, Blink on Step 20 of 32
// 7. If the Frame changed                  => Draw the Pet
// 8. Flush Screen Buffer
// 9. Goto (Game Loop)
// - [Draw Bitmap]
//   1. Every Pixel of the Bitmap is written or cleared (nothing needs to be erased first)
//   2. The Pet and the Food both have a Blank Row, so their old Pixels are cleared
// - [Idle]
//   1. Step 0 - 7    => Standing  | Step 8 - 15 => Bobbing (1 Pixel Up)
//   2. Step 20       => Blink (Eyes Closed)
//
// Example:
//     Feed:       Food (y = 27) => ... => (y = 12) => Eaten at y = 11
//     Number:     Times Fed 0 => 1
//     Pet:        Open, Closed, Open, Closed, Open, Closed
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
STR r0 r0 -3       // unsigned number mode (253)
LDI r14 0
STR r0 r14 -6      // show number (250)
LDI r13 0          // no food
LDI r12 0          // step counter
LDI r11 0          // frame on screen
LDI r10 0          // not chomping
LDI r9 0           // tick counter
STR r0 r0 0        // W is not pressed

// >>>>> Food Bitmap :: 4 x 4, High Nibble
//
LDI r2 8
LDI r1 96          // .##.
STR r2 r1 0
STR r2 r1 3
LDI r1 240         // ####
STR r2 r1 1
STR r2 r1 2
STR r2 r0 4        // blank row above the food

// >>>>> Blank Bitmap
//
LDI r2 16
STR r2 r0 0
STR r2 r0 1
STR r2 r0 2
STR r2 r0 3
STR r2 r0 4

// >>>>> Pet Bitmaps :: 8 Rows from Bottom to Top
//
LDI r2 24          // Idle
LDI r1 102         // .##..##.  feet
STR r2 r1 0
LDI r1 126         // .######.
STR r2 r1 1
LDI r1 231         // ###..###  mouth
STR r2 r1 2
LDI r1 255         // ########
STR r2 r1 3
LDI r1 219         // ##.##.##  eyes
STR r2 r1 4
LDI r1 126         // .######.
STR r2 r1 5
LDI r1 60          // ..####..
STR r2 r1 6
STR r2 r0 7        // blank row above the pet
LDI r2 32          // Bob (one Pixel Up)
STR r2 r0 0
LDI r1 102
STR r2 r1 1
LDI r1 126
STR r2 r1 2
LDI r1 231
STR r2 r1 3
LDI r1 255
STR r2 r1 4
LDI r1 219
STR r2 r1 5
LDI r1 126
STR r2 r1 6
LDI r1 60
STR r2 r1 7
LDI r2 40          // Blink
LDI r1 102
STR r2 r1 0
LDI r1 126
STR r2 r1 1
LDI r1 231
STR r2 r1 2
LDI r1 255         // eyes closed
STR r2 r1 3
STR r2 r1 4
LDI r1 126
STR r2 r1 5
LDI r1 60
STR r2 r1 6
STR r2 r0 7
LDI r2 48          // Mouth Open
LDI r1 102
STR r2 r1 0
LDI r1 126
STR r2 r1 1
LDI r1 195         // ##....##  mouth
STR r2 r1 2
LDI r1 231         // ###..###
STR r2 r1 3
LDI r1 219
STR r2 r1 4
LDI r1 126
STR r2 r1 5
LDI r1 60
STR r2 r1 6
STR r2 r0 7

// >>>>> Ground
//
LDI r1 0
LDI r2 2
LDI r3 32
CAL .run

// >>>>> Pet
//
LDI r1 24
LDI r2 12
LDI r3 3
LDI r4 8
LDI r5 8
CAL .draw_bitmap
STR r15 r0 5       // flush screen buffer (245)
CAL .say_fed

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.loop
    INC r9                 // tick

    // >>>>> Input :: W feeds
    //
    CAL .poll_feed

    // >>>>> Rate :: one step every 16 ticks
    //
    LDI r1 15
    AND r9 r1 r1
    BRH NE .loop
    INC r12                // step

    // >>>>> Food
    //
    CMP r13 r0
    BRH EQ .skip_food
    LDI r1 11
    CMP r13 r1
    BRH EQ .eat
        // Falling :: draw the food, then move it down
        LDI r1 8
        LDI r2 14
        MOV r13 r3
        LDI r4 4
        LDI r5 5
        CAL .draw_bitmap
        DEC r13
        JMP .skip_food

    // >>>>> Eat
    //
    .eat
        LDI r1 16              // blank bitmap erases the food
        LDI r2 14
        MOV r13 r3
        LDI r4 4
        LDI r5 5
        CAL .draw_bitmap
        LDI r13 0
        INC r14
        STR r0 r14 -6          // show number (250)
        LDI r10 6              // chomps
        CAL .say_yum
    .skip_food

    // >>>>> Animation :: pick the frame in r1
    //
    LDI r1 0
    CMP r10 r0
    BRH EQ .idle
        // Chomping :: mouth open on even, closed on odd
        LDI r2 1
        AND r10 r2 r2
        BRH NE .chomp_closed
            LDI r1 3
        .chomp_closed
        DEC r10
        BRH NE .pick_done
            CAL .say_fed           // the last chomp, back to "FED"
            JMP .pick_done
    .idle
        LDI r2 8
        AND r12 r2 r2
        BRH EQ .idle_blink
            LDI r1 1               // bobbing, one pixel up
            JMP .pick_done
        .idle_blink
        LDI r2 31
        AND r12 r2 r2
        LDI r3 20
        CMP r2 r3
        BRH NE .pick_done
            LDI r1 2               // blink
    .pick_done

    // >>>>> Draw the Pet only when the frame changed
    //
    CMP r1 r11
    BRH EQ .skip_pet
        MOV r1 r11
        ADD r1 r1 r1
        ADD r1 r1 r1
        ADD r1 r1 r1           // frame * 8
        ADI r1 24              // pointer => bitmap of the frame
        LDI r2 12
        LDI r3 3
        LDI r4 8
        LDI r5 8
        CAL .draw_bitmap
    .skip_pet
    STR r15 r0 5           // flush screen buffer (245)
    JMP .loop

// >>>>>>>>>>>>>>>> Input <<<<<<<<<<<<<<<<
//
// Read the button. A new press of W drops food when nothing is falling or being eaten
// Called every Tick and between the Rows of every Bitmap, so a short tap is never missed
// Keeps r1 and r2 (Saved in Mem[2], Mem[3])
.poll_feed
    STR r0 r1 2            // save r1
    STR r0 r2 3            // save r2
    LOD r0 r1 -1           // controller (255)
    LDI r2 8
    AND r1 r2 r1           // 8 when W is down
    LOD r0 r2 0            // previous state
    STR r0 r1 0            // save the current state
    CMP r2 r0
    BRH NE .poll_done      // was already down
    CMP r1 r0
    BRH EQ .poll_done      // not down
    CMP r13 r0
    BRH NE .poll_done      // food is falling
    CMP r10 r0
    BRH NE .poll_done      // the pet is eating
        LDI r13 27             // food at the top
    .poll_done
    LOD r0 r1 2            // restore r1
    LOD r0 r2 3            // restore r2
    RET

// >>>>>>>>>>>>>>>> Text <<<<<<<<<<<<<<<<
//
.say_fed
    STR r0 r0 -7               // clear character buffer (249)
    LDI r7 "F"
    STR r15 r7 7               // write character (247)
    LDI r7 "E"
    STR r15 r7 7
    LDI r7 "D"
    STR r15 r7 7
    STR r0 r0 -8               // flush character buffer (248)
    RET
.say_yum
    STR r0 r0 -7
    LDI r7 "Y"
    STR r15 r7 7
    LDI r7 "U"
    STR r15 r7 7
    LDI r7 "M"
    STR r15 r7 7
    STR r0 r0 -8
    RET

// >>>>>>>>>>>>>>>> Graphics <<<<<<<<<<<<<<<<
//
// Draw a bitmap, every pixel is written or cleared
// r1 = Pointer => Bitmap (Rows from Bottom to Top, Bit 7 is the Left most Pixel)
// r2 = X (Left), r3 = Y (Bottom), r4 = Width (1 - 8), r5 = Rows
// Clobbers r1, r3, r5 - r8
.draw_bitmap
    .bitmap_row
        LOD r1 r6 0            // row bits
        STR r15 r3 1           // pixel Y (241)
        MOV r2 r7              // x
        MOV r4 r8              // columns left
        .bitmap_pixel
            STR r15 r7 0           // pixel X (240)
            ADD r6 r6 r6           // shift left, carry is the pixel
            BRH GE .bitmap_write
                STR r15 r0 3           // clear pixel (243)
                JMP .bitmap_next
            .bitmap_write
                STR r15 r0 2           // write pixel (242)
            .bitmap_next
            INC r7
            DEC r8
            BRH NE .bitmap_pixel
        CAL .poll_feed         // keep reading the button while drawing
        INC r1
        INC r3
        DEC r5
        BRH NE .bitmap_row
    RET

// Horizontal run of pixels
// r1 = X Start, r2 = Y, r3 = Width (1 or more)
.run
    STR r15 r2 1               // pixel Y
    .run_pixel
        STR r15 r1 0               // pixel X
        STR r15 r0 2               // write pixel
        INC r1
        DEC r3
        BRH NE .run_pixel
    RET