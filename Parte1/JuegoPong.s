#INITIALIZATION
li a0, LED_MATRIX_0_BASE
li a1, LED_MATRIX_0_WIDTH
li a2, LED_MATRIX_0_HEIGHT
li a3, D_PAD_0_BASE #Base memory address of the D-Pad buttons; each button is selected with an offset
#Initialization of required constants
li s0, 0 #s0 holds the Player 1 score, initially zero
li s1, 0 #s1 holds the Player 2 score, initially zero
li s11, 0xFFFFFF #White color
li s2, 5 #Paddle size
li s4, 0x00000001 #Value read when a button is pressed
sw a0, 0(gp) #Store the LED matrix base address and dimensions in memory using the global pointer 
sw a1, 4(gp)
sw a2, 8(gp) 
#INITIALIZATION OF THE SHADOW MATRIX IN MEMORY
#Define a label for the memory region
.bss
Matrix: .zero  3500         #Reserve 3500 bytes in the .bss section
.text
la t0, Matrix               #Load the address of the label into a register using la (load address)
lw t1,0(gp)                 #Load the LED matrix base address
lw t2, 4(gp)                #Load the width and height
lw t3, 8(gp)
######################################################################################################################################################################################################################################################################################################################################################################
srli t5, t3, 1       #height/2 = y_c
srli t4,t2, 1        #width/2 = x_c
mul t5,t5,t2         #height/2*width
add t4, t4,t5        #height/2*width+width/2
slli t4, t4, 2       #(height/2*width+width/2)*4
add t4,t4,t1         #base+(height/2*width+width/2)*4: address of the LED matrix center 
sw t4,28(gp)         #Store the exact center of the LED matrix at gp+28
######################################################################################################################################################################################################################################################################################################################################################################
#Store the offset required to map the LED matrix to the shadow matrix
sub s8,t0,t1             #Shadow base - LED base: LED base + offset + s8 = corresponding shadow matrix address
slli a0,t3,2             #height*4
mul t3 ,a0,t2            #width*height*4
slli a1,t2,2             #width*4
sub t3,t3,a1             #width*height*4-width*4: offset of the first position in the last row
add t1,t3,t0             #Address of the first LED of the last row
addi t3,a1,-4            #width*4-4
add t3,t3,t0             #width*4-4+base
li a2,1                  #Load the identifier values to be stored in the shadow matrix
li a3,2
li a4,3
li a5,4
mv a6,t0                #Copy the starting address of the shadow matrix to another register
mv t2, zero             #Initialize t2 to zero
ones_and_twos:
    sw a2, 0(t0)                            #Write a 1 in the top row
    sw a4, 0(t1)                            #Write a 3 in the bottom row
    addi t0,t0,4                            #Advance one position in the top row
    addi t1,t1,4                            #Advance one position in the bottom row
    addi t2,t2,4                            #Increment the counter
    bgt  a1,t2,ones_and_twos                #If width*4 > counter, repeat ones_and_twos
    mv t2, zero                             #Reset t2 to zero
threes_and_fours:
    sw a5, 0(a6)                        #Write a 4 in the left column
    sw a3, 0(t3)                        #Write a 2 in the right column
    add a6,a6,a1                        #Advance one full row
    add t3,t3,a1
    addi t2,t2,4                        #Increment the counter by 4
    bgt  a0,t2,threes_and_fours        #If height*4 > counter, repeat threes_and_fours
###################################################################################################################################################################################
    #Graphics initialization
    lw a0, 0(gp)            # Reload the LED matrix base address into a0 to avoid mixing values
    lw a2, 8(gp)            # Reload the actual height into a2 as the divider limit
    jal DRAW_DIVIDER #Draw the dividing line
    jal DRAW_PADDLES #Draw the paddles
###################################################################################################################################################################################
    #MOVEMENT INITIALIZATION 
    #Compute the offset applied to the current position for each movement type
    #Diagonal down-right (DIAG_2)
    lw t0, 4(gp)             #Load the width
    slli t0, t0, 2           #width*4
    addi t1, t0, 4           #width*4+4
    sw t1, 16(gp)            #Store this offset at gp+16

    #Diagonal down-left (DIAG_3)
    addi t1, t0, -4          #width*4-4
    sw t1, 20(gp)            #Store this offset at gp+20

    #Diagonal up-right (DIAG_1)
    addi t2,zero,-1            #t2 = -1
    mul t0, t0,t2            #width*4*-1
    addi t1, t0, 4           #width*-4+4
    sw t1, 12(gp)            #Store this offset at gp+12

    #Diagonal up-left (DIAG_4)
    addi t1, t0, -4          #width*-4-4
    sw t1, 24(gp)            #Store this offset at gp+24    
###################################################################################################################################################################################
#The game ends when a player reaches 3 points
    #MAIN LOOP    
    li a3, D_PAD_0_BASE     # Ensure a3 points to the D-Pad buttons
    #Set the initial position and direction, which depend on who scored (by default, the ball moves to the right, toward P2)
P1_just_scored:
    lw s10,28(gp)       #Load the matrix center as the initial position 
    li s9, 1            #Direction: diagonal up-right
    j Main
P2_just_scored:
    lw s10,28(gp)       #Load the matrix center as the initial position
    li s9, 3            #Direction: diagonal down-left 
Main:
    jal UPDATE_PADDLES #Read the D-Pad, move the paddles and enforce their limits 
    jal PADDLES_ID #Assign an identifier to each paddle LED
    jal ball_movement_cycle
    j Main
###################################################################################################################################################################################
POINT_P1:                #Point for the left paddle
    addi sp,sp,16        #This label is always reached from a movement routine, so the stack must be restored
    sw zero, 0(s10)      #Turn off the last ball LED
    addi s0,s0,1
    li t0,3
    beq s0, t0, P1_Wins    #Check whether Player 1 has scored 3 points
    j P1_just_scored
POINT_P2:                #Point for the right paddle
    addi sp,sp,16        #This label is always reached from a movement routine, so the stack must be restored
    sw zero, 0(s10)      #Turn off the last ball LED
    addi s1,s1,1   
    li t0,3
    beq s1, t0, P2_Wins    #Check whether Player 2 has scored 3 points
    j P2_just_scored    
    
P1_Wins:                 #The left player scored 3 points and won
    jal Reset_matrix     #Turn off all LEDs
    jal Draw_PWINS       #Draw "P" and "WINS"; returns a0=(x_c, y_c-6) and t1=width*4
    #Draw the digit 1 (columns x_c to x_c+2, rows y_c-6 to y_c-2)
    mv t3, a0            #Copy the position (x_c, y_c-6) to t3
    sw s11, 4(t3)        #Row y_c-6: turn on x_c+1
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c-5: turn on x_c
    sw s11, 4(t3)        #Row y_c-5: turn on x_c+1
    add t3, t3, t1       #Move down one row
    sw s11, 4(t3)        #Row y_c-4: turn on x_c+1
    add t3, t3, t1       #Move down one row
    sw s11, 4(t3)        #Row y_c-3: turn on x_c+1
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c-2: turn on x_c
    sw s11, 4(t3)        #Row y_c-2: turn on x_c+1
    sw s11, 8(t3)        #Row y_c-2: turn on x_c+2
    j Game_Over

P2_Wins:                 #The right player scored 3 points and won
    jal Reset_matrix     #Turn off all LEDs
    jal Draw_PWINS       #Draw "P" and "WINS"; returns a0=(x_c, y_c-6) and t1=width*4
    #Draw the digit 2 (columns x_c+1 to x_c+4, rows y_c-6 to y_c-2)
    mv t3, a0            #Copy the position (x_c, y_c-6) to t3
    sw s11, 4(t3)        #Row y_c-6: turn on x_c+1
    sw s11, 8(t3)        #Row y_c-6: turn on x_c+2
    sw s11, 12(t3)       #Row y_c-6: turn on x_c+3
    sw s11, 16(t3)       #Row y_c-6: turn on x_c+4
    add t3, t3, t1       #Move down one row
    sw s11, 16(t3)       #Row y_c-5: turn on x_c+4
    add t3, t3, t1       #Move down one row
    sw s11, 4(t3)        #Row y_c-4: turn on x_c+1
    sw s11, 8(t3)        #Row y_c-4: turn on x_c+2
    sw s11, 12(t3)       #Row y_c-4: turn on x_c+3
    sw s11, 16(t3)       #Row y_c-4: turn on x_c+4
    add t3, t3, t1       #Move down one row
    sw s11, 4(t3)        #Row y_c-3: turn on x_c+1
    add t3, t3, t1       #Move down one row
    sw s11, 4(t3)        #Row y_c-2: turn on x_c+1
    sw s11, 8(t3)        #Row y_c-2: turn on x_c+2
    sw s11, 12(t3)       #Row y_c-2: turn on x_c+3
    sw s11, 16(t3)       #Row y_c-2: turn on x_c+4
    j Game_Over

Game_Over:               #End of the game; remain in this loop
    j Game_Over

###################################################################################################################################################################################
#Draw_PWINS: draws "P" (rows y_c-6 to y_c-2) and "WINS" (rows y_c+1 to y_c+5)
#Returns a0 = position (x_c, y_c-6) where the digit is drawn, and t1 = width*4
#Does not call other functions, so the value of ra is preserved
###################################################################################################################################################################################
Draw_PWINS:
    lw t0, 28(gp)        #Load the center position (x_c, y_c)
    lw t1, 4(gp)         #Load the width
    slli t1, t1, 2       #width*4: offset to move down one row
    li t2, -6            #Move 6 rows above the center
    mul t2, t1, t2       #width*4*-6
    add a0, t0, t2       #center+width*4*-6 = position (x_c, y_c-6)

    #Draw the letter P (columns x_c-5 to x_c-2, rows y_c-6 to y_c-2)
    addi t3, a0, -20     #Move back 5 columns: t3 = (x_c-5, y_c-6)
    sw s11, 0(t3)        #Row y_c-6: turn on x_c-5
    sw s11, 4(t3)        #Row y_c-6: turn on x_c-4
    sw s11, 8(t3)        #Row y_c-6: turn on x_c-3
    sw s11, 12(t3)       #Row y_c-6: turn on x_c-2
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c-5: turn on x_c-5
    sw s11, 12(t3)       #Row y_c-5: turn on x_c-2
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c-4: turn on x_c-5
    sw s11, 4(t3)        #Row y_c-4: turn on x_c-4
    sw s11, 8(t3)        #Row y_c-4: turn on x_c-3
    sw s11, 12(t3)       #Row y_c-4: turn on x_c-2
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c-3: turn on x_c-5
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c-2: turn on x_c-5

    add t4, t0, t1       #center+width*4: t4 = (x_c, y_c+1), the first row of "WINS"

    #Draw the letter W (columns x_c-9 to x_c-5, rows y_c+1 to y_c+5)
    addi t3, t4, -36     #Move back 9 columns: t3 = (x_c-9, y_c+1)
    sw s11, 0(t3)        #Row y_c+1: turn on x_c-9
    sw s11, 16(t3)       #Row y_c+1: turn on x_c-5
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+2: turn on x_c-9
    sw s11, 16(t3)       #Row y_c+2: turn on x_c-5
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+3: turn on x_c-9
    sw s11, 8(t3)        #Row y_c+3: turn on x_c-7
    sw s11, 16(t3)       #Row y_c+3: turn on x_c-5
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+4: turn on x_c-9
    sw s11, 8(t3)        #Row y_c+4: turn on x_c-7
    sw s11, 16(t3)       #Row y_c+4: turn on x_c-5
    add t3, t3, t1       #Move down one row
    sw s11, 4(t3)        #Row y_c+5: turn on x_c-8
    sw s11, 12(t3)       #Row y_c+5: turn on x_c-6

    #Draw the letter I (column x_c-3, rows y_c+1 to y_c+5)
    addi t3, t4, -12     #Move back 3 columns: t3 = (x_c-3, y_c+1)
    sw s11, 0(t3)        #Row y_c+1: turn on x_c-3
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+2: turn on x_c-3
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+3: turn on x_c-3
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+4: turn on x_c-3
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+5: turn on x_c-3

    #Draw the letter N (columns x_c-1 to x_c+3, rows y_c+1 to y_c+5)
    addi t3, t4, -4      #Move back 1 column: t3 = (x_c-1, y_c+1)
    sw s11, 0(t3)        #Row y_c+1: turn on x_c-1
    sw s11, 16(t3)       #Row y_c+1: turn on x_c+3
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+2: turn on x_c-1
    sw s11, 4(t3)        #Row y_c+2: turn on x_c
    sw s11, 16(t3)       #Row y_c+2: turn on x_c+3
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+3: turn on x_c-1
    sw s11, 8(t3)        #Row y_c+3: turn on x_c+1
    sw s11, 16(t3)       #Row y_c+3: turn on x_c+3
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+4: turn on x_c-1
    sw s11, 12(t3)       #Row y_c+4: turn on x_c+2
    sw s11, 16(t3)       #Row y_c+4: turn on x_c+3
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+5: turn on x_c-1
    sw s11, 16(t3)       #Row y_c+5: turn on x_c+3

    #Draw the letter S (columns x_c+5 to x_c+8, rows y_c+1 to y_c+5)
    addi t3, t4, 20      #Advance 5 columns: t3 = (x_c+5, y_c+1)
    sw s11, 0(t3)        #Row y_c+1: turn on x_c+5
    sw s11, 4(t3)        #Row y_c+1: turn on x_c+6
    sw s11, 8(t3)        #Row y_c+1: turn on x_c+7
    sw s11, 12(t3)       #Row y_c+1: turn on x_c+8
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+2: turn on x_c+5
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+3: turn on x_c+5
    sw s11, 4(t3)        #Row y_c+3: turn on x_c+6
    sw s11, 8(t3)        #Row y_c+3: turn on x_c+7
    sw s11, 12(t3)       #Row y_c+3: turn on x_c+8
    add t3, t3, t1       #Move down one row
    sw s11, 12(t3)       #Row y_c+4: turn on x_c+8
    add t3, t3, t1       #Move down one row
    sw s11, 0(t3)        #Row y_c+5: turn on x_c+5
    sw s11, 4(t3)        #Row y_c+5: turn on x_c+6
    sw s11, 8(t3)        #Row y_c+5: turn on x_c+7
    sw s11, 12(t3)       #Row y_c+5: turn on x_c+8
    ret

Reset_matrix:          #Function that turns off all LEDs on the display
    lw t0,0(gp)        #Load the base address
    lw t1,4(gp)
    lw t2,8(gp)
    slli t1,t1,2
    mul t2,t1,t2       #width*height*4
    add t2,t0,t2       #base+width*height*4
    li t1,0
    Reset_matrix_loop:
        sw t1,0(t0)
        addi t0,t0,4
        blt t0,t2, Reset_matrix_loop
        ret
###################################################################################################################################################################################
DRAW_DIVIDER:
    li t0, 0 #Initialize the counter to 0
    #Row and column calculations
    lw t3, 4(gp) #Load the width stored in memory
    slli t3, t3, 2 #Row size in bytes (width*4)
    #Column calculation
    lw t2, 4(gp) #Load the number of columns stored in memory
    srli t2, t2, 1 #Center column = width/2
    slli t2, t2, 2 #Convert to bytes
    add t2, a0, t2 #Base address + center column offset
    li t5, 12       #12 identifies the dividing line
    li t1,13        #13 identifies the top border and dividing line
    add t4,t2,s8    #Compute the corresponding shadow matrix position
    sw  t1,0(t4)    #Store 13 so the ball does not erase the dividing line here
    j linea_div_start
linea_div:
    beq a2, t0, DRAW_DIVIDER_END #Stop condition: a2 is the line length and t0 is the counter 
##################################################UPDATE TO PREVENT THE BALL FROM ERASING THE LINE######################################################################################
    add t4,t2,s8    #Compute the corresponding shadow matrix position
    sw  t5,0(t4)    #Store 12 so the ball does not erase the dividing line here
#############################################################################################################################################################################################
    linea_div_start:
    sw s11, 0(t2) #Turn on the LED; no additional offset is needed since the column was already included
    add t2, t2, t3 #Advance to the next row
    addi t0, t0, 1 #Increment the counter
    j linea_div #Repeat the loop
DRAW_DIVIDER_END:
    li t0,14
    sw t0,0(t4)
    ret
###################################################################################################################################################################################
DRAW_PADDLES:
    #Initialize the counters
    li t0, 0 #Paddle 1 counter
    li t1, 0 #Paddle 2 counter
    #Recompute the row size, since it is not preserved
    lw t3, 4(gp)
    slli t3, t3, 2
    
    #Initial position of Paddle 1
    mv s5, a0 #s5 is the starting position of Paddle 1 (essential for the identifiers)
    mv t4, a0 #t4 is a working copy of s5, used because s-type registers caused issues in another subroutine
    
    #Compute the position of the right column
    lw t5, 4(gp) #Load the width into t5
    addi t5, t5, -1 #width-1
    slli t5, t5, 2 #Convert to bytes
    add t5, a0, t5 #Add the base address
    mv s7, t5 #Initial position of Paddle 2
###################################################################################################################################################################################
raqueta_1:
    beq t0, s2, raqueta_2 #When the counter reaches 5, continue with the other paddle
    sw s11, 0(t4)
    add t4, t4, t3 #Advance one row
    addi t0, t0, 1 #Increment the counter
    j raqueta_1

raqueta_2:
    beq s2, t1, DRAW_PADDLES_END
    sw s11, 0(t5)
    add t5, t5, t3
    addi t1, t1, 1
    j raqueta_2
###################################################################################################################################################################################
DRAW_PADDLES_END:
    mv s6, t4 #Final position of Paddle 1
    mv s3, t5 #Final position of Paddle 2
    #The initial positions are s5 and s7, respectively
    ret
###################################################################################################################################################################################
UPDATE_PADDLES:
    #Save ra, since this function calls other functions
    addi sp, sp, -16
    sw ra, 0(sp)
    #Column calculation
    lw t3, 4(gp) #Load the width
    slli t3, t3, 2 #Row size in bytes (width*4)
###################################################################################################################################################################################
STATUS_DPAD:
    lw a4, 0x0(a3) #Check whether UP is pressed
    lw a5, 0x4(a3) #Check whether DOWN is pressed
    lw a6, 0x8(a3) #Check whether LEFT is pressed
    lw a7, 0xC(a3) #Check whether RIGHT is pressed
    beq a6, s4, CALL_MOVE_DOWN_P1 #Check whether the button is pressed
    beq a4, s4, CALL_MOVE_UP_P1
    beq a5, s4, CALL_MOVE_DOWN_P2
    beq a7, s4, CALL_MOVE_UP_P2
    j UPDATE_PADDLES_END
###################################################################################################################################################################################
#These calls act as a bridge to UPDATE_PADDLES_END, where the stack is restored, preventing interference between registers reused in other routines
CALL_MOVE_DOWN_P1:
jal MOVE_DOWN_P1
j UPDATE_PADDLES_END

CALL_MOVE_UP_P1:
jal MOVE_UP_P1
j UPDATE_PADDLES_END

CALL_MOVE_DOWN_P2:
jal MOVE_DOWN_P2
j UPDATE_PADDLES_END

CALL_MOVE_UP_P2:
jal MOVE_UP_P2
j UPDATE_PADDLES_END

UPDATE_PADDLES_END:
    #Restore the stack
    lw ra, 0(sp) #Stack
    addi sp, sp, 16 #Stack
    ret
###################################################################################################################################################################################
MOVE_DOWN_P1:
    #Check for a boundary collision
    lw t2, 8(gp) #Load the matrix height
    mul t2, t2, t3 #Total column height in bytes
    lw a0, 0(gp)#Load the base address 
    add t2, a0, t2 #Add the base address to obtain the lower limit of column 0
    bge s6, t2, MOVE_DOWN_ENDS_P1 #Check whether the end of the paddle has reached the lower limit stored in t2
    
    #Executed when the boundary has not been reached
    sw zero, 0(s5) #Turn off the first LED
    add s5, s5, t3 #Advance
    sw s11, 0(s6) #Turn on the next LED below
    add s6, s6, t3 #Advance

MOVE_DOWN_ENDS_P1:
    ret #Exit point used when the paddle attempts to exceed the boundary
###################################################################################################################################################################################
MOVE_UP_P1:
    #Fix 1: corrected the order of operations, which was wrong in previous versions 
    lw a0, 0(gp)
    ble s5, a0, MOVE_UP_ENDS_P1   #If already at row 0, do not move up
    sub s5, s5, t3                #New first LED
    sw s11, 0(s5)                 #Turn it on
    sub s6, s6, t3                #s6 now points to the previous last LED
    sw zero, 0(s6)                #Turn it off (s6 remains one position past the last LED)
MOVE_UP_ENDS_P1:
    ret
###################################################################################################################################################################################
MOVE_DOWN_P2:
    #Compute the bottom-right corner
    lw t5, 4(gp) #Load the width into t5
    addi t5, t5, -1 #width-1
    slli t5, t5, 2 #Convert to bytes
    lw a0, 0(gp)#Load the base address 
    add t5, a0, t5 #Add the base address: first LED of the right column
    lw t6, 8(gp) #Load the height
    mul t6, t6, t3  #Total column height in bytes
    add t6, t5, t6 #Add it to the column address 
    bge s3, t6, MOVE_DOWN_END_P2 #Check whether s3 is greater than or equal to the limit
    #Otherwise, continue normally
    sw zero, 0(s7)
    add s7, s7, t3
    sw s11, 0(s3)
    add s3, s3, t3

MOVE_DOWN_END_P2:
    ret
###################################################################################################################################################################################
MOVE_UP_P2:
    #Compute the top-right corner
    lw t5, 4(gp)
    addi t5, t5, -1
    slli t5, t5, 2
    lw a0, 0(gp)
    add t5, a0, t5             
    ble s7, t5, MOVE_UP_END_P2    #Fix: ble instead of blt; it works so far, but requires further verification
    #Fix 2: corrected the order of operations, as in the previous case
    sub s7, s7, t3
    sw s11, 0(s7)
    sub s3, s3, t3
    sw zero, 0(s3)
MOVE_UP_END_P2:
    ret
###################################################################################################################################################################################
PADDLES_ID:
    #Same calculation used to add or subtract a full row
    lw t3, 4(gp) #Load the width
    slli t3, t3, 2 #Row size in bytes (width*4)
###################################################################################################################################################################################
#Identifier assignment for Paddle 1
PADDLE_1:
    #Check that the paddle is not in row 0, to avoid writing to an unknown memory location
    lw t0, 0(gp) #Load the address of position (0,0) of the LED matrix
    ble s5, t0, P1_IDS
    sub t1, s5, t3 #Otherwise, restore the original shadow matrix value in the row above the first LED, clearing positions the paddle has left
    add t1, t1, s8 #Move to the shadow matrix
    li t2, 4 #Load the identifier of this column 
    sw t2, 0(t1) #Write it
P1_IDS:
    #s5 is the first LED of Paddle 1
    mv t1, s5 #Copy to t1 to avoid modifying s5
    add t1, t1, s8 #Move to the corresponding shadow matrix position
    #LED 1
    li t2, 8 #Identifier for the first LED
    sw t2, 0(t1) #Write it at the computed position
    #LED 2
    add t1, t1, t3 #Advance one row to the next LED
    sw t2, 0(t1) #Write the same identifier at the new address
    #LED 3
    add t1, t1, t3 #Advance another row
    li t2, 9 #Update the identifier
    sw t2, 0(t1)
    #LED 4
    add t1, t1, t3
    li t2, 10
    sw t2, 0(t1)
    #LED 5
    add t1, t1, t3 
    sw t2, 0(t1)
    #Fix 3: next LED, which is not part of the paddle (it is off)
    lw t0, 8(gp) #Load the number of matrix rows
    mul t0, t0, t3 #Rows in bytes
    lw t2, 0(gp) #Base address
    add t0, t0, t2 #Address past the last LED
    bge s6, t0, P1_NO_W
    add t1, t1, t3
    li t5, 4 #Left column. Fix 4: corrected the identifier, which did not match the initialization matrix
    sw t5, 0(t1)
P1_NO_W:
###################################################################################################################################################################################
#Identifier assignment for Paddle 2
PADDLE_2:
    #Check that the paddle is not in row 0, to avoid writing to an unknown memory location
    lw t0, 4(gp) #Width
    addi t0, t0, -1 #width-1
    slli t0, t0, 2 #(width-1)*4: offset to the last column
    lw t5, 0(gp) #Base address
    add t0, t0, t5
    ble s7, t0, P2_IDS
    sub t4, s7, t3 #Otherwise, restore the original shadow matrix value in the row above the first LED, clearing positions the paddle has left
    add t4, t4, s8 #Move to the shadow matrix
    li t5, 2 #Load the identifier of this column 
    sw t5, 0(t4) #Write it
P2_IDS:
    #s7 is the first LED of Paddle 2
    mv t4, s7
    add t4, t4, s8
    #LED 1
    li t5, 5
    sw t5, 0(t4)
    #LED 2
    add t4, t4, t3
    sw t5, 0(t4)
    #LED 3
    add t4, t4, t3
    li t5, 6
    sw t5, 0(t4)
    #LED 4
    add t4, t4, t3
    li t5, 7
    sw t5, 0(t4)
    #LED 5
    add t4, t4, t3 #Also fixed here: t5 is no longer overwritten, since it must keep its previous value
    sw t5, 0(t4)
    #Fix 4: next LED, which is not part of the paddle (it is off)
    lw t0, 4(gp) #Load the width
    addi t0, t0, -1 #Offset to the last column (width-1)
    slli t0, t0, 2 #(width-1)*4
    lw t5, 0(gp) #Base address
    add t0, t0, t5 #Address of the top-right LED
    lw t5, 8(gp)
    mul t5, t5, t3 #height * bytes per row
    add t0,t0, t5
    bge s3, t0, P2_NO_W #Prevent writing outside the known matrix region
    add t4, t4, t3
    li t5, 2 #Right column. Fix 5: corrected the identifier, which pointed to a different border
    sw t5, 0(t4)
P2_NO_W:
    ret
###################################################################################################################################################################################
#MOVEMENT FUNCTION: called with jal MOVE; s9 must hold a value from 1 to 6 according to the desired movement
MOVE:
    li t0,1
    beq s9, t0, DIAG_1
    li t0,2
    beq s9, t0, DIAG_2
    li t0,3
    beq s9, t0, DIAG_3
    li t0,4
    beq s9, t0, DIAG_4
    li t0,5
    beq s9, t0, H_I
    li t0,6
    beq s9, t0, H_D
    #Error cases are checked last, since they are uncommon
    bgt s9, t0, ERROR
    li t0,1
    blt s9,t0,ERROR
MOVE_END:
    li t0, 12              #12 is the dividing line identifier in the shadow matrix
    add t1,s10,s8          #Current position + offset to the shadow matrix
    lw t1,0(t1)
    beq t1, t0,skip
    li t0,13               #13 identifies the top border and dividing line
    beq t1,t0,skip
    li t0,14               #14 identifies the bottom border and dividing line
    beq t1,t0,skip
    sw zero, 0(s10)        #Turn off the current LED
    skip:
    add s10, a0, s10       #Update the position by adding the memory offset
    sw s11,0(s10)          #Turn on the LED at the new position
    ret
DIAG_1:                    #Up-right
    lw a0, 12(gp)
    j MOVE_END
DIAG_2:                    #Down-right
    lw a0, 16(gp)
    j MOVE_END
DIAG_3:                    #Down-left
    lw a0, 20(gp)
    j MOVE_END
DIAG_4:                    #Up-left
    lw a0, 24(gp)
    j MOVE_END
H_I:                       #Horizontal left
    li a0,-4
    j MOVE_END
H_D:                       #Horizontal right
    li a0,4
    j MOVE_END

ERROR:
    #If a value outside the 6 allowed ones is provided, no offset is applied
    #That is, the ball remains in its current position
    li a0,0
    j MOVE_END
###################################################################################################################################################################################
#BALL MOVEMENT LOOP: function executed within the game loop

ball_movement_cycle:
    addi sp,sp,-16      #Save the return address on the stack, since ra will be overwritten
    sw ra, 0(sp)
    jal MOVE            #Move according to the current value of s9, which indicates the current direction
    #Determine the current type of movement
    #Diagonals are the most common case, and the game starts with them, so they are checked first 
    #Check the next position according to the movement, to anticipate a paddle or a point
    #This section runs right after MOVE, so a0 has not been modified; a0
    #holds the offset required to move from the current position to the next one
    #Common calculations before branching to each case
    Q_A:                     #This label allows checking for obstacles again after a bounce (handles critical positions)
    add t0,s10,a0            #t0 = next position in the LED matrix
    add t0, t0,s8            #Add the offset to reach the shadow matrix
    lw a0,0(t0)              #a0 = next position information from the shadow matrix
    add t1,s10,s8            #Current position + offset => current position in the shadow matrix
    lw a1, 0(t1)             #a1 = current position information from the shadow matrix
    
    li t0, 2
    beq s9,t0, NEXT_POS_DIAG_2
    li t0,3
    beq s9,t0, NEXT_POS_DIAG_3
    li t0,1
    beq s9,t0, NEXT_POS_DIAG_1
    li t0,4
    beq s9,t0, NEXT_POS_DIAG_4
    li t0,5
    beq s9,t0, NEXT_POS_H_1
    li t0,6
    beq s9,t0, NEXT_POS_H_2
    K_M:                #Label for "keep moving"
    lw ra,0(sp)
    addi sp,sp,16
    ret
###################################################################################################################################################################################
NEXT_POS_DIAG_2:
    
    #Bottom border?
    li t2,3
    beq  a1,t2,BOUNCE_2
    li t2,14
    beq  a1,t2,BOUNCE_2
    
    #Paddle?
    li t2,5                  #Load into t2 the identifier of the right paddle, upward diagonal zone
    beq a0,t2,P_D_U        
    li t2,6                  #Load into t2 the identifier of the right paddle, horizontal zone
    beq a0,t2,P_D_H           
    li t2,7                  #Load into t2 the identifier of the right paddle, downward diagonal zone
    beq a0,t2,P_D_D     
    #Right vertical border?
    li t2,2                 
    beq a0,t2,POINT_P1         #If the next position is the right wall, register a point 
    #If none of the above apply, the current course is kept
    
    j K_M                   #Otherwise, return without changing course
    P_D_U:
        li s9, 4            #Next movement: diagonal up-left (DIAG_4)
        lw a0, 24(gp)
        j Q_A
    P_D_H:
        li s9, 5            #Next movement: horizontal left (H_I)
        li a0, -4
        j Q_A
    P_D_D:
        li s9, 3            #Next movement: diagonal down-left (DIAG_3)
        lw a0, 20(gp)
        j Q_A
    BOUNCE_1:
        li s9, 2            #Next movement: diagonal down-right (DIAG_2)
        lw a0, 16(gp)
        j Q_A
    BOUNCE_2:
        li s9, 1            #Next movement: diagonal up-right (DIAG_1)
        lw a0, 12(gp)
        j Q_A
        
###################################################################################################################################################################################
NEXT_POS_DIAG_1:
    #Top border?
    li t2,1
    beq a1,t2,BOUNCE_1
    li t2,13
    beq a1,t2,BOUNCE_1
    #Paddle?
    li t2,5                  #Load into t2 the identifier of the right paddle, upward diagonal zone
    beq a0,t2,P_D_U        
    li t2,6                  #Load into t2 the identifier of the right paddle, horizontal zone
    beq a0,t2,P_D_H           
    li t2,7                  #Load into t2 the identifier of the right paddle, downward diagonal zone
    beq a0,t2,P_D_D     
    #Right vertical border?
    li t2,2              
    beq a0,t2,POINT_P1         #If the next position is the right wall, register a point 
    j K_M                   #Otherwise, return without changing course
        
###################################################################################################################################################################################
NEXT_POS_DIAG_3:
    #Bottom border?    
    li t2,3
    beq a1,t2,BOUNCE_3
    li t2,14
    beq  a1,t2,BOUNCE_3
    #Paddle?
    li t2,8                  #Load into t2 the identifier of the left paddle, upward diagonal zone
    beq a0,t2,P_I_U        
    li t2,9                  #Load into t2 the identifier of the left paddle, horizontal zone
    beq a0,t2,P_I_H           
    li t2,10                  #Load into t2 the identifier of the left paddle, downward diagonal zone
    beq a0,t2,P_I_D     
    #Left vertical border?
    li t2,4                 
    beq a0,t2,POINT_P2      #If the next position is the left wall, register a point 
    j K_M                   #Otherwise, return without changing course 
    P_I_U:                  #Bounce off the upper section of the paddle
        li s9, 1
        lw a0, 12(gp)
        j Q_A
    P_I_H:                 #Bounce off the center of the paddle
        li s9, 6
        li a0, 4
        j Q_A
    P_I_D:                 #Bounce off the lower section of the paddle
        li s9, 2
        lw a0, 16(gp)
        j Q_A
    BOUNCE_3:              #Next movement: diagonal up-left (DIAG_4)
        li s9,4
        lw a0, 24(gp)
        j Q_A    
    BOUNCE_4:              #Next movement: diagonal down-left (DIAG_3)
        li s9,3
        lw a0, 20(gp)
        j Q_A
###################################################################################################################################################################################
NEXT_POS_DIAG_4:
    #Top border?
    li t2,1
    beq a1,t2,BOUNCE_4
    li t2,13
    beq a1,t2,BOUNCE_4
    #Paddle?
    li t2,8                  #Load into t2 the identifier of the left paddle, upward diagonal zone
    beq a0,t2,P_I_U        
    li t2,9                  #Load into t2 the identifier of the left paddle, horizontal zone
    beq a0,t2,P_I_H           
    li t2,10                  #Load into t2 the identifier of the left paddle, downward diagonal zone
    beq a0,t2,P_I_D     
    #Left vertical border?
    li t2,4              
    beq a0,t2,POINT_P2      #If the next position is the left wall, register a point 
    j K_M                   #Otherwise, return without changing course     
###################################################################################################################################################################################
NEXT_POS_H_1:
    #Paddle?
    li t2,8                  #Load into t2 the identifier of the left paddle, upward diagonal zone
    beq a0,t2,P_I_U        
    li t2,9                  #Load into t2 the identifier of the left paddle, horizontal zone
    beq a0,t2,P_I_H           
    li t2,10                  #Load into t2 the identifier of the left paddle, downward diagonal zone
    beq a0,t2,P_I_D     
    #Left vertical border?
    li t2,4              
    beq a0,t2,POINT_P2      #If the next position is the left wall, register a point  
    j K_M                   #Otherwise, return without changing course     
###################################################################################################################################################################################
NEXT_POS_H_2:
    #Paddle?
    li t2,5                  #Load into t2 the identifier of the right paddle, upward diagonal zone
    beq a0,t2,P_D_U        
    li t2,6                  #Load into t2 the identifier of the right paddle, horizontal zone
    beq a0,t2,P_D_H           
    li t2,7                  #Load into t2 the identifier of the right paddle, downward diagonal zone
    beq a0,t2,P_D_D     
    #Right vertical border?
    li t2,2              
    beq a0,t2,POINT_P1      #If the next position is the right wall, register a point 
    j K_M                   #Otherwise, return without changing course     
########################################################################################
