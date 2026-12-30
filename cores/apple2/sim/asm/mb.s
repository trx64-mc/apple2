; T384: the bench program of the Mockingboard in slot 4 (tb_a2_mb.vhd). Written for this project (TREX), no code of another program.
; The bench writes a command number into CMD; the program does it, leaves its results from RES on and clears CMD.
; The timer rows (cmd 2) measure what mb-audit's 6522 tests measure: which pass of a 14 cycle polling loop sees the timer's flag, and what the
; counter reads 13 and 23 cycles later. The expected values are in the bench.
        .include "apple.inc"
CMD     = $02F0
COUNT   = $02F2         ; interrupts taken (16 bit)
WARMS   = $02F4         ; Ctrl-Resets seen
WARMF   = $03F4         ; the machine's power-up byte: a cold reset clears it
RES     = $0310
VP      = $10           ; the VIA the subroutines work on
IVEC    = $12           ; the interrupt routine
RP      = $14           ; results
T0      = $16
T1      = $17
T2      = $18
OL      = $19           ; the offset of the low counter (LDY zp: 3 cycles)
ORB     = 0
ORA_    = 1
DDRB    = 2
DDRA    = 3
T1CL    = 4
T1CH    = 5
T1LL    = 6
T1LH    = 7
T2CL    = 8
T2CH    = 9
ACR     = 11
IFR     = 13
IER     = 14
V1      = $C400
V2      = $C480

        * = $E000
reset:  sei
        cld
        ldx #$ff
        txs
        lda WARMF
        cmp #$A5
        beq warm
        lda #$A5
        sta WARMF
        stz WARMS
        stz COUNT
        stz COUNT+1
        stz CMD
        bra main
warm:   inc WARMS
main:   lda CMD
        beq main
        asl a
        tax
        lda #<RES
        sta RP
        lda #>RES
        sta RP+1
        jsr disp
        stz CMD
        bra main
disp:   jmp (cmds-2,x)
cmds:   .word detect, timers, irq1000, ays, tonel, toner, loud, quiet, music, marks, state, hold, click, off, r0

put:    sta (RP)
        inc RP
        bne +
        inc RP+1
+
r0:     rts
usev1:  lda #<V1
        bra +
usev2:  lda #<V2
+       sta VP
        lda #>V1
        sta VP+1
        rts
irq:    jmp (IVEC)

; ---------------------------------------------------------------- 1: the usual detection: two reads of a timer 8 cycles apart
        .align 256
detect: jsr usev1
        jsr det
        jsr usev2
det:    lda #T1CL
        jsr det1
        lda #T2CL
det1:   clc
        adc VP
        sta VP
        sec
        .page
        lda (VP)
        sta T0
        sbc (VP)
        .endp
        jsr put
        lda VP
        and #$80
        sta VP
        rts

; ---------------------------------------------------------------- 2: the timers
row     .macro n, tl, mask
        .page
        lda #<\n
        ldy #\tl
        sty OL
        sta (VP),y
        lda #>\n
        iny
        sta (VP),y              ; cycle 0
        ldx #0
        ldy #IFR
-       lda (VP),y              ; cycle 9 + 14 x
        and #\mask
        bne +
        inx
        bne -
+       ldy OL
        lda (VP),y
        sta T0
        iny
        lda (VP),y
        .endp
        sta T1
        txa
        jsr put
        lda T0
        jsr put
        lda T1
        jsr put
        .endm
        .align 256
rows1:  #row $0103, T1CL, $40
        #row $0104, T1CL, $40
        #row $0100, T1CL, $40
        rts
        .align 256
rows2:  #row $00F5, T1CL, $40
        #row $0104, T2CL, $20
        #row $0103, T2CL, $20
        rts
        .align 256
rows3:  #row $00F5, T2CL, $20
        rts
; the counter read every 7 cycles from cycle 4 on
seq     .macro n
        lda #<\n
        sta V1+T1CL
        lda #>\n
        sta V1+T1CH
        .for k = 0, k < 8, k += 1
        lda V1+T1CL
        sta T2+2+k
        .next
        ldx #0
-       lda T2+2,x
        jsr put
        inx
        cpx #8
        bne -
        .endm
; where the interrupt of timer 1 is taken in a row of NOPs (2 cycles each): the number of NOPs done
sled    .macro n
        lda #\n
        sta V1+T1CL
        ldx #0
        cli
        stz V1+T1CH             ; cycle 0
        .fill 14, $EA
        sei
        lda T0
        jsr put
        .endm
; STA zp / STX zp after CLI, the interrupt reads zp
probe   .macro n
        lda #\n
        sta V1+T1CL
        stz V1+T1CH
        lda #2
        ldx #1
        cli
        sta T1
        stx T1
        nop
        nop
        nop
        sei
        lda T0
        jsr put
        .endm
timers: jsr usev1
        jsr rowall
        jsr usev2
        jsr rowall
        #seq 7
        #seq 0
        lda #$C0
        sta V1+IER
        lda V1+IER              ; 0xC0
        jsr put
        lda #<isled
        sta IVEC
        lda #>isled
        sta IVEC+1
s7:     #sled 7
s8:     #sled 8
s9:     #sled 9
s10:    #sled 10
        lda #<iprobe
        sta IVEC
        lda #>iprobe
        sta IVEC+1
        #probe 6
        #probe 7
        ; latch 0, free running: the flag comes back after every clear, so the interrupt is taken again right after each RTI; the third one ends it
        lda #<ithree
        sta IVEC
        lda #>ithree
        sta IVEC+1
        stz COUNT
        stz COUNT+1
        lda #$40
        sta V1+ACR
        stz V1+T1CL
        stz V1+T1CH
        cli
        nop
        sei
        lda COUNT
        jsr put                 ; 3
        lda V1+T1CL
        nop
        nop
        lda V1+IFR
        jsr put                 ; 0x40
        stz V1+ACR
        lda #$7F
        sta V1+IER
        lda V1+IER              ; 0x80
        jmp put
rowall: jsr rows1
        jsr rows2
        jmp rows3
isled:  pha
        phx
        lda V1+T1CL
        tsx
        lda $0104,x             ; the return address, low
        sta T0                  ; the bench takes the difference to the row's first NOP (the table at $FF00)
        plx
        pla
        rti
iprobe: pha
        lda V1+T1CL
        lda T1
        sta T0
        pla
        rti
ithree: pha
        lda V1+T1CL
        inc COUNT
        lda COUNT
        cmp #3
        bne +
        lda #$7F
        sta V1+IER
+       pla
        rti
icount: pha
        lda V1+T1CL
        inc COUNT
        bne +
        inc COUNT+1
+       pla
        rti

; ---------------------------------------------------------------- 3: 1000 interrupts of a free running timer, the time taken by the other VIA's T2
irq1000: lda #<ik
        sta IVEC
        lda #>ik
        sta IVEC+1
        stz COUNT
        stz COUNT+1
        lda #$40
        sta V1+ACR
        lda #$C0
        sta V1+IER
        lda #64                 ; period 66
        sta V1+T1CL
        lda #$FF
        sta V2+T2CL
        ldx V1+T1CL             ; no old flag: it would be taken as the first interrupt
        sta V2+T2CH             ; cycle 0
        cli
        stz V1+T1CH             ; cycle 6
-       lda COUNT+1
        cmp #>1000
        bne -
-       lda COUNT
        cmp #<1000
        bne -
        lda T0
        jsr put
        lda T1
        jsr put
        lda COUNT
        jsr put
        lda COUNT+1
        jsr put
        lda V1+IFR
        and #$40
        jmp put
ik:     pha
        lda V1+T1CL
        inc COUNT
        bne +
        inc COUNT+1
+       lda COUNT+1
        cmp #>1000
        bne +
        lda COUNT
        cmp #<1000
        bne +
        lda V2+T2CL             ; the 1000th: the time, and no more
        sta T0
        lda V2+T2CH
        sta T1
        lda #$7F
        sta V1+IER
+       pla
        rti

; ---------------------------------------------------------------- 4: the AYs behind the VIAs
ayinit: lda #$FF
        ldy #DDRA
        sta (VP),y
        lda #$07
        ldy #DDRB
        sta (VP),y
        lda #0                  ; reset
        sta (VP)
        lda #4
        sta (VP)
        rts
aylat:  ldy #ORA_               ; A = register
        sta (VP),y
        lda #7
        bra +
aywr:   ldy #ORA_               ; A = data
        sta (VP),y
        lda #6
+       sta (VP)
        lda #4
        sta (VP)
        rts
ayrd:   lda #0
        ldy #DDRA
        sta (VP),y
        lda #5
        sta (VP)
        ldy #ORA_
        lda (VP),y
        tax
        lda #4
        sta (VP)
        lda #$FF
        ldy #DDRA
        sta (VP),y
        txa
        rts
ayset:  phx                     ; register A = X
        jsr aylat
        pla
        jmp aywr
ays:    jsr usev1
        jsr aytest
        jsr usev2
aytest: jsr ayinit
        ldx #0                  ; 16 registers: FF written, read back
-       phx
        txa
        jsr aylat
        lda #$FF
        jsr aywr
        jsr ayrd
        jsr put
        plx
        inx
        cpx #16
        bne -
        lda #2                  ; $55 into R2; the address $12 selects nothing: the write is lost, the read gives FF
        ldx #$55
        jsr ayset
        lda #$12
        ldx #$AA
        jsr ayset
        jsr ayrd
        jsr put
        lda #2
        jsr aylat
        jsr ayrd
        jsr put
        lda #0                  ; the reset pin: everything 0
        sta (VP)
        lda #4
        sta (VP)
        ldx #0
        stz T0
-       phx
        txa
        jsr aylat
        jsr ayrd
        ora T0
        sta T0
        plx
        inx
        cpx #14
        bne -
        lda T0
        jmp put

; ---------------------------------------------------------------- 5, 6: one tone on channel A of the left / the right AY; the other card half is reset
tonel:  jsr usev2
        jsr ayinit
        jsr usev1
        ldx #64
        bra tone
toner:  jsr usev1
        jsr ayinit
        jsr usev2
        ldx #100
tone:   phx
        jsr ayinit
        plx
        lda #0
        jsr ayset
        lda #7
        ldx #$3E
        jsr ayset
        lda #8
        ldx #$0F
        jmp ayset
; 7: all six voices constantly high (tone and noise off) at the full volume, 8: silent again
loud:   ldx #$0F
        bra six
quiet:  ldx #0
six:    stx T2
        jsr usev1
        jsr sx1
        jsr usev2
sx1:    lda #$FF
        ldy #DDRA
        sta (VP),y
        lda #7
        ldy #DDRB
        sta (VP),y
        lda #7
        ldx #$3F
        jsr ayset
        lda #8
        ldx T2
        jsr ayset
        lda #9
        ldx T2
        jsr ayset
        lda #10
        ldx T2
        jmp ayset
; 9: the timer interrupt of a music player goes on in the background (period $0400)
music:  lda #<icount
        sta IVEC
        lda #>icount
        sta IVEC+1
        stz COUNT
        stz COUNT+1
        lda #$40
        sta V1+ACR
        lda #$C0
        sta V1+IER
        lda #$FE
        sta V1+T1CL
        lda #$03
        sta V1+T1CH
        cli
        rts
; 10: T1 latches a value that has to survive a Ctrl-Reset; 11: the state of VIA 1 (after one), without a write
marks:  lda #$34
        sta V1+T1LL
        lda #$02
        sta V1+T1LH
        rts
state:  ldx #0
-       ldy regs,x
        lda V1,y
        jsr put
        inx
        cpx #10
        bne -
        rts
regs:   .byte T1LL, T1LH, ACR, 12, IFR, IER, DDRA, DDRB, ORA_, ORB
; 12: a block command of the slot 7 card: the CPU waits; VIA 1's T2 before and after
hold:   lda #$FF
        sta V1+T2CL
        sta V1+T2CH
        lda #1
        sta $C0F2
        lda $C0F0
        lda V1+T2CL
        jsr put
        lda V1+T2CH
        jmp put
click:  lda SPKR
        rts
off:    sei
        lda #$7F
        sta V1+IER
        rts

        * = $FF00
        .byte <(s7+11), <(s8+11), <(s9+11), <(s10+11)   ; the first NOP of each sled
        * = $FFFA
        .word reset, reset, irq
