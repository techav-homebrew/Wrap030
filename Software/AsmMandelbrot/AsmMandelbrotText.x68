
width:      equ 59
height:     equ 22
vidAddr:    equ $80800000
scaler:     equ 1.5         ; how much to scale I1,I2,R1,R2 per pass
loops:      equ 4           ; how many loops before starting over

; Generic macro for system calls
    MACRO callSYS
    move.l  D1,-(SP)            ; save the working register
    move.b  \1,D1               ; load syscall number
    trap    #0                  ; call syscall handler
    move.l  (SP)+,D1            ; restore the working register
    ENDM

sysGETCHAR  equ 0
sysPUTCHAR  equ 1
sysNEWLINE  equ 2
sysPSTRING  equ 4
sysPBYTE    equ 9
sysPWORD    equ 10
sysPLONG    equ 11
sysPSPACE   equ 12


    text
    org     $0
start:
    movem.l A0-A6/D0-D7,-(SP)
;    link    A6,#0-B         ; set up stack frame for local variables
;    lea     variables(PC),A1    ; get pointer to variables region
    link    A6,#-64
    move.l  SP,A1

; initializations
; Register-resident variables:
;   X1  -   D0
;   Y1  -   D1
;   X   -   D2
;   Y   -   D3
;   N   -   D4
varInit:
    move.w  #loops,LP(A1)   ; initialize loop counter
    move.l  #width-1,D0     ; X1=width-1
    fmove.l D0,FP0
    fmove.s FP0,X1(A1)
    move.l  #height-1,D1    ; Y1=height-1
    fmove.l D1,FP0
    fmove.s FP0,Y1(A1)
    fmove.s #-1.0,FP0       ; I1=-1.0
    fmove.s FP0,I1(A1)
    fmove.s #1.0,FP0        ; I2=1.0
    fmove.s FP0,I2(A1)
    fmove.s #-2.0,FP0       ; R1=-2.0
    fmove.s FP0,R1(A1)
    fmove.s #1.0,FP0        ; R2=1.0
    fmove.s FP0,R2(A1)

calcLoop:
    ; 30 S1=(R2-R1)/X1:S2=(I2-I1)/Y1

    ; S1=(R2-R1)/X1
    fmove.s R2(A1),FP0      ; FP0=R2
    fsub.s  R1(A1),FP0      ; FP0=FP0-R1=R2-R1
    fdiv.s  X1(A1),FP0      ; FP0=FP0/X1=(R2-R1)/X1
    fmove.s FP0,S1(A1)      ; S1=FP0

    ; S2=(I2-I1)/Y1
    fmove.s I2(A1),FP0      ; FP0=I2
    fsub.s  I1(A1),FP0      ; FP0=FP0-I1=I2-I1
    fdiv.s  Y1(A1),FP0      ; FP0=FP0/Y1=(I2-I1)/Y1
    fmove.s FP0,S2(A1)      ; S2=FP0

    ; FOR Y=0 TO Y1 STEP 2
    move.l  #0,D3           ; Y=0

nextY:
    ; I3=I1+S2*Y
    fmove.l D3,FP0          ; FP0=Y
    fmul.s  S2(A1),FP0      ; FP0=FP0*S2=Y*S2
    fadd.s  I1(A1),FP0      ; FP0=FP0+I1=(S2*Y)+I1
    fmove.s FP0,I3(A1)      ; I3=FP0

    ; FOR X=0 TO X1
    move.l  #0,D2           ; X=0

nextX:
    ; 70 R3=R1+S1*X:Z1=R3:Z2=I3

    ; R3=R1+S1*X
    fmove.l D2,FP0          ; FP0=X
    fmul.s  S1(A1),FP0      ; FP0=FP0*S1=X*S1
    fadd.s  R1(A1),FP0      ; FP0=FP0+R1=(X*S1)+R1
    fmove.s FP0,R3(A1)      ; R3=FP0

    ; Z1=R3
    fmove.s FP0,Z1(A1)      ; Z1=FP0=R3

    ; Z2=I3
    fmove.s I3(A1),FP0      ; FP0=I3
    fmove.s FP0,Z2(A1)      ; Z2=FP0=I3

    ; FOR N=0 TO 15
    move.w  #0,D4           ; N=0

nextN:
    ; 90 A=Z1*Z1:B=Z2*Z2

    ; A=Z1*Z1
    fmove.s Z1(A1),FP0      ; FP0=Z1
    fmul.x  FP0,FP0         ; FP0=FP0*FP0=Z1*Z1
    fmove.s FP0,vA(A1)      ; A=FP0

    ; B=Z2*Z2
    fmove.s Z2(A1),FP0      ; FP0=Z2
    fmul.x  FP0,FP0         ; FP0=FP0*FP0=Z2*Z2
    fmove.s FP0,vB(A1)      ; B=FP0

    ; 100 IF A+B>4.0 THEN GOTO 130

    fmove.s vA(A1),FP0      ; FP0=A
    fadd.s  vB(A1),FP0      ; FP0=A+B
    fcmp.s  #4.0,FP0        ; FP0-4.0
    fbgt    drawPixel       ; if FP0>4.0, goto [drawPixel]

    ; 110 Z2=2*Z1*Z2+I3:Z1=A-B+R3

    ; Z2=2*Z1*Z2+I3
    fmove.s Z1(A1),FP0      ; FP0=Z1
    fadd.x  FP0,FP0         ; FP0=FP0+FP0=Z1+Z1=Z1*2
    fmul.s  Z2(A1),FP0      ; FP0=FP0*Z2
    fadd.s  I3(A1),FP0      ; FP0=FP0+I3
    fmove.s FP0,Z2(A1)      ; Z2=FP0

    ; Z1=A-B+R3
    fmove.s vA(A1),FP0
    fsub.s  vB(A1),FP0
    fadd.s  R3(A1),FP0
    fmove.s FP0,Z1(A1)

    ; NEXT N
    addi.w  #1,D4           ; increment N
    cmpi.w  #30,D4          ; compare to loop limit
    ble     nextN           ; if less than limit then continue N loop

    ; GOSUB [drawPixel]
    bra     drawPixel

drawRet:
    ; NEXT X
    addi.l  #1,D2           ; increment X
    cmp.l   D0,D2           ; compare X to X1
    ble     nextX           ; if X<X1, then continue X loop

    ; NEXT Y
    bra     printCrLf       ;
CrLfRet:
    addi.l  #1,D3           ; increment Y
    cmp.l   D1,D3           ; compare Y to Y1
    ble     nextY           ; if Y<Y1, then continue Y loop

; end of calculation loop.
; this would be a good place to update the initial parameters to zoom in on a
; region of the fractal and start drawing again
    move.w  LP(A1),D7       ; get loop counter
    subi.w  #1,D7           ; decrement loop counter
    beq     exit            ; start over if loop counter = 0
    move.w  D7,LP(A1)       ; store updated loop counter
    fmove.s #scaler,FP1
    fmove.s I1(A1),FP0      ; I1=I1/scaler
    fdiv.x  FP1,FP0
    fmove.s FP0,I1(A1)
    fmove.s I2(A1),FP0      ; I2=I2/scaler
    fdiv.x  FP1,FP0
    fmove.s FP0,I2(A1)
    fmove.s R1(A1),FP0      ; R1=R1/scaler
    fdiv.x  FP1,FP0
    fmove.s FP0,R1(A1)
    fmove.s R2(A1),FP0      ; R2=R2/scaler
    fdiv.x  FP1,FP0
    fmove.s FP0,R2(A1)
    bra     calcLoop        ; run next loop

; draw the pixel we just calculated
drawPixel:
    move.l  D0,-(SP)        ; save registers
    move.l  D1,-(SP)        ;
    move.l  #63,D0          ; format byte to print
    sub.w   D4,D0           ; 
    moveq.l #2,D1           ; get trap number
    trap    #0              ; print byte
    move.l  (SP)+,D1        ; restore registers
    move.l  (SP)+,D0        ;
    bra     drawRet         ; return to calculation loop

printCrLf
    move.l  D0,-(SP)        ; save registers
    move.l  D1,-(SP)        ;
    move.l  #$0D,D0         ; print CR
    moveq.l #2,D1           ;
    trap    #0              ;
    move.l  #$0A,D0         ; print LF
    moveq.l #2,D1           ;
    trap    #0              ;
    move.l  (SP)+,D1        ; restore registers
    move.l  (SP)+,D0        ;
    bra     CrLfRet         ; return to calculation loop

exit:
    unlk    A6
    movem.l (SP)+,A0-A6/D0-D7
    rts

    bss
    org     0
; variables stored at end of code
variables:
X1: ds.s    1
Y1: ds.s    1
I1: ds.s    1
I2: ds.s    1
I3: ds.s    1
R1: ds.s    1
R2: ds.s    1
R3: ds.s    1
S1: ds.s    1
S2: ds.s    1
Z1: ds.s    1
Z2: ds.s    1
vA: ds.s    1
vB: ds.s    1
LP: ds.w    1               ; loop counter
vidBuf: ds.b 1