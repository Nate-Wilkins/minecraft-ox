// >>>>>>>>>>>>>>>> Real Time Strategy <<<<<<<<<<<<<<<<
// 
// Author:      Nate-Wilkins
// Description: Destroy the base of the computer before it destroys yours.
//              Spawn Warriors, Archers and Miners. Miners bring gold from the mine to your base.
//
// Features
// - World   :: 3 Sections (South You | Middle Mines | North Computer)
// - Units   :: Warrior (Melee) | Archer (Arrows) | Miner (Gold)
// - Stats   :: Health | Attack | Defense | Range | Cooldown | Chance to Miss
// - Economy :: Money every few Ticks | Mines raise your Income
// - Goal    :: Destroy the Base of the other Player
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Data <<<<<<<<<<<<<<<<
// 
// __Screen__
// W x H                         :: (32 x 32) = 1024
// r15                           :: I/O Base Address (240)
// South (You)                   :: y 0 - 9   => Base at x 12 - 20, y 0 - 3 (Health Bar at y = 4)
// Middle                        :: y 10 - 21 => Your Mine at (6, 13), the Mine of the Computer at (25, 18)
// North (Computer)              :: y 22 - 31 => Base at x 12 - 20, y 28 - 31 (Health Bar at y = 27)
// Health Bar                    :: 1 Pixel for 8 Health, Bases have 240 (30 Pixels)
// Sections                      :: Dotted Lines at y = 10 and y = 21
//
// __Units__ (3 x 3 Pixels)
// Yours                         :: Filled      => Warrior (Square) | Archer (Plus) | Miner (X)
// Computer                      :: Hollow      => Warrior (Ring) | Archer (Diamond) | Miner (Corners)
// Gold                          :: A Miner that carries Gold shows a Pixel above its Head
// Arrow                         :: One Pixel half way between an Archer and its Target for 2 Frames
//
// __Game__
// r14                           :: Tick Counter
// r13                           :: State (0 Playing, 1 You Win, 2 You Lose)
// r11                           :: Owner of the Unit being updated (0 You, 1 Computer)
// r10                           :: Pointer => Stats of the Unit being updated
// r8                            :: Pointer => Unit being updated or drawn
//
// __Memory__
// Mem[0], Mem[1]                :: Money (You, Computer)
// Mem[2], Mem[3]                :: Income per Payday (You, Computer), 1 - 4
// Mem[22], Mem[23]              :: The Army (You, Computer) is attacking (1) or waiting at home (0)
// Mem[4], Mem[5]                :: Base Health (You, Computer)
// Mem[6]                        :: Pending Order (0 None, 1 Warrior, 2 Archer, 3 Miner, 4 New Game, 5 Attack)
// Mem[7]                        :: Previous State of the Buttons
// Mem[16 - 21]                  :: Mine X, Mine Y, Base Y of each Player (You, Computer)
// Mem[24 + 8 * Type]            :: Stats of a Type => Health, Attack, Defense, Range, Cooldown, Miss Mask, Cost
// Mem[56 + 3 * Sprite]          :: Sprites (3 Rows)
// Mem[96 + 8 * Slot]            :: Units, 6 Slots for you (0 - 5) and 6 for the Computer (6 - 11)
//                                  Type (0 None), X, Y, Health, Timer, Carry | Arrow Timer, Arrow X, Arrow Y
//
// __Controller__
// Spawn :: Warrior (W) 8 | Archer (A) 1 | Miner (D) 4
// Attack :: Down (S) 2 => Your Fighters advance now (They also go with 4 Fighters)
// New Game :: A Button (J) 32 | B Button (K) 16 (After the Game)
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Execution <<<<<<<<<<<<<<<<
//
// 1. Setup
//    - Write the Owners, the Stats and the Sprites to RAM
// 2. Start
//    - Money 20 each, Income 1 each, Base Health 240, no Units
// 3. Game Loop (Tick)
// 4. Read the Buttons (Also between every Unit)
// 5. Your Order                            => Spawn Warrior (10) | Archer (12) | Miner (8) if you can pay
//                                             or Attack (S): your Fighters advance now
//    Your Army                             => Fighters wait at your Base until there are 4 or all 6 slots are used (or you press S),
//                                             then they all advance until none are left. They defend if an enemy is close
// 6. Payday (Every 8 Ticks)                => Money + Income
// 7. Computer (Every 16 Ticks)             => Spawn a Miner (1 first, a 2nd with 3 Fighters), else a Warrior or an Archer
//                                             Its Fighters wait at home for 4, then all attack
// 8. Units (Each Unit acts every 4th Tick)
//    1. Warrior | Archer: Find the nearest Enemy (Unit or Base)
//       In Range => Attack when the Cooldown is over (Chance to Miss, Damage = Attack - Defense, 1 at least)
//       Else     => Walk towards it
//    2. Miner: Walk to the Mine, Mine for 6 Actions, Walk back to the Base
//       At the Base => Money + 10, Income + 1 (4 at most)
// 9. If a Base has no Health left          => Game Over
// 10. Draw (Clear, Sections, Bases, Health Bars, Mines, Units, Arrows) and Flush
// 11. Wait, Goto (Game Loop)
//
// Example:
//     Archer vs Warrior:  Range 8 shoots Damage 3 - 1 = 2, 1 in 4 Arrows miss
//     Warrior vs Base:    Attack 4 - 0 = 4 Damage, 240 Health, 60 Hits
//
// // // // // // // // // // // // // //

// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
// >>>>> Environment
//
LDI r15 240        // I/O base (screen at 240+)
STR r0 r0 -3       // unsigned number mode (253)

// >>>>> Owners :: Mem[16 - 21] => Mine X (You, Computer), Mine Y, Base Y
//
LDI r2 16
LDI r1 6
STR r2 r1 0
LDI r1 25
STR r2 r1 1
LDI r1 13
STR r2 r1 2
LDI r1 18
STR r2 r1 3
LDI r1 2
STR r2 r1 4
LDI r1 29
STR r2 r1 5

// >>>>> Units :: Mem[24 + 8 * Type] => Health, Attack, Defense, Range, Cooldown, Miss Mask, Cost
//
// Warrior (1), Archer (2) and Miner (3)
LDI r2 32
LDI r1 14
STR r2 r1 0
LDI r1 4
STR r2 r1 1
LDI r1 1
STR r2 r1 2
LDI r1 3
STR r2 r1 3
LDI r1 2
STR r2 r1 4
LDI r1 7
STR r2 r1 5
LDI r1 10
STR r2 r1 6
STR r2 r0 7
LDI r2 40
LDI r1 8
STR r2 r1 0
LDI r1 3
STR r2 r1 1
STR r2 r0 2
LDI r1 8
STR r2 r1 3
LDI r1 3
STR r2 r1 4
STR r2 r1 5
LDI r1 12
STR r2 r1 6
STR r2 r0 7
LDI r2 48
LDI r1 5
STR r2 r1 0
STR r2 r0 1
STR r2 r0 2
STR r2 r0 3
STR r2 r0 4
STR r2 r0 5
LDI r1 8
STR r2 r1 6
STR r2 r0 7

// >>>>> Sprites :: Mem[56 + 3 * Sprite] => 3 Rows from Top to Bottom, Bit 7 is the Left most Pixel
// 0 - 2 Warrior, Archer, Miner (Yours, Filled) | 3 - 5 Warrior, Archer, Miner (Computer, Hollow) | 6 Mine
//
LDI r2 56
LDI r1 224
STR r2 r1 0
STR r2 r1 1
STR r2 r1 2
LDI r1 64
STR r2 r1 3
LDI r1 224
STR r2 r1 4
LDI r1 64
STR r2 r1 5
LDI r1 160
STR r2 r1 6
LDI r1 64
STR r2 r1 7
LDI r2 64
LDI r1 160
STR r2 r1 0
LDI r1 224
STR r2 r1 1
LDI r1 160
STR r2 r1 2
LDI r1 224
STR r2 r1 3
LDI r1 64
STR r2 r1 4
LDI r1 160
STR r2 r1 5
LDI r1 64
STR r2 r1 6
LDI r1 160
STR r2 r1 7
LDI r2 72
STR r2 r0 0
LDI r1 160
STR r2 r1 1
LDI r1 64
STR r2 r1 2
LDI r1 224
STR r2 r1 3
STR r2 r1 4


// >>>>>>>>>>>>>>>> Start <<<<<<<<<<<<<<<<
//
.start
    LDI r1 20
    STR r0 r1 0                // money, you
    STR r0 r1 1                // money, computer
    LDI r1 1
    STR r0 r1 2                // income
    STR r0 r1 3                // the computer has the same income
    LDI r1 240
    STR r0 r1 4                // base health
    STR r0 r1 5
    STR r0 r0 6                // no order
    LDI r2 22
    STR r2 r0 0                // your army is not attacking
    STR r2 r0 1                // the computer is not attacking either
    LOD r0 r1 -1               // controller (255)
    LDI r2 63
    AND r1 r2 r1
    STR r0 r1 7                // a held button is not a new press
    LDI r13 0
    LDI r14 0
    LOD r0 r1 0
    STR r0 r1 -6               // show number (250)
    LDI r1 96
    LDI r2 192
    .clear_units
        STR r1 r0 0
        ADI r1 8
        CMP r1 r2
        BRH LT .clear_units
    CAL .say_battle
    CAL .draw

// >>>>>>>>>>>>>>>> Game <<<<<<<<<<<<<<<<
//
.frame
    INC r14                    // tick
    CAL .poll
    CMP r13 r0
    BRH NE .over
    CAL .human_orders
    CAL .human_army
    CAL .payday
    CAL .computer_ai
    CAL .units
    CAL .check_bases
    CAL .draw

    // >>>>> Wait
    //
    LDI r9 30
    .wait
        DEC r9
        BRH NE .wait
    JMP .frame

// After the game, J or K starts a new one
.over
    LOD r0 r1 6
    LDI r2 4
    CMP r1 r2
    BRH EQ .start
    JMP .frame

// >>>>>>>>>>>>>>>> Input <<<<<<<<<<<<<<<<
//
// Read the buttons, a new press becomes the pending order (Mem[6])
// Clobbers r1, r2
.poll
    LOD r0 r1 -1               // controller (255)
    LDI r2 63
    AND r1 r2 r1
    LOD r0 r2 7                // previous state
    STR r0 r1 7
    XOR r1 r2 r2
    AND r1 r2 r1               // new presses
    BRH EQ .poll_done
    LDI r2 8
    AND r1 r2 r2
    BRH EQ .poll_archer
        LDI r2 1               // W => Warrior
        JMP .poll_store
    .poll_archer
    LDI r2 1
    AND r1 r2 r2
    BRH EQ .poll_miner
        LDI r2 2               // A => Archer
        JMP .poll_store
    .poll_miner
    LDI r2 4
    AND r1 r2 r2
    BRH EQ .poll_new
        LDI r2 3               // D => Miner
        JMP .poll_store
    .poll_new
    LDI r2 2
    AND r1 r2 r2
    BRH EQ .poll_game
        LDI r2 5               // S => Attack
        JMP .poll_store
    .poll_game
    LDI r2 4                   // J or K => New Game
    .poll_store
    STR r0 r2 6
    .poll_done
    RET

// Your order, if there is one
.human_orders
    LOD r0 r1 6
    CMP r1 r0
    BRH EQ .orders_done
    STR r0 r0 6
    LDI r2 4
    CMP r1 r2
    BRH EQ .orders_done        // New Game only counts after the game
    LDI r2 5
    CMP r1 r2
    BRH NE .orders_spawn
        LDI r2 22
        LDI r3 1
        STR r2 r3 0            // S: your army attacks now
        RET
    .orders_spawn
    LDI r11 0
    CAL .spawn
    .orders_done
    RET

// >>>>>>>>>>>>>>>> Economy <<<<<<<<<<<<<<<<
//
// Spawn a unit, r1 = Type, r11 = Owner
// Does nothing if the owner cannot pay or all 6 slots are used
.spawn
    ADD r1 r1 r2
    ADD r2 r2 r2
    ADD r2 r2 r2
    ADI r2 24                  // pointer => stats of the type
    LOD r2 r3 6                // cost
    LOD r11 r4 0               // money of the owner
    CMP r4 r3
    BRH LT .spawn_done         // not enough
    LDI r5 96
    CMP r11 r0
    BRH EQ .spawn_find
    LDI r5 144
    .spawn_find
    LDI r6 6
    .spawn_slot
        LOD r5 r7 0
        CMP r7 r0
        BRH EQ .spawn_free
        ADI r5 8
        DEC r6
        BRH NE .spawn_slot
    RET                        // no free slot
    .spawn_free
    SUB r4 r3 r4
    STR r11 r4 0               // pay
    STR r5 r1 0                // type
    LOD r0 r7 -2               // RNG (254)
    LDI r8 7
    AND r7 r8 r7
    ADI r7 12
    STR r5 r7 1                // x = 12 - 19
    LDI r7 7
    CMP r11 r0
    BRH EQ .spawn_y
    LDI r7 24
    .spawn_y
    STR r5 r7 2                // y
    LOD r2 r7 0
    STR r5 r7 3                // health
    STR r5 r0 4
    STR r5 r0 5
    CMP r11 r0
    BRH NE .spawn_done
    STR r0 r4 -6               // show number (250)
    .spawn_done
    RET

// Money + Income every 8 ticks
.payday
    LDI r1 7
    AND r14 r1 r1
    BRH NE .payday_done
    LOD r0 r2 0
    LOD r0 r3 2
    ADD r2 r3 r2
    BRH LT .payday_you
        LDI r2 255
    .payday_you
    STR r0 r2 0
    STR r0 r2 -6               // show number (250)
    LOD r0 r2 1
    LOD r0 r3 3
    ADD r2 r3 r2
    BRH LT .payday_computer
        LDI r2 255
    .payday_computer
    STR r0 r2 1
    .payday_done
    RET

// Your army attacks on its own when there are 4 fighters or all 6 slots are used (or when you press S)
// and keeps attacking until no fighter is left
.human_army
    LDI r1 7
    AND r14 r1 r1
    BRH NE .army_done
    LDI r5 96
    LDI r6 6
    LDI r9 0                   // fighters
    LDI r12 0                  // units
    .army_count
        LOD r5 r7 0
        CMP r7 r0
        BRH EQ .army_next
        INC r12
        LDI r8 3
        CMP r7 r8
        BRH EQ .army_next
        INC r9
        .army_next
        ADI r5 8
        DEC r6
        BRH NE .army_count
    LDI r2 22
    LOD r2 r3 0
    CMP r9 r0
    BRH NE .army_alive
        LDI r3 0               // no fighters left
    .army_alive
    LDI r4 4
    CMP r9 r4
    BRH LT .army_full
        LDI r3 1               // 4 fighters, attack
    .army_full
    LDI r4 6
    CMP r12 r4
    BRH LT .army_flag          // there is still room for more units
    LDI r4 2
    CMP r9 r4
    BRH LT .army_flag
        LDI r3 1               // all 6 slots are used and 2 are fighters, attack
    .army_flag
    STR r2 r3 0
    .army_done
    RET

// The computer, every 16 ticks it spawns a unit if it can pay
// It wants 1 miner, then an army, a second miner once it has 3 fighters
// Its fighters wait at home until there are 4 (or all 6 slots are used), then they all attack (Mem[23] = 1) until none are left
.computer_ai
    LDI r1 15
    AND r14 r1 r1
    BRH NE .ai_done
    LDI r5 144
    LDI r6 6
    LDI r9 0                   // miners
    LDI r12 0                  // fighters
    .ai_count
        LOD r5 r7 0
        CMP r7 r0
        BRH EQ .ai_count_next
        LDI r8 3
        CMP r7 r8
        BRH NE .ai_fighter_count
        INC r9
        JMP .ai_count_next
        .ai_fighter_count
        INC r12
        .ai_count_next
        ADI r5 8
        DEC r6
        BRH NE .ai_count
    LDI r2 23
    LOD r2 r3 0                // attacking?
    CMP r12 r0
    BRH NE .ai_army
        LDI r3 0               // no fighters left, wait for the next army
    .ai_army
    LDI r4 4
    CMP r12 r4
    BRH LT .ai_full
        LDI r3 1               // 4 fighters, attack
    .ai_full
    ADD r9 r12 r4
    LDI r5 6
    CMP r4 r5
    BRH LT .ai_flag            // there is still room for more units
    LDI r5 2
    CMP r12 r5
    BRH LT .ai_flag
        LDI r3 1               // all 6 slots are used and 2 are fighters, attack
    .ai_flag
    STR r2 r3 0
    CMP r9 r0
    BRH NE .ai_second_miner
        LDI r1 3               // no miner
        JMP .ai_spawn
    .ai_second_miner
    LDI r8 2
    CMP r9 r8
    BRH GE .ai_fighter
    LDI r8 3
    CMP r12 r8
    BRH LT .ai_fighter
        LDI r1 3               // 3 fighters and only 1 miner
        JMP .ai_spawn
    .ai_fighter
        LOD r0 r1 -2           // RNG (254)
        LDI r2 1
        AND r1 r2 r1
        INC r1                 // 1 Warrior or 2 Archer
    .ai_spawn
    LDI r11 1
    CAL .spawn
    .ai_done
    RET

// >>>>>>>>>>>>>>>> Units <<<<<<<<<<<<<<<<
//
// Every unit acts every 4th tick, spread over the 4 ticks by its slot
.units
    LDI r8 96
    .unit_slot
        CAL .poll
        LOD r8 r1 0
        CMP r1 r0
        BRH EQ .unit_next      // no unit in this slot
        RSH r8 r2
        RSH r2 r2
        RSH r2 r2              // slot
        ADD r2 r14 r2
        LDI r3 3
        AND r2 r3 r2
        BRH NE .unit_next
        CAL .act
        .unit_next
        ADI r8 8
        LDI r2 192
        CMP r8 r2
        BRH LT .unit_slot
    RET

// One unit acts, r8 = Pointer => Unit, r1 = Type
.act
    LDI r11 0
    LDI r2 144
    CMP r8 r2
    BRH LT .act_owner
        LDI r11 1              // the computer
    .act_owner
    ADD r1 r1 r10
    ADD r10 r10 r10
    ADD r10 r10 r10
    ADI r10 24                 // pointer => stats
    LOD r8 r6 1                // x
    LOD r8 r7 2                // y
    LDI r2 3
    CMP r1 r2
    BRH EQ .miner

    // >>>>> Warrior and Archer
    //
    LOD r8 r2 4                // cooldown
    CMP r2 r0
    BRH EQ .fighter_look
        DEC r2
        STR r8 r2 4
    .fighter_look
    CAL .find_target           // r1 = distance, r4 = target (0 = the base)
    LOD r10 r2 3               // range
    CMP r2 r1
    BRH LT .fighter_walk       // out of range
    LOD r8 r2 4
    CMP r2 r0
    BRH NE .fighter_done       // still cooling down
    CAL .attack
    .fighter_done
    RET
    .fighter_walk
    LDI r2 22
    ADD r2 r11 r2
    LOD r2 r3 0                // Mem[22 + owner]
    CMP r3 r0
    BRH NE .fighter_go         // the army attacks
    LDI r2 10
    CMP r2 r1
    BRH GE .fighter_go         // an enemy is close, defend
    RET                        // wait at home
    .fighter_go
    CMP r4 r0
    BRH EQ .walk_base
        LOD r4 r2 1
        LOD r4 r3 2
        JMP .walk
    .walk_base
        LDI r2 16
        LDI r3 21
        SUB r3 r11 r3
        LOD r3 r3 0            // y of the base of the enemy
    .walk
    CAL .move_toward
    STR r8 r6 1
    STR r8 r7 2
    RET

// >>>>> Miner
//
.miner
    LOD r8 r1 5                // carrying gold?
    CMP r1 r0
    BRH NE .miner_back
    MOV r11 r5
    ADI r5 16
    LOD r5 r2 0                // x of the mine
    LOD r5 r3 2                // y of the mine
    CAL .distance
    LDI r4 2
    CMP r4 r1
    BRH LT .miner_walk         // not at the mine yet
    LOD r8 r4 4                // mining
    INC r4
    LDI r5 6
    CMP r4 r5
    BRH LT .miner_mining
        LDI r4 0
        LDI r5 1
        STR r8 r5 5            // gold
    .miner_mining
    STR r8 r4 4
    RET
    .miner_walk
    CAL .move_toward
    STR r8 r6 1
    STR r8 r7 2
    RET
    .miner_back
    MOV r11 r3
    ADI r3 20
    LOD r3 r3 0                // y of the own base
    LDI r2 16
    CAL .distance
    LDI r4 6
    CMP r4 r1
    BRH LT .miner_walk         // not at the base yet
    STR r8 r0 5                // deliver the gold
    STR r8 r0 4
    LOD r11 r2 0
    ADI r2 10
    BRH LT .miner_paid
        LDI r2 255
    .miner_paid
    STR r11 r2 0               // money + 10
    LOD r11 r2 2
    LDI r3 4
    CMP r2 r3
    BRH GE .miner_income
        INC r2
        STR r11 r2 2           // income + 1
    .miner_income
    CMP r11 r0
    BRH NE .miner_done
    LOD r0 r2 0
    STR r0 r2 -6               // show number (250)
    .miner_done
    RET

// Chebyshev distance between (r6, r7) and (r2, r3), r1 = max(|dx|, |dy|)
// Clobbers r4, r5
.distance
    SUB r6 r2 r4
    BRH GE .distance_x
    SUB r2 r6 r4
    .distance_x
    SUB r7 r3 r5
    BRH GE .distance_y
    SUB r3 r7 r5
    .distance_y
    MOV r4 r1
    CMP r4 r5
    BRH GE .distance_done
    MOV r5 r1
    .distance_done
    RET

// One pixel towards (r2, r3), also diagonal. Moves (r6, r7)
.move_toward
    CMP r6 r2
    BRH EQ .toward_x
    BRH LT .toward_right
        DEC r6
        JMP .toward_x
    .toward_right
        INC r6
    .toward_x
    CMP r7 r3
    BRH EQ .toward_done
    BRH LT .toward_up
        DEC r7
        RET
    .toward_up
        INC r7
    .toward_done
    RET

// >>>>>>>>>>>>>>>> Combat <<<<<<<<<<<<<<<<
//
// The nearest enemy of the unit at (r6, r7), r11 = Owner
// r1 = Distance, r4 = Pointer => Enemy Unit (0 for the Base of the enemy)
// The Base counts as a Unit 4 Pixels wide, Clobbers r2, r3, r5, r9, r12
.find_target
    LDI r1 255
    LDI r4 0
    LDI r9 144
    CMP r11 r0
    BRH EQ .target_go
    LDI r9 96
    .target_go
    LDI r12 6
    .target_enemy
        LOD r9 r2 0
        CMP r2 r0
        BRH EQ .target_next
        LOD r9 r2 1            // x of the enemy
        SUB r6 r2 r3
        BRH GE .target_dx
        SUB r2 r6 r3
        .target_dx             // r3 = |dx|
        LOD r9 r2 2            // y of the enemy
        SUB r7 r2 r5
        BRH GE .target_dy
        SUB r2 r7 r5
        .target_dy             // r5 = |dy|
        CMP r3 r5
        BRH GE .target_max
        MOV r5 r3              // r3 = max(|dx|, |dy|)
        .target_max
        CMP r3 r1
        BRH GE .target_next
        MOV r3 r1
        MOV r9 r4
        .target_next
        ADI r9 8
        DEC r12
        BRH NE .target_enemy
    LDI r2 21
    SUB r2 r11 r2
    LOD r2 r3 0                // y of the base of the enemy
    LDI r2 16
    SUB r6 r2 r5
    BRH GE .base_dx
    SUB r2 r6 r5
    .base_dx                   // r5 = |x - 16|
    SUB r7 r3 r2
    BRH GE .base_dy
    SUB r3 r7 r2
    .base_dy                   // r2 = |y - base y|
    CMP r5 r2
    BRH GE .base_max
    MOV r2 r5
    .base_max                  // r5 = max
    LDI r2 4
    SUB r5 r2 r5               // the base has a radius of 4
    BRH GE .base_distance
    LDI r5 0
    .base_distance
    CMP r5 r1
    BRH GE .target_done        // a unit is nearer
    MOV r5 r1
    LDI r4 0
    .target_done
    RET

// The unit r8 attacks its target r4 (0 = the base), r10 = Stats, r11 = Owner
// An Archer shows its Arrow, the Cooldown starts, the attack can miss, Damage = Attack - Defense (1 at least)
.attack
    LOD r8 r1 0
    LDI r2 2
    CMP r1 r2
    BRH NE .attack_roll
        CMP r4 r0
        BRH EQ .arrow_base
        LOD r4 r2 1
        LOD r4 r3 2
        JMP .arrow_mid
        .arrow_base
        LDI r2 16
        LDI r3 21
        SUB r3 r11 r3
        LOD r3 r3 0
        .arrow_mid
        ADD r6 r2 r2
        RSH r2 r2              // x half way
        ADD r7 r3 r3
        RSH r3 r3              // y half way
        STR r8 r2 6
        STR r8 r3 7
        LDI r2 2
        STR r8 r2 5            // the arrow shows for 2 frames
    .attack_roll
    LOD r10 r2 4
    STR r8 r2 4                // cooldown
    LOD r10 r2 5               // miss mask
    LOD r0 r3 -2               // RNG (254)
    AND r3 r2 r3
    BRH EQ .attack_done        // missed
    LOD r10 r2 1               // attack
    CMP r4 r0
    BRH NE .attack_unit
    LDI r3 5
    SUB r3 r11 r3              // Mem[4 + enemy]
    LOD r3 r5 0
    SUB r5 r2 r5
    BRH GE .attack_base
    LDI r5 0
    .attack_base
    STR r3 r5 0                // base health
    RET
    .attack_unit
    LOD r4 r5 0
    ADD r5 r5 r5
    ADD r5 r5 r5
    ADD r5 r5 r5
    ADI r5 24                  // pointer => stats of the target
    LOD r5 r3 2                // defense
    SUB r2 r3 r2
    BRH LT .attack_one
    CMP r2 r0
    BRH NE .attack_hit
    .attack_one
    LDI r2 1
    .attack_hit
    LOD r4 r5 3                // health of the target
    SUB r5 r2 r5
    BRH GE .attack_health
    LDI r5 0
    .attack_health
    STR r4 r5 3
    CMP r5 r0
    BRH NE .attack_done
    STR r4 r0 0                // dead
    .attack_done
    RET

// Is a base destroyed?
.check_bases
    LOD r0 r1 4
    CMP r1 r0
    BRH NE .bases_computer
        LDI r13 2
        CAL .say_lose
        RET
    .bases_computer
    LOD r0 r1 5
    CMP r1 r0
    BRH NE .bases_done
        LDI r13 1
        CAL .say_win
    .bases_done
    RET

// >>>>>>>>>>>>>>>> Graphics <<<<<<<<<<<<<<<<
//
// Clear the screen, draw the world and the units, flush
.draw
    STR r15 r0 6               // clear screen buffer (246)
    CAL .draw_world
    CAL .draw_units
    STR r15 r0 5               // flush screen buffer (245)
    RET

.draw_world
    // >>>>> Sections
    //
    LDI r3 10
    CAL .dots
    LDI r3 21
    CAL .dots

    // >>>>> Bases
    //
    LDI r1 12
    LDI r2 20
    LDI r3 0
    CAL .hline
    LDI r1 12
    LDI r2 20
    LDI r3 3
    CAL .hline
    LDI r1 12
    LDI r2 1
    LDI r3 2
    CAL .vline
    LDI r1 20
    LDI r2 1
    LDI r3 2
    CAL .vline
    LDI r1 12
    LDI r2 20
    LDI r3 31
    CAL .hline
    LDI r1 12
    LDI r2 20
    LDI r3 28
    CAL .hline
    LDI r1 12
    LDI r2 29
    LDI r3 30
    CAL .vline
    LDI r1 20
    LDI r2 29
    LDI r3 30
    CAL .vline

    // >>>>> Health bars, 1 pixel for 8 health
    //
    LOD r0 r2 4
    RSH r2 r2
    RSH r2 r2
    RSH r2 r2
    LDI r1 1
    LDI r3 4
    CAL .bar
    LOD r0 r2 5
    RSH r2 r2
    RSH r2 r2
    RSH r2 r2
    LDI r1 1
    LDI r3 27
    CAL .bar

    // >>>>> Mines
    //
    LDI r5 16
    LOD r5 r2 0
    LOD r5 r3 2
    LDI r1 74
    CAL .draw_sprite
    LDI r5 16
    LOD r5 r2 1
    LOD r5 r3 3
    LDI r1 74
    CAL .draw_sprite
    RET

// The units, with the gold of the miners and the arrows of the archers
.draw_units
    LDI r8 96
    .draw_unit
        LOD r8 r1 0
        CMP r1 r0
        BRH EQ .draw_unit_next
        LDI r2 144
        CMP r8 r2
        BRH LT .draw_yours
        ADI r1 2               // sprite 3 - 5 for the computer
        JMP .draw_sprite_index
        .draw_yours
        DEC r1                 // sprite 0 - 2
        .draw_sprite_index
        ADD r1 r1 r2           // 2 * sprite
        ADD r2 r1 r1           // 3 * sprite
        ADI r1 56
        LOD r8 r2 1
        LOD r8 r3 2
        CAL .draw_sprite

        LOD r8 r1 0
        LDI r2 3
        CMP r1 r2
        BRH NE .draw_arrow
            LOD r8 r2 5
            CMP r2 r0
            BRH EQ .draw_unit_next
            LOD r8 r2 1
            LOD r8 r3 2
            ADI r3 2
            STR r15 r2 0
            STR r15 r3 1
            STR r15 r0 2       // the gold, above the head
            JMP .draw_unit_next
        .draw_arrow
        LDI r2 2
        CMP r1 r2
        BRH NE .draw_unit_next
            LOD r8 r2 5
            CMP r2 r0
            BRH EQ .draw_unit_next
            DEC r2
            STR r8 r2 5
            LOD r8 r2 6
            LOD r8 r3 7
            STR r15 r2 0
            STR r15 r3 1
            STR r15 r0 2       // the arrow
        .draw_unit_next
        ADI r8 8
        LDI r2 192
        CMP r8 r2
        BRH LT .draw_unit
    RET

// A sprite of 3 x 3 pixels, centered at (r2, r3), r1 = Pointer => 3 Rows
.draw_sprite
    DEC r2
    MOV r3 r5
    INC r5                     // y of the top row
    LDI r4 3
    .sprite_row
        LOD r1 r6 0
        CMP r6 r0
        BRH EQ .sprite_skip
        STR r15 r5 1           // pixel Y (241)
        MOV r2 r7
        ADD r6 r6 r6
        BRH LT .sprite_c0
            STR r15 r7 0       // pixel X (240)
            STR r15 r0 2       // write pixel (242)
        .sprite_c0
        INC r7
        ADD r6 r6 r6
        BRH LT .sprite_c1
            STR r15 r7 0
            STR r15 r0 2
        .sprite_c1
        INC r7
        ADD r6 r6 r6
        BRH LT .sprite_c2
            STR r15 r7 0
            STR r15 r0 2
        .sprite_c2
        .sprite_skip
        INC r1
        DEC r5
        DEC r4
        BRH NE .sprite_row
    RET

// A dotted line, a dot every 4 pixels, r3 = Y
.dots
    STR r15 r3 1
    LDI r1 0
    .dot
        STR r15 r1 0
        STR r15 r0 2
        ADI r1 4
        LDI r2 32
        CMP r1 r2
        BRH LT .dot
    RET

// A bar of r2 pixels from x = r1 at y = r3
.bar
    CMP r2 r0
    BRH EQ .bar_done
    STR r15 r3 1
    .bar_pixel
        STR r15 r1 0
        STR r15 r0 2
        INC r1
        DEC r2
        BRH NE .bar_pixel
    .bar_done
    RET

// Horizontal line, r1 = X Start, r2 = X End, r3 = Y
.hline
    STR r15 r3 1
    .hline_pixel
        STR r15 r1 0
        STR r15 r0 2
        CMP r1 r2
        BRH EQ .hline_done
        INC r1
        JMP .hline_pixel
    .hline_done
    RET

// Vertical line, r1 = X, r2 = Y Start, r3 = Y End
.vline
    STR r15 r1 0
    .vline_pixel
        STR r15 r2 1
        STR r15 r0 2
        CMP r2 r3
        BRH EQ .vline_done
        INC r2
        JMP .vline_pixel
    .vline_done
    RET

// >>>>>>>>>>>>>>>> Text <<<<<<<<<<<<<<<<
//

.say_battle
    STR r0 r0 -7               // clear character buffer (249)
    LDI r1 "B"
    STR r15 r1 7               // write character (247)
    LDI r1 "A"
    STR r15 r1 7
    LDI r1 "T"
    STR r15 r1 7
    LDI r1 "T"
    STR r15 r1 7
    LDI r1 "L"
    STR r15 r1 7
    LDI r1 "E"
    STR r15 r1 7
    STR r0 r0 -8               // flush character buffer (248)
    RET

.say_win
    STR r0 r0 -7               // clear character buffer (249)
    LDI r1 "Y"
    STR r15 r1 7               // write character (247)
    LDI r1 "O"
    STR r15 r1 7
    LDI r1 "U"
    STR r15 r1 7
    LDI r1 " "
    STR r15 r1 7
    LDI r1 "W"
    STR r15 r1 7
    LDI r1 "I"
    STR r15 r1 7
    LDI r1 "N"
    STR r15 r1 7
    STR r0 r0 -8               // flush character buffer (248)
    RET

.say_lose
    STR r0 r0 -7               // clear character buffer (249)
    LDI r1 "Y"
    STR r15 r1 7               // write character (247)
    LDI r1 "O"
    STR r15 r1 7
    LDI r1 "U"
    STR r15 r1 7
    LDI r1 " "
    STR r15 r1 7
    LDI r1 "L"
    STR r15 r1 7
    LDI r1 "O"
    STR r15 r1 7
    LDI r1 "S"
    STR r15 r1 7
    LDI r1 "E"
    STR r15 r1 7
    STR r0 r0 -8               // flush character buffer (248)
    RET