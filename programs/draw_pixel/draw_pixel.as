LDI r1 6
LDI r2 10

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