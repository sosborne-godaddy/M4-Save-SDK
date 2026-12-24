buildcpr
bank 0
org 0
    di
    ld sp,#bff0
    ld bc,#7fa0
    out (c),c
    ld bc,#7f88
    out (c),c
    call saveInit
    or a
    jr z,noDevice
    cp 1
    jr z,first
    cp 2
    jr nz,bad
    ld a,(saveBuffer)
    ld hl,saveBuffer+saveSize-1
    cp (hl)
    jr nz,bad
    cp 2
    jr z,green
    cp 1
    jr nz,bad
    ld a,2
    ld e,#53
    jr commit
first:
    ld a,1
    ld e,#4b
commit:
    ld (saveBuffer),a
    ld (saveBuffer+saveSize-1),a
    push de
    call saveWrite
    pop de
    jr nc,bad
    ld a,e
    jr show
green:
    ld a,#52
    jr show
noDevice:
    ld a,#55
    jr show
bad:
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
saveRAM equ #9000
saveSize equ 367
saveVersion equ 1
    include "DualSave.asm"
    ; UD01 belongs to this test. Choose a unique four-character ID for
    ; your game and keep it stable across devices and compatible releases.
    db "UD01","M4OK"
    assert $==#4000
