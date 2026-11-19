#UNI?N DEL C?DIGO DE PALETAS Y MOVIMIENTO DE LA BOLA
######################################################################################################################################################################################################################################################################################################################################################################
#INITIALIZATION
li a0, LED_MATRIX_0_BASE
li a1, LED_MATRIX_0_WIDTH
li a2, LED_MATRIX_0_HEIGHT
li a3, D_PAD_0_BASE #Posici?n base en memoria de los botones del Dpad ah? con el offset ya voy escogiendo cu?l
#Inicializaci?n de algunas constantes que ocupo
li s0, 0 #En s0 va el puntaje de P_1, Inicia en cero
li s1, 0 #En s1 va el puntaje de P_2, Inicia en cero
li s11, 0xFFFFFF #Color blanco
li s2, 5 #Tama?o de la raqueta
li s4, 0x00000001 #Valor cuando un bot?n est? Oprimido
sw a0, 0(gp) #Escribimos las dimensiones de la matriz en memoria con el global pointer 
sw a1, 4(gp)
sw a2, 8(gp) 
#INICIALIZACI?N DE MATRIZ COPIA EN MEMORIA
#guardo una etiqueta con la info de memoria
.bss
Matrix: .zero  3500         #as? le digo que reserve 3500 bytes en el bloque .bss de memoria
.text
la t0, Matrix               #con el comando la (load address) cargo una etiqueta a un registro
lw t1,0(gp)                 #cargo la base de mi matriz de LEDs
lw t2, 4(gp)                #cargo ancho y alto
lw t3, 8(gp)
######################################################################################################################################################################################################################################################################################################################################################################
srli t5, t3, 1       #height/2 = y_c
srli t4,t2, 1        #width/2 = x_c
mul t5,t5,t2         #height/2*width
add t4, t4,t5        #height/2*width+width/2
slli t4, t4, 2       #(height/2*width+height/2)*4
add t4,t4,t1         #base+(height/2*width+height/2)*4 ESTO ES LA DIRECCI?N DEL CENTRO DE LA MATRIZ DE LED 
sw t4,28(gp)         #Guardamos el centro exacto de la matriz de LEDs en gp + 28
######################################################################################################################################################################################################################################################################################################################################################################
#Hay que guardar el offset necesario para llegar de la matriz de LEDs original a la matriz copia
sub s8,t0,t1             #base matriz copia-matriz original=>matriz original+offset+s8=matriz copia+offset =>funciona como se desea
slli a0,t3,2             #alto*4
mul t3 ,a0,t2            #ancho*alto*4
slli a1,t2,2             #ancho*4
sub t3,t3,a1             #ancho*alto*4-ancho*4 me da la primer posici?n de la ?ltima fila
add t1,t3,t0             #as? guardo una direcci?n de memoria al primer LED de la ?ltima fila
addi t3,a1,-4            #ancho*4-4
add t3,t3,t0             #ancho*4-4+base
li a2,1                  #cargo valores que quiero guardar en mi nueva matriz
li a3,2
li a4,3
li a5,4
mv a6,t0                #guardo la posici?n inicial de mi nueva matriz en otra variable
mv t2, zero             #inicializo t2 en cero
ones_and_twos:
    sw a2, 0(t0)                            #escribimos un 1 en fila superior
    sw a4, 0(t1)                            #escribimos un 3 en fila inferior
    addi t0,t0,4                            #movemos 1 espacio la fila de arriba
    addi t1,t1,4                            #movemos 1 espacio la fila de abajo
    addi t2,t2,4                            #le sumamos al contador
    bgt  a1,t2,ones_and_twos                #si ancho*4>contador vuelva a ones_and_twos
    mv t2, zero                             #t2 vale cero
threes_and_fours:
    sw a5, 0(a6)                        #escribimos un 4 en la columna izquierda
    sw a3, 0(t3)                        #escribimos un 2 en la columna derecha
    add a6,a6,a1                        #le sumamos para que avance una fila entera
    add t3,t3,a1
    addi t2,t2,4                        #contador + 4
    bgt  a0,t2,threes_and_fours        #si columna*4>contador vuelva a threes_and_fours
###################################################################################################################################################################################
    #Inicializaci?n gr?fica
    lw a0, 0(gp)            # Recargamos la base de la matriz LED original en a0-->Recomendaci?n de Gemini para que no se mezclen los valores
    lw a2, 8(gp)            # Recargamos la altura real en a2 para el l?mite del divisor
    jal DRAW_DIVIDER #Aqui dibujamos la l?nea divisora
    jal DRAW_PADDLES #Aqui dibujamos las raquetas
###################################################################################################################################################################################
    #INICIALIZACI?N DEL MOVIMIENTO 
    #hacemos los c?lculos del offset que hay que hacerle a la posici?n actual seg?n el tipo de movimiento
    #para diagonal de izquierda a derecha hacia abajo (DIAG_2)
    lw t0, 4(gp)             #cargo el valor del width
    slli t0, t0, 2           #width*4
    addi t1, t0, 4           #width*4+4
    sw t1, 16(gp)            #guardamos ese offset en gp+16

    #para diagonal de derecha a izquierda hacia abajo (DIAG_3)
    addi t1, t0, -4          #width*4-4
    sw t1, 20(gp)            #guardamos ese offset en gp+20

    #para diagonal de izquierda a derecha hacia arriba (DIAG_1)
    addi t2,zero,-1            #t2=-1
    mul t0, t0,t2            #width*4*-1
    addi t1, t0, 4           #width*-4+4
    sw t1, 12(gp)            #guardamos ese offset en gp+12

    #para diagonal de derecha a izquierda hacia arriba (DIAG_4)
    addi t1, t0, -4          #width*-4-4
    sw t1, 24(gp)            #guardamos ese offset en gp+24    
###################################################################################################################################################################################
#Con 3 puntos se acaba el juego
    #BUCLE PRINCIPAL    
    li a3, D_PAD_0_BASE     # Aseguramos que a3 apunte correctamente a los botones
    #le doy una posici?n inicial y una direcci?n inicial (Esto depende de qui?n haya anotado, por default La bola ir? hacia la derecha para P2)
P1_just_scored:
    lw s10,28(gp)       #cargo primer LED de linea divisora como posici?n inicial 
    li s9, 1            #direcci?n diagonal derecha arriba
    j Main
P2_just_scored:
    lw s10,28(gp)       #cargo primer LED de linea divisora como posici?n inicial
    li s9, 3            #direcci?n diagonal izquierda abajo 
Main:
    jal UPDATE_PADDLES #Aqui revisamos el DPAD y hacemos los movimientos y el limite 
    jal PADDLES_ID #Aqui le asignamos el ID a cada LED
    jal ball_movement_cycle
    j Main
###################################################################################################################################################################################
POINT_P1:                #Un punto a favor de la paleta izquierda
    addi sp,sp,16        #Aqu? siempre llegamos desde alg?n tipo de movimiento, hay que actualizar la pila
    sw zero, 0(s10)      #borro posici?n de ?ltimo led
    addi s0,s0,1
    li t0,3
    beq s0, t0, P1_Wins    #If Player 1 scored 3 points
    j P1_just_scored
POINT_P2:                #Un punto a favor de la paleta derecha
    addi sp,sp,16        #Aqu? siempre llegamos desde alg?n tipo de movimiento, hay que actualizar la pila
    sw zero, 0(s10)      #borro posici?n de ?ltimo led
    addi s1,s1,1   
    li t0,3
    beq s1, t0, P2_Wins    #If Player 2 scored 3 points
    j P2_just_scored    
    
P1_Wins:                 #Jugador de la izquierda realiz? 3 puntos y gan?
    jal Reset_matrix     #Apago todos los LEDs
    jal Draw_PWINS       #Dibujo "P" y "WINS", me devuelve a0=(x_c, y_c-6) y t1=ancho*4
    #Dibujamos el 1, ocupa las columnas x_c a x_c+2 y las filas y_c-6 a y_c-2
    mv t3, a0            #Guardo en t3 la posici?n (x_c, y_c-6)
    sw s11, 4(t3)        #Fila y_c-6: enciendo x_c+1
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c-5: enciendo x_c
    sw s11, 4(t3)        #Fila y_c-5: enciendo x_c+1
    add t3, t3, t1       #Bajo una fila
    sw s11, 4(t3)        #Fila y_c-4: enciendo x_c+1
    add t3, t3, t1       #Bajo una fila
    sw s11, 4(t3)        #Fila y_c-3: enciendo x_c+1
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c-2: enciendo x_c
    sw s11, 4(t3)        #Fila y_c-2: enciendo x_c+1
    sw s11, 8(t3)        #Fila y_c-2: enciendo x_c+2
    j Game_Over

P2_Wins:                 #Jugador de la derecha realiz? 3 puntos y gan?
    jal Reset_matrix     #Apago todos los LEDs
    jal Draw_PWINS       #Dibujo "P" y "WINS", me devuelve a0=(x_c, y_c-6) y t1=ancho*4
    #Dibujamos el 2, ocupa las columnas x_c+1 a x_c+4 y las filas y_c-6 a y_c-2
    mv t3, a0            #Guardo en t3 la posici?n (x_c, y_c-6)
    sw s11, 4(t3)        #Fila y_c-6: enciendo x_c+1
    sw s11, 8(t3)        #Fila y_c-6: enciendo x_c+2
    sw s11, 12(t3)       #Fila y_c-6: enciendo x_c+3
    sw s11, 16(t3)       #Fila y_c-6: enciendo x_c+4
    add t3, t3, t1       #Bajo una fila
    sw s11, 16(t3)       #Fila y_c-5: enciendo x_c+4
    add t3, t3, t1       #Bajo una fila
    sw s11, 4(t3)        #Fila y_c-4: enciendo x_c+1
    sw s11, 8(t3)        #Fila y_c-4: enciendo x_c+2
    sw s11, 12(t3)       #Fila y_c-4: enciendo x_c+3
    sw s11, 16(t3)       #Fila y_c-4: enciendo x_c+4
    add t3, t3, t1       #Bajo una fila
    sw s11, 4(t3)        #Fila y_c-3: enciendo x_c+1
    add t3, t3, t1       #Bajo una fila
    sw s11, 4(t3)        #Fila y_c-2: enciendo x_c+1
    sw s11, 8(t3)        #Fila y_c-2: enciendo x_c+2
    sw s11, 12(t3)       #Fila y_c-2: enciendo x_c+3
    sw s11, 16(t3)       #Fila y_c-2: enciendo x_c+4
    j Game_Over

Game_Over:               #Fin del juego, me quedo aqu?
    j Game_Over

###################################################################################################################################################################################
#Draw_PWINS: Funci?n para dibujar la "P" (filas y_c-6 a y_c-2) y "WINS" (filas y_c+1 a y_c+5)
#Devuelve a0 = posici?n (x_c, y_c-6) donde se escribe el n?mero y t1 = ancho*4
#No llama a otras funciones, entonces no pierdo el valor de ra
###################################################################################################################################################################################
Draw_PWINS:
    lw t0, 28(gp)        #Cargo la posici?n del centro (x_c, y_c)
    lw t1, 4(gp)         #Cargo valor de ancho
    slli t1, t1, 2       #ancho*4, lo que sumo para bajar una fila
    li t2, -6            #Quiero retroceder 6 filas respecto al centro
    mul t2, t1, t2       #ancho*4*-6
    add a0, t0, t2       #centro+ancho*4*-6 = posici?n (x_c, y_c-6)

    #Dibujamos la P, ocupa las columnas x_c-5 a x_c-2 y las filas y_c-6 a y_c-2
    addi t3, a0, -20     #Retrocedo 5 columnas, t3 = (x_c-5, y_c-6)
    sw s11, 0(t3)        #Fila y_c-6: enciendo x_c-5
    sw s11, 4(t3)        #Fila y_c-6: enciendo x_c-4
    sw s11, 8(t3)        #Fila y_c-6: enciendo x_c-3
    sw s11, 12(t3)       #Fila y_c-6: enciendo x_c-2
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c-5: enciendo x_c-5
    sw s11, 12(t3)       #Fila y_c-5: enciendo x_c-2
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c-4: enciendo x_c-5
    sw s11, 4(t3)        #Fila y_c-4: enciendo x_c-4
    sw s11, 8(t3)        #Fila y_c-4: enciendo x_c-3
    sw s11, 12(t3)       #Fila y_c-4: enciendo x_c-2
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c-3: enciendo x_c-5
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c-2: enciendo x_c-5

    add t4, t0, t1       #centro+ancho*4, t4 = (x_c, y_c+1) es la fila donde empieza WINS

    #Dibujamos la W, ocupa las columnas x_c-9 a x_c-5 y las filas y_c+1 a y_c+5
    addi t3, t4, -36     #Retrocedo 9 columnas, t3 = (x_c-9, y_c+1)
    sw s11, 0(t3)        #Fila y_c+1: enciendo x_c-9
    sw s11, 16(t3)       #Fila y_c+1: enciendo x_c-5
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+2: enciendo x_c-9
    sw s11, 16(t3)       #Fila y_c+2: enciendo x_c-5
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+3: enciendo x_c-9
    sw s11, 8(t3)        #Fila y_c+3: enciendo x_c-7
    sw s11, 16(t3)       #Fila y_c+3: enciendo x_c-5
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+4: enciendo x_c-9
    sw s11, 8(t3)        #Fila y_c+4: enciendo x_c-7
    sw s11, 16(t3)       #Fila y_c+4: enciendo x_c-5
    add t3, t3, t1       #Bajo una fila
    sw s11, 4(t3)        #Fila y_c+5: enciendo x_c-8
    sw s11, 12(t3)       #Fila y_c+5: enciendo x_c-6

    #Dibujamos la I, ocupa la columna x_c-3 y las filas y_c+1 a y_c+5
    addi t3, t4, -12     #Retrocedo 3 columnas, t3 = (x_c-3, y_c+1)
    sw s11, 0(t3)        #Fila y_c+1: enciendo x_c-3
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+2: enciendo x_c-3
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+3: enciendo x_c-3
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+4: enciendo x_c-3
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+5: enciendo x_c-3

    #Dibujamos la N, ocupa las columnas x_c-1 a x_c+3 y las filas y_c+1 a y_c+5
    addi t3, t4, -4      #Retrocedo 1 columna, t3 = (x_c-1, y_c+1)
    sw s11, 0(t3)        #Fila y_c+1: enciendo x_c-1
    sw s11, 16(t3)       #Fila y_c+1: enciendo x_c+3
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+2: enciendo x_c-1
    sw s11, 4(t3)        #Fila y_c+2: enciendo x_c
    sw s11, 16(t3)       #Fila y_c+2: enciendo x_c+3
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+3: enciendo x_c-1
    sw s11, 8(t3)        #Fila y_c+3: enciendo x_c+1
    sw s11, 16(t3)       #Fila y_c+3: enciendo x_c+3
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+4: enciendo x_c-1
    sw s11, 12(t3)       #Fila y_c+4: enciendo x_c+2
    sw s11, 16(t3)       #Fila y_c+4: enciendo x_c+3
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+5: enciendo x_c-1
    sw s11, 16(t3)       #Fila y_c+5: enciendo x_c+3

    #Dibujamos la S, ocupa las columnas x_c+5 a x_c+8 y las filas y_c+1 a y_c+5
    addi t3, t4, 20      #Avanzo 5 columnas, t3 = (x_c+5, y_c+1)
    sw s11, 0(t3)        #Fila y_c+1: enciendo x_c+5
    sw s11, 4(t3)        #Fila y_c+1: enciendo x_c+6
    sw s11, 8(t3)        #Fila y_c+1: enciendo x_c+7
    sw s11, 12(t3)       #Fila y_c+1: enciendo x_c+8
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+2: enciendo x_c+5
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+3: enciendo x_c+5
    sw s11, 4(t3)        #Fila y_c+3: enciendo x_c+6
    sw s11, 8(t3)        #Fila y_c+3: enciendo x_c+7
    sw s11, 12(t3)       #Fila y_c+3: enciendo x_c+8
    add t3, t3, t1       #Bajo una fila
    sw s11, 12(t3)       #Fila y_c+4: enciendo x_c+8
    add t3, t3, t1       #Bajo una fila
    sw s11, 0(t3)        #Fila y_c+5: enciendo x_c+5
    sw s11, 4(t3)        #Fila y_c+5: enciendo x_c+6
    sw s11, 8(t3)        #Fila y_c+5: enciendo x_c+7
    sw s11, 12(t3)       #Fila y_c+5: enciendo x_c+8
    ret

Reset_matrix:          #Funci?n para apagar todos los LEDs en el display
    lw t0,0(gp)        #cargo valor de base
    lw t1,4(gp)
    lw t2,8(gp)
    slli t1,t1,2
    mul t2,t1,t2       #ancho*alto*4
    add t2,t0,t2       #base+ancho*alto*4
    li t1,0
    Reset_matrix_loop:
        sw t1,0(t0)
        addi t0,t0,4
        blt t0,t2, Reset_matrix_loop
        ret
###################################################################################################################################################################################
DRAW_DIVIDER:
    li t0, 0 #Iniciamos el contador en 0
    #Voy a hacer un toque ese c?lculo de las filas y columnas aqui
    lw t3, 4(gp) #Cargo el valor del width porque lo guard? en mem
    slli t3, t3, 2 #Hago la operaci?n que ser?a filas por 4
    #Voy a hacer un toque ese c?lculo de las columnas aqui
    lw t2, 4(gp) #Cargo el valor de las columnas que lo coloqu? en memoria
    srli t2, t2, 1 #Columna Central=Ancho/2
    slli t2, t2, 2 #Convertir a bytes
    add t2, a0, t2 #Direcci?n base + 64
    li t5, 12       #12 es para distinguir las l?neas divisoras
    li t1,13        #13 significa ser borde superior y l?nea divisora
    add t4,t2,s8    #Calculo esa posici?n en matriz copia
    sw  t1,0(t4)    #es guardarle un 13 en la l?nea divisora para que la bola reconozca que aqu? no debe borrar
    j linea_div_start
linea_div:
    beq a2, t0, DRAW_DIVIDER_END #Condici?n para parar la construcci?n de la l?nea. a2 tama?o fijo de la l?nea y t0 el contador 
##################################################ACTUALIZACI?N PARA QUE LA BOLA NO LA BORRE######################################################################################
    add t4,t2,s8    #Calculo esa posici?n en matriz copia
    sw  t5,0(t4)    #es guardarle un 12 en la l?nea divisora para que la bola reconozca que aqu? no debe borrar
#############################################################################################################################################################################################
    linea_div_start:
    sw s11, 0(t2) #Lo escribo en la memoria para que se encienda. Ya aqui no le meto el offset porque en el c?lculo de la columna de arriba ya lo contempl?
    add t2, t2, t3 #Avanzo a la siguiente fila
    addi t0, t0, 1 #Aumento 1 al contador
    j linea_div #Brinco a la bandera para que se vuelva a repetir el ciclo
DRAW_DIVIDER_END:
    li t0,14
    sw t0,0(t4)
    ret
###################################################################################################################################################################################
DRAW_PADDLES:
    #Aqui vuelvo a inicializar los contadores
    li t0, 0 #Contador raqueta 1
    li t1, 0 #Contador raqueta 2
    #Volvemos a calcularlo porque no se mantiene
    lw t3, 4(gp)
    slli t3, t3, 2
    
    #Definimos la posici?n inicial de la Raqueta 1
    mv s5, a0 #s5 es la posici?n inicial de la raqueta 1 (Esto es muy importante para el bit identificador)
    mv t4, a0 #t4 es una copia de s5 para trabajar aqui y porque me estaba dando problemas usar un s-type reg en otra subrutina
    
    #C?lculo para llegar a la columna del lado derecho
    lw t5, 4(gp) #Cargo el valor del ancho en t5
    addi t5, t5, -1 #Ancho-1
    slli t5, t5, 2 #Aqui lo obtengo en bytes
    add t5, a0, t5 #Le sumo la direcci?n base
    mv s7, t5 #Posici?n inicial de la raqueta 2
###################################################################################################################################################################################
raqueta_1:
    beq t0, s2, raqueta_2 #Si el contador es igual a 5 osea ya termin? que salte a la otra raqueta
    sw s11, 0(t4)
    add t4, t4, t3 #Avanzo de fila
    addi t0, t0, 1 #Aumento el contador
    j raqueta_1

raqueta_2:
    beq s2, t1, DRAW_PADDLES_END
    sw s11, 0(t5)
    add t5, t5, t3
    addi t1, t1, 1
    j raqueta_2
###################################################################################################################################################################################
DRAW_PADDLES_END:
    mv s6, t4 #Posici?n final raqueta 1
    mv s3, t5 #Posici?n final raqueta 2
    #Las posiciones iniciales son s5 para una y s7 para la otra
    ret
###################################################################################################################################################################################
UPDATE_PADDLES:
    #Guardamos ra porque esta funci?n llama a otras funciones
    addi sp, sp, -16
    sw ra, 0(sp)
    #C?lculo de las columnas aqui
    lw t3, 4(gp) #Cargo el valor del width
    slli t3, t3, 2 #Hago la operaci?n que ser?a filas por 4
###################################################################################################################################################################################
STATUS_DPAD:
    lw a4, 0x0(a3) #Lee para ver si el UP se activ?
    lw a5, 0x4(a3) #Lee para ver si el DOWN se activ?
    lw a6, 0x8(a3) #Lee para ver si el LEFT se activ?
    lw a7, 0xC(a3) #Lee para ver si el RIGHT se activ?
    beq a6, s4, CALL_MOVE_DOWN_P1 #Condici?n para saber si est? presionado o no el bot?n
    beq a4, s4, CALL_MOVE_UP_P1
    beq a5, s4, CALL_MOVE_DOWN_P2
    beq a7, s4, CALL_MOVE_UP_P2
    j UPDATE_PADDLES_END
###################################################################################################################################################################################
#Estas llamadas las hacemos porque as? nos funcionan como puente para llegar a UPDATE_PADDLES_END donde restauramos la pila lo cual nos ayuda mucho para que no interfieran valores de registros repetidos en las otras progras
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
    #Aqui restauramos la pila
    lw ra, 0(sp) #Pila
    addi sp, sp, 16 #Pila
    ret
###################################################################################################################################################################################
MOVE_DOWN_P1:
    #Revisamos si estamos chocando con un l?mite
    lw t2, 8(gp) #Llamamos el alto de la matriz
    mul t2, t2, t3 #Alto total en bytes de una columna
    lw a0, 0(gp)#Cargamos la base 
    add t2, a0, t2 #Se lo sumamos a la direcci?n base para ya tener el led en la ?ltima fila columna 0
    bge s6, t2, MOVE_DOWN_ENDS_P1 #Hacemos la pregunta de la condici?n el led final ya toc? el valor calculado en t2 que es la ?ltima fila de la columna 0
    
    #Aqui lo que hacemos si no chocamos con el l?mite
    sw zero, 0(s5) #Escribo en negro el primer led
    add s5, s5, t3 #Avanzo
    sw s11, 0(s6) #Pinto de blanco el de m?s abajo
    add s6, s6, t3 #Avanzo

MOVE_DOWN_ENDS_P1:
    ret #Esto lo hago m?s que todo para tener como una salida en caso de que est?n tratando de pasarse del l?mite
###################################################################################################################################################################################
MOVE_UP_P1:
    #Arreglo 1: cambiarle el orden aqui lo estuve haciendo mal todas las versiones anteriores 
    lw a0, 0(gp)
    ble s5, a0, MOVE_UP_ENDS_P1   #Si ya est? en la fila 0, no sube
    sub s5, s5, t3                #Nuevo primer LED
    sw s11, 0(s5)                 #Lo enciendo
    sub s6, s6, t3                #S6 pasa a ser el ?LTIMO LED viejo
    sw zero, 0(s6)                #Lo apago (y s6 queda "uno despu?s del ?ltimo")
MOVE_UP_ENDS_P1:
    ret
###################################################################################################################################################################################
MOVE_DOWN_P2:
    #Calculamos la esquina inferior derecha
    lw t5, 4(gp) #Cargo el valor del ancho en t5
    addi t5, t5, -1 #Ancho-1
    slli t5, t5, 2 #Aqui lo obtengo en bytes
    lw a0, 0(gp)#Cargamos la base 
    add t5, a0, t5 #Le sumo la direcci?n base, aqui apuntamos al primer led de la columna derecha
    lw t6, 8(gp) #Leo el valor del alto
    mul t6, t6, t3  #Obtengo el valor total de las columnas en total
    add t6, t5, t6 #Se lo sumo a lo que tenemos 
    bge s3, t6, MOVE_DOWN_END_P2 #Revisa con la condici?n de si s3 es igual o mayor
    #Si no contin?a normal
    sw zero, 0(s7)
    add s7, s7, t3
    sw s11, 0(s3)
    add s3, s3, t3

MOVE_DOWN_END_P2:
    ret
###################################################################################################################################################################################
MOVE_UP_P2:
    #C?lculo de la esquina superior derecha
    lw t5, 4(gp)
    addi t5, t5, -1
    slli t5, t5, 2
    lw a0, 0(gp)
    add t5, a0, t5             
    ble s7, t5, MOVE_UP_END_P2    #Este arreglo me lo recomend? Claude ble en vez de blt por ahora me funcion? pero debo revisar m?s
    #Arreglo 2: cambiar el orden aqui igual que el anterior
    sub s7, s7, t3
    sw s11, 0(s7)
    sub s3, s3, t3
    sw zero, 0(s3)
MOVE_UP_END_P2:
    ret
###################################################################################################################################################################################
PADDLES_ID:
    #Repito el c?lculo que he venido usando para poder sumar o restar una fila completa
    lw t3, 4(gp) #Cargo el valor del width
    slli t3, t3, 2 #Hago la operaci?n que ser?a filas por 4
###################################################################################################################################################################################
#Asignaci?n de bits para la raqueta 1
PADDLE_1:
    #Aqui primero vamos a revisar que no estemos en la fila 0 porque eso lo que har?a ser?a sobreescribirnos un valor en un lugar desconocido de la matriz
    lw t0, 0(gp) #Cargamos el valor de la direcci?n (0,0) de la matriz de leds
    ble s5, t0, P1_IDS
    sub t1, s5, t3 #Si no ir a la fila m?s arriba del primer led y poner el valor de la matriz que tenemos atr?s. Esto nos ayuda a ir limpiando los lugares por los que ya la raqueta pas? y no est?
    add t1, t1, s8 #Llego a la matriz copia
    li t2, 4 #Cargo el valor del identificador de esa columna 
    sw t2, 0(t1) #Lo escribo
P1_IDS:
    #s5 es mi primer led de la raqueta 1
    mv t1, s5 #Copio el valor en t1 para no manipular lo que hay en s5
    add t1, t1, s8 #Con esto llego al punto que ocupo en la matriz copia
    #LED 1
    li t2, 8 #C?digo para el primer led
    sw t2, 0(t1) #Lo escribo en la posici?n que calcul? anteriormente
    #LED 2
    add t1, t1, t3 #Ahora le sumo una fila para caer en el siguiente led
    sw t2, 0(t1) #Escribo el mismo c?digo en esa nueva direcci?n
    #LED 3
    add t1, t1, t3 #Le sumo otra fila
    li t2, 9 #Sobreescribo el identificador
    sw t2, 0(t1)
    #LED 4
    add t1, t1, t3
    li t2, 10
    sw t2, 0(t1)
    #LED 5
    add t1, t1, t3 
    sw t2, 0(t1)
    #Arreglo 3: Siguiente LED que no forma parte de la paleta, es decir, est? apagado
    lw t0, 8(gp) #Cargamos cantidad de filas matriz
    mul t0, t0, t3 #Filas en bytes
    lw t2, 0(gp) #Direcci?n base
    add t0, t0, t2 #Direcci?n despu?s del ?ltimo LED
    bge s6, t0, P1_NO_W
    add t1, t1, t3
    li t5, 4 #Columna izquierda #Arreglo 4: Aqui ten?a mal el n?mero tipo diferente al de Sebas es que yo lo ten?a anotado diferente en mi diagrama de la matriz de inicializaci?n
    sw t5, 0(t1)
P1_NO_W:
###################################################################################################################################################################################
#Asignaci?n de bits para la raqueta 2
PADDLE_2:
    #Aqui primero vamos a revisar que no estemos en la fila 0 porque eso lo que har?a ser?a sobreescribirnos un valor en un lugar desconocido de la matriz
    lw t0, 4(gp) #Ancho
    addi t0, t0, -1 #(Ancho-1)
    slli t0, t0, 2 #(Ancho-1)*4 --> Para llegar a la ?ltima columna
    lw t5, 0(gp) #Base
    add t0, t0, t5
    ble s7, t0, P2_IDS
    sub t4, s7, t3 #Si no ir a la fila m?s arriba del primer led y poner el valor de la matriz que tenemos atr?s. Esto nos ayuda a ir limpiando los lugares por los que ya la raqueta pas? y no est?
    add t4, t4, s8 #Llego a la matriz copia
    li t5, 2 #Cargo el valor del identificador de esa columna 
    sw t5, 0(t4) #Lo escribo
P2_IDS:
    #s7 es mi primer led de la raqueta 2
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
    add t4, t4, t3 #Aqui tambi?n lo arregl? dejando de sobreescribir el t5 porque debe conservar el valor anterior
    sw t5, 0(t4)
    #Arreglo 4: Siguiente LED que no forma parte de la paleta, es decir, est? apagado
    lw t0, 4(gp) #Cargamos ancho
    addi t0, t0, -1 #Para llegar a la ?ltima columna (alto-1)
    slli t0, t0, 2 #(alto-1)*4
    lw t5, 0(gp) #Direcci?n base
    add t0, t0, t5 #Direcci?n despu?s del ?ltimo LED
    lw t5, 8(gp)
    mul t5, t5, t3 #alto * bytes * fila
    add t0,t0, t5
    bge s3, t0, P2_NO_W #Aqui nos aseguramos de que no escriba en lugares de la matriz que no conocemos cuando aunte a alg?n lugar que se salga de lo contemplado
    add t4, t4, t3
    li t5, 2 #Columna derecha. Arreglo 5: aqui tambi?n ten?a mal el n?mero estaba apuntando a otro borde
    sw t5, 0(t4)
P2_NO_W:
    ret
###################################################################################################################################################################################
#FUNCI?N DE MOVIMIENTO se llama con jal MOVE y en s9 tiene que haber un valor del 1 al 6 seg?n el movimiento deseado en el momento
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
    #ojo que los casos de error se ponen al final pues como no son tan com?nes pueden ser las ?ltimas condiciones
    bgt s9, t0, ERROR
    li t0,1
    blt s9,t0,ERROR
MOVE_END:
    li t0, 12              #12 porque es el identificador de la linea divisora en matriz copia
    add t1,s10,s8          #Pos_actual + offset to copy matrix
    lw t1,0(t1)
    beq t1, t0,skip
    li t0,13               #13 identifica borde super + linea divisora
    beq t1,t0,skip
    li t0,14               #14 identifica borde inferior + linea divisora
    beq t1,t0,skip
    sw zero, 0(s10)        #apago LED actual
    skip:
    add s10, a0, s10       #actualizo posici?n sum?ndole el offset en memoria
    sw s11,0(s10)          #actualizo el LED a la nueva posici?n
    ret
DIAG_1:                    #arriba derecha
    lw a0, 12(gp)
    j MOVE_END
DIAG_2:                    #abajo derecha
    lw a0, 16(gp)
    j MOVE_END
DIAG_3:                    #abajo izquierda
    lw a0, 20(gp)
    j MOVE_END
DIAG_4:                    #arriba izquierda
    lw a0, 24(gp)
    j MOVE_END
H_I:                       #Horizontal izquierda
    li a0,-4
    j MOVE_END
H_D:                       #Horizontal derecha
    li a0,4
    j MOVE_END

ERROR:
    #si por error se le inserta un n?mero mayor o menor a los 6 permitidos lo que va a pasar es que no se le va a dar offset
    #osea no se va a mover de la posici?n actual
    li a0,0
    j MOVE_END
###################################################################################################################################################################################
#BUCLE DE MOVIMIENTO DE BOLA, ES UNA FUNCI?N DENTRO DEL CICLO DEL JUEGO

ball_movement_cycle:
    addi sp,sp,-16      #guardo de donde vengo en stack pues voy a reescribirlo
    sw ra, 0(sp)
    jal MOVE            #Primero me muevo seg?n el valor de s9 actual, esto me se?ala la direcci?n actual
    #pregunto c?mo me estoy moviendo
    #El caso m?s com?n son diagonales y para iniciar el juego son hacia abajo, entonces empecemos con estos 
    #Seg?n como me est? moviendo pregunto por la posici?n siguiente, para as? preveer una paleta o un punto
    #Esta funci?n va justo despu?s de MOVE, por lo tanto nadie ha cambiado al registro a0 recordemos que a0,
    #lleva el offset necesario para movernos de la posici?n actual a la siguiente
    #HAGO C?LCULOS ANTES DE IRME ESPECIFICO
    Q_A:                     #Este jump nos va a servir para preguntar si hay algo raro despu?s de hacer un bounce(sirve para atacar unas posiciones cr?ticas)
    add t0,s10,a0            #En t0 guardamos la siguiente posici?n en matriz LEDs
    add t0, t0,s8            #sumamos la siguiente posici?n m?s el offset para llegar a la matriz copia
    lw a0,0(t0)              #Cargo valor de posici?n siguiente en matriz copia => a0=nxt_pos_info en matriz copia
    add t1,s10,s8            #pos_actual+offset => pos_actual en matriz copia   => a1=pos_actual en matriz copia
    lw a1, 0(t1)             #Cargo valor de posici?n actual en matriz copia => a1=curr_pos_info en matriz copia
    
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
    K_M:                #tag para keep moving
    lw ra,0(sp)
    addi sp,sp,16
    ret
###################################################################################################################################################################################
NEXT_POS_DIAG_2:
    
    #Borde inferior?
    li t2,3
    beq  a1,t2,BOUNCE_2
    li t2,14
    beq  a1,t2,BOUNCE_2
    
    #paleta?
    li t2,5                  #Cargo el valor que signifique ser paleta derecha_diagonal_arriba a registro t2
    beq a0,t2,P_D_U        
    li t2,6                  #Cargo el valor que signifique ser paleta derecha_horizontal a registro t2
    beq a0,t2,P_D_H           
    li t2,7                  #cargo el valor que signifique ser paleta derecha_diagonal_abajo a registro t2
    beq a0,t2,P_D_D     
    #Borde_vertical_der?
    li t2,2                 
    beq a0,t2,POINT_P1         #Si la siguiente posici?n es la pared derecha ocupo que registre un punto ?sea una funci?n que no he hecho 
    #Si el siguiente movimiento no ser? ninguno de los anteriores, pregunta por la posici?n actual en la matriz copia
    
    j K_M                   #else just go back without changing course
    P_D_U:
        li s9, 4            #el siguiente movimiento ser? diagonal izq arriba DIAG_4
        lw a0, 24(gp)
        j Q_A
    P_D_H:
        li s9, 5            #el siguiente movimiento ser? horizontal izq H_5
        li a0, -4
        j Q_A
    P_D_D:
        li s9, 3            #el siguiente movimiento ser? diagonal izq abajo DIAG_3
        lw a0, 20(gp)
        j Q_A
    BOUNCE_1:
        li s9, 2            #el siguiente movimiento ser? diagonal der abajo DIAG_2
        lw a0, 16(gp)
        j Q_A
    BOUNCE_2:
        li s9, 1            #el siguiente movimiento ser? diagonal der arriba DIAG_1
        lw a0, 12(gp)
        j Q_A
        
###################################################################################################################################################################################
NEXT_POS_DIAG_1:
    #Borde superior?
    li t2,1
    beq a1,t2,BOUNCE_1
    li t2,13
    beq a1,t2,BOUNCE_1
    #paleta?
    li t2,5                  #Cargo el valor que signifique ser paleta derecha_diagonal_arriba a registro t2
    beq a0,t2,P_D_U        
    li t2,6                  #Cargo el valor que signifique ser paleta derecha_horizontal a registro t2
    beq a0,t2,P_D_H           
    li t2,7                  #cargo el valor que signifique ser paleta derecha_diagonal_abajo a registro t2
    beq a0,t2,P_D_D     
    #Borde_vertical_der?
    li t2,2              
    beq a0,t2,POINT_P1         #Si la siguiente posici?n es la pared derecha ocupo que registre un punto ?sea una funci?n que no he hecho 
    j K_M                   #else just go back without changing course
        
###################################################################################################################################################################################
NEXT_POS_DIAG_3:
    #Borde inferior?    
    li t2,3
    beq a1,t2,BOUNCE_3
    li t2,14
    beq  a1,t2,BOUNCE_3
    #paleta?
    li t2,8                  #Cargo el valor que signifique ser paleta izquierda_diagonal_arriba a registro t2
    beq a0,t2,P_I_U        
    li t2,9                  #Cargo el valor que signifique ser paleta izquierda_horizontal a registro t2
    beq a0,t2,P_I_H           
    li t2,10                  #cargo el valor que signifique ser paleta izquierda_diagonal_abajo a registro t2
    beq a0,t2,P_I_D     
    #Borde_vertical_izq?
    li t2,4                 
    beq a0,t2,POINT_P2      #Si la siguiente posici?n es la pared izquierda ocupo que registre un punto ?sea una funci?n que no he hecho 
    j K_M                   #else just go back without changing course 
    P_I_U:                  #Es el rebote si la bola choca con los espacios superiores de la paleta
        li s9, 1
        lw a0, 12(gp)
        j Q_A
    P_I_H:                 #Choca con paleta centro
        li s9, 6
        li a0, 4
        j Q_A
    P_I_D:                 #Choca con paleta bordes inferiores
        li s9, 2
        lw a0, 16(gp)
        j Q_A
    BOUNCE_3:              #el siguiente movimiento ser? diagonal izq arriba DIAG_4
        li s9,4
        lw a0, 24(gp)
        j Q_A    
    BOUNCE_4:              #el siguiente movimiento ser? diagonal izq abajo DIAG_3
        li s9,3
        lw a0, 20(gp)
        j Q_A
###################################################################################################################################################################################
NEXT_POS_DIAG_4:
    #Borde superior?
    li t2,1
    beq a1,t2,BOUNCE_4
    li t2,13
    beq a1,t2,BOUNCE_4
    #paleta?
    li t2,8                  #Cargo el valor que signifique ser paleta izquierda_diagonal_arriba a registro t2
    beq a0,t2,P_I_U        
    li t2,9                  #Cargo el valor que signifique ser paleta izquierda_horizontal a registro t2
    beq a0,t2,P_I_H           
    li t2,10                  #cargo el valor que signifique ser paleta izquierda_diagonal_abajo a registro t2
    beq a0,t2,P_I_D     
    #Borde_vertical_izq?
    li t2,4              
    beq a0,t2,POINT_P2      #Si la siguiente posici?n es la pared izquierda ocupo que registre un punto ?sea una funci?n que no he hecho 
    j K_M                   #else just go back without changing course     
###################################################################################################################################################################################
NEXT_POS_H_1:
    #paleta?
    li t2,8                  #Cargo el valor que signifique ser paleta izquierda_diagonal_arriba a registro t2
    beq a0,t2,P_I_U        
    li t2,9                  #Cargo el valor que signifique ser paleta izquierda_horizontal a registro t2
    beq a0,t2,P_I_H           
    li t2,10                  #cargo el valor que signifique ser paleta izquierda_diagonal_abajo a registro t2
    beq a0,t2,P_I_D     
    #Borde_vertical_izq?
    li t2,4              
    beq a0,t2,POINT_P2      #Si la siguiente posici?n es la pared izquierda ocupo que registre un punto ?sea una funci?n que no he hecho  
    j K_M                   #else just go back without changing course     
###################################################################################################################################################################################
NEXT_POS_H_2:
    #paleta?
    li t2,5                  #Cargo el valor que signifique ser paleta derecha_diagonal_arriba a registro t2
    beq a0,t2,P_D_U        
    li t2,6                  #Cargo el valor que signifique ser paleta derecha_horizontal a registro t2
    beq a0,t2,P_D_H           
    li t2,7                  #cargo el valor que signifique ser paleta derecha_diagonal_abajo a registro t2
    beq a0,t2,P_D_D     
    #Borde_vertical_der?
    li t2,2              
    beq a0,t2,POINT_P1      #Si la siguiente posici?n es la pared derecha ocupo que registre un punto ?sea una funci?n que no he hecho 
    j K_M                   #else just go back without changing course     
###################################################################################################################################################################################