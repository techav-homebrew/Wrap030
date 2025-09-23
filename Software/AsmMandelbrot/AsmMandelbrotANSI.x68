
width:      equ 60
height:     equ 80
escapeLmt:  equ 255
loops:      equ 32              ; how many loops before starting over

; use https://mandel.gart.nz/ to find center values

initCenterR:    fequ.x  -1.500000000
initCenterI:    fequ.x   0.000000000

endCenterR:     fequ.x  -0.5
endCenterI:     fequ.x   0.0

initWidth:      fequ.x   0.000000000000003
initHeight:     fequ.x   0.000000000000002

endWidth:       fequ.x   3.0
endHeight:      fequ.x   2.0

initR1:         fequ.x  initCenterR-(initWidth/2)
initR2:         fequ.x  initCenterR+(initWidth/2)
initI1:         fequ.x  initCenterI-(initHeight/2)
initI2:         fequ.x  initCenterI+(initHeight/2)

endR1:          fequ.x  endCenterR-(endWidth/2)
endR2:          fequ.x  endCenterR+(endWidth/2)
endI1:          fequ.x  endCenterI-(endHeight/2)
endI2:          fequ.x  endCenterI+(endHeight/2)




; deltas below are added to extents each cycle to zoom & recenter
deltaR1:    fequ.x 0-((initR1-endR1)/(loops))
deltaR2:    fequ.x 0-((initR2-endR2)/(loops))
deltaI1:    fequ.x 0-((initI1-endI1)/(loops))
deltaI2:    fequ.x 0-((initI2-endI2)/(loops))

; deltaR1:    equ  0.010
; deltaR2:    equ -0.020
; deltaI1:    equ  0.015
; deltaI2:    equ -0.005

    text
    org     $0
start:
    movem.l A0-A6/D0-D7,-(SP)   ; save all registers
;    link    A6,#0-B             ; set up stack frame for local variables
    lea     variables(PC),A1    ; get pointer to variables region
    move.l  SP,SPsave(A1)       ; save stack pointer

; initializations
; Register-resident variables:
;   X1  -   D5
;   Y1  -   D6
;   X   -   D2
;   Y   -   D3
;   N   -   D4
varInit:
    move.w  #loops,LP(A1)   ; initialize loop counter
    move.l  #width-1,D5     ; X1=width-1
    fmove.l D5,FP0
    fmove.x FP0,X1(A1)
    move.l  #height-1,D6    ; Y1=height-1
    fmove.l D6,FP0
    fmove.x FP0,Y1(A1)
    fmove.x #initI1,FP0       ; I1=-1.0
    fmove.x FP0,I1(A1)
    fmove.x #initI2,FP0        ; I2=1.0
    fmove.x FP0,I2(A1)
    fmove.x #initR1,FP0       ; R1=-2.0
    fmove.x FP0,R1(A1)
    fmove.x #initR2,FP0        ; R2=1.0
    fmove.x FP0,R2(A1)

calcLoop:
    ; 30 S1=(R2-R1)/X1:S2=(I2-I1)/Y1

    ; S1=(R2-R1)/X1
    fmove.x R2(A1),FP0      ; FP0=R2
    fsub.x  R1(A1),FP0      ; FP0=FP0-R1=R2-R1
    fdiv.x  X1(A1),FP0      ; FP0=FP0/X1=(R2-R1)/X1
    fmove.x FP0,S1(A1)      ; S1=FP0

    ; S2=(I2-I1)/Y1
    fmove.x I2(A1),FP0      ; FP0=I2
    fsub.x  I1(A1),FP0      ; FP0=FP0-I1=I2-I1
    fdiv.x  Y1(A1),FP0      ; FP0=FP0/Y1=(I2-I1)/Y1
    fmove.x FP0,S2(A1)      ; S2=FP0

    ; FOR Y=0 TO Y1 STEP 2
    move.l  #0,D3           ; Y=0

nextY:
    bsr     cancelCheck     ; start of each line, check for Ctrl-C
    ; I3=I1+S2*Y
    fmove.l D3,FP0          ; FP0=Y
    fmul.x  S2(A1),FP0      ; FP0=FP0*S2=Y*S2
    fadd.x  I1(A1),FP0      ; FP0=FP0+I1=(S2*Y)+I1
    fmove.x FP0,I3(A1)      ; I3=FP0

    ; FOR X=0 TO X1
    move.l  #0,D2           ; X=0

nextX:
    ; 70 R3=R1+S1*X:Z1=R3:Z2=I3

    ; R3=R1+S1*X
    fmove.l D2,FP0          ; FP0=X
    fmul.x  S1(A1),FP0      ; FP0=FP0*S1=X*S1
    fadd.x  R1(A1),FP0      ; FP0=FP0+R1=(X*S1)+R1
    fmove.x FP0,R3(A1)      ; R3=FP0

    ; Z1=R3
    fmove.x FP0,Z1(A1)      ; Z1=FP0=R3

    ; Z2=I3
    fmove.x I3(A1),FP0      ; FP0=I3
    fmove.x FP0,Z2(A1)      ; Z2=FP0=I3

    ; FOR N=0 TO 15
    move.w  #0,D4           ; N=0

nextN:
    ;moveq.l #0,D0           ; do yield() systrap
    ;trap    #0              ;   each iteration loop
    bsr     cancelCheck     ; check for Ctrl-C (inherent yield)
    ; 90 A=Z1*Z1:B=Z2*Z2

    ; A=Z1*Z1
    fmove.x Z1(A1),FP0      ; FP0=Z1
    fmul.x  FP0,FP0         ; FP0=FP0*FP0=Z1*Z1
    fmove.x FP0,vA(A1)      ; A=FP0

    ; B=Z2*Z2
    fmove.x Z2(A1),FP0      ; FP0=Z2
    fmul.x  FP0,FP0         ; FP0=FP0*FP0=Z2*Z2
    fmove.x FP0,vB(A1)      ; B=FP0

    ; 100 IF A+B>4.0 THEN GOTO 130

    fmove.x vA(A1),FP0      ; FP0=A
    fadd.x  vB(A1),FP0      ; FP0=A+B
    fcmp.x  #4.0,FP0        ; FP0-4.0
    fbgt    drawPixel       ; if FP0>4.0, goto [drawPixel]

    ; 110 Z2=2*Z1*Z2+I3:Z1=A-B+R3

    ; Z2=2*Z1*Z2+I3
    fmove.x Z1(A1),FP0      ; FP0=Z1
    fadd.x  FP0,FP0         ; FP0=FP0+FP0=Z1+Z1=Z1*2
    fmul.x  Z2(A1),FP0      ; FP0=FP0*Z2
    fadd.x  I3(A1),FP0      ; FP0=FP0+I3
    fmove.x FP0,Z2(A1)      ; Z2=FP0

    ; Z1=A-B+R3
    fmove.x vA(A1),FP0
    fsub.x  vB(A1),FP0
    fadd.x  R3(A1),FP0
    fmove.x FP0,Z1(A1)

    ; NEXT N
    addi.w  #1,D4           ; increment N
    cmpi.w  #escapeLmt,D4   ; compare to loop limit
    ble     nextN           ; if less than limit then continue N loop

    ; GOSUB [drawPixel]
    bra     drawPixel

drawRet:
    ; NEXT X
    addi.l  #1,D2           ; increment X
    cmp.l   D5,D2           ; compare X to X1
    ble     nextX           ; if X<X1, then continue X loop

    ; NEXT Y
;    bra     printCrLf       ;
    bsr     printCrLf
CrLfRet:
    addi.l  #2,D3           ; increment Y
    cmp.l   D6,D3           ; compare Y to Y1
    ble     nextY           ; if Y<Y1, then continue Y loop




; end of calculation loop.
; this would be a good place to update the initial parameters to zoom in on a
; region of the fractal and start drawing again
    move.w  LP(A1),D7       ; get loop counter
    subi.w  #1,D7           ; decrement loop counter
    beq     varInit         ; start over if loop counter = 0
    move.w  D7,LP(A1)       ; store updated loop counter

    fmove.x R1(A1),FP0      ; R1=R1+deltaR1
    fadd.x  #deltaR1,FP0
    fmove.x FP0,R1(A1)

    fmove.x R2(A1),FP0      ; R2=R2+deltaR2
    fadd.x  #deltaR2,FP0
    fmove.x FP0,R2(A1)

    fmove.x I1(A1),FP0      ; I1=I1+deltaR1
    fadd.x  #deltaI1,FP0
    fmove.x FP0,I1(A1)

    fmove.x I2(A1),FP0      ; I2=I2+deltaI2
    fadd.x  #deltaI2,FP0
    fmove.x FP0,I2(A1)

    bsr     cancelCheck         ; check for user Ctrl-C
    bsr     printCrLf       ; add a line

    bra     calcLoop        ; run next loop

; draw the pixel we just calculated
drawPixel:
    move.l  #2,D1           ; syscall
    move.b  #$1B,D0         ; escape sequence
    trap    #0              ;
    move.b  #'[',D0         ;
    trap    #0              ;
    move.b  #'4',D0         ;
    trap    #0              ;
    move.b  #'8',D0         ;
    trap    #0              ;
    move.b  #';',D0         ;
    trap    #0              ;
    move.b  #'5',D0         ;
    trap    #0              ;
    move.b  #';',D0         ;
    trap    #0              ;

    move.l  #escapeLmt+1,D7 ; get value to print
    sub.w   D4,D7           ; 
    andi.l  #$00ff,D7       ; force byte only

    divu.w  #100,D7         ; get hundreds
    move.w  D7,D0           ;
    andi.w  #$000f,D0       ; 
    add.b   #$30,D0         ;
    moveq.l #2,D1           ; 
    trap    #0

    eor.w   D7,D7           ; get tens
    swap    D7              ;
    divu.w  #10,D7          ;
    move.w  D7,D0           ;
    andi.w  #$000f,D0       ;
    add.b   #$30,D0         ;
    moveq.l #2,D1           ;
    trap    #0

    swap    D7              ; get ones
    move.w  D7,D0           ;
    andi.b  #$0f,D0         ;
    add.b   #$30,D0         ;
    moveq.l #2,D1           ;
    trap    #0              ;

    move.b  #'m',D0         ; print tail
    trap    #0

    move.b  #$20,D0         ; print space (twice)
    trap    #0
    trap    #0

    bra     drawRet         ; return to calculation loop

printCrLf:
    move.l  #2,D1           ; syscall
    move.b  #$1B,D0         ; escape sequence
    trap    #0              ;
    move.b  #'[',D0         ;
    trap    #0              ;
    move.b  #'4',D0         ;
    trap    #0              ;
    move.b  #'0',D0         ;
    trap    #0              ;
    move.b  #'m',D0         ;
    trap    #0              ;

    move.b  #$0D,D0         ; print CR/LF at end of line
    moveq.l #2,D1           ;
    trap    #0              ;
    move.b  #$0A,D0         ;
    moveq.l #2,D1           ;
    trap    #0              ;
    rts
;    bra     CrLfRet         ;

cancelCheck:
    moveq.l #1,D1           ; systrapconread
    trap    #0              ; 
    cmp.b   #$03,D0         ; check for Ctrl-C
    beq     .cancelExit     ; go exit if Ctrl-C
    rts
.cancelExit:
    bsr     printCrLf           ; reset bkg color & print CRLF
    move.l  SPsave(A1),SP       ; clear stack frame & return pointers
    movem.l (SP)+,A0-A6/D0-D7   ; restore all registers
    rts


;    bss
; variables stored at end of code
variables:
X1:     ds.x    1
Y1:     ds.x    1
I1:     ds.x    1
I2:     ds.x    1
I3:     ds.x    1
R1:     ds.x    1
R2:     ds.x    1
R3:     ds.x    1
S1:     ds.x    1
S2:     ds.x    1
Z1:     ds.x    1
Z2:     ds.x    1
vA:     ds.x    1
vB:     ds.x    1
LP:     ds.w    1           ; loop counter
SPsave: ds.l    1           ; save stack pointer
PAD:    ds.l    4