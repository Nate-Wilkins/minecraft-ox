// >>>>>>>>>>>>>>>> Bouncing Ball <<<<<<<<<<<<<<<<
//
// Author:      Nate-Wilkins
// Description: A ball that bounces around the screen.
//
// // // // // // // // // // // // // //
//
// __Ball__
// r1 - X
// r2 - Y
// r3 - VelocityX
// r4 - VelocityY
//
// // // // // // // // // // // // // //
//
// >>>>>>>>>>>>>>>> Setup <<<<<<<<<<<<<<<<
//
LDI r1 20
LDI r2 5 
LDI r3 1
LDI r4 1
LDI r5 31
//
// >>>>>>>>>>>>>>>> Game Loop <<<<<<<<<<<<<<<<
//
.game_loop
	// >>>>>>>>>> Hitwall <<<<<<<<<<
	// 
	// X Hit -> Left || Right
	CMP r1 r0
	BRH eq .flip_x
	CMP r1 r5
	BRH eq .flip_x
	JMP .keep_x
	.flip_x
	SUB r0 r3 r3
	.keep_x
	//
	// Y Hit -> Top || Bottom
	CMP r2 r0
	BRH eq .flip_y
	CMP r2 r5
	BRH eq .flip_y
	JMP .keep_y
	.flip_y
	SUB r0 r4 r4
	.keep_y
	//
	// >>>>>>>>>> Move <<<<<<<<<<
	//
	// X += VelocityX
	//
	ADD r1 r3 r1
	// Y += VelocityY
	//
	ADD r2 r4 r2
	//
	// >>>>>>>>>> Draw <<<<<<<<<<
	//
	LDI r15 pixel_x
	STR r15 r1
	LDI r15 pixel_y
	STR r15 r2
	LDI r15 draw_pixel
	STR r15 r0
	
	LDI r15 buffer_screen
	STR r15 r0
	
	LDI r15 clear_pixel
	STR r15 r0
	
JMP .game_loop
HLT