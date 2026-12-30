; T384 S7: a machine without a card in slot 4 (tb_a2_mboff.vhd): busy with the text page, the speaker, reads of $C400-$C4FF and $C0C0-$C0CF
; (the floating bus, summed and stored) and writes to them, interrupts enabled. Written for this project (TREX).
        .include "apple.inc"
        * = $F000
reset:  sei
        cld
        ldx #$ff
        txs
        lda TXTSET
        lda PAGE1
        lda COL80_OFF
        stz PTR
        lda #4
        sta PTR+1
        ldy #0
fill:   tya
        eor PTR+1
        sta (PTR),y
        iny
        bne fill
        inc PTR+1
        lda PTR+1
        cmp #8
        bne fill
        ldx #0
        stz LOG
        cli
loop:   lda $C400,x
        eor LOG
        sta LOG
        lda $C0C0
        adc LOG
        sta LOG+1,x
        txa
        sta $C400,x
        sta $C0C4
        inx
        txa
        and #$1f
        bne loop
        lda SPKR
        bra loop
irq:    inc LOG+255
        rti
        * = $FFFA
        .word reset, reset, irq
