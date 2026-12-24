buildcpr
bank 0
org 0
    di
    ld sp,#bff0
    ld bc,#7fa0
    out (c),c
    ld bc,#7f88
    out (c),c
    call fullInit
    jp nc,noToken
    ld hl,#4000
    ld a,(hl)
    or a
    jr z,blank
    cp #ff
    jr z,blank
    ld de,gameID
    ld b,4
    call compareBytes
    jp nz,badData
    ld a,(hl)
    cp 1
    jr z,known
    cp 2
    jp nz,badData
known:
    ld c,a
    inc hl
verify:
    ld a,h
    xor l
    xor c
    cp (hl)
    jr nz,badData
    inc hl
    bit 7,h
    jr z,verify
    ld a,c
    cp 2
    jr z,done
    inc c
    jr fill
blank:
    cp (hl)
    jr nz,badData
    inc hl
    bit 7,h
    jr z,blank
    ld c,1
fill:
    ld hl,#4005
fillNext:
    ld a,h
    xor l
    xor c
    ld (hl),a
    inc hl
    bit 7,h
    jr z,fillNext
    ld hl,gameID
    ld de,#4000
    ld a,c
    ld bc,4
    ldir
    ld (de),a
    ld hl,#4000
    ld de,0
writeNext:
    ld a,128
    call fullWrite
    jr nc,badData
    ld bc,128
    ex de,hl
    add hl,bc
    ex de,hl
    bit 6,d
    jr z,writeNext
    ld d,0
    call fullFinish
    ld a,(#4004)
    dec a
    ld a,#4b
    jr z,show
    ld a,#53
    jr show
done:
    ld a,#52
    jr show
noToken:
    ld a,#58
    jr show
badData:
    ld a,#4c
show:
    ld (#8102),a
    ld bc,#7f10
    out (c),c
    out (c),a
    ld c,0
    out (c),c
    out (c),a
    halt
    jr show
handle equ #8100
writeCount equ #8101
    include "sdk.asm"
    include "marker.asm"
    db "V2FT","M4OK"
    assert $==#4000
