; Standalone example. Each cold launch increments a one-byte counter.
; Run only with a disposable save. The colour indicates the previous state.
buildcpr
bank 0
org 0
    di
    ld sp,#bff0
    ld bc,#7f80
    out (c),c
    ld bc,#df81
    out (c),c
    ld hl,#c000
    ld de,#8000
    ld bc,saveModuleEnd-#8000
    ldir
    jp #8000
ifdef SHORT_RECORD
saveLength equ 16
else
saveLength equ 128
endif
    include "marker.asm"
    db "CNT1","M4OK"
    assert $ == #4000

bank 1
org #8000
    call saveInit
    or a
    ld a,#55             ; blue, no device
    jr z,showState
    ld hl,saveBuffer
    ld a,(hl)
    or a
    jr z,emptyRecord
    cp #ff
    jr z,emptyRecord
    ld de,saveGameID
    ld b,4
    call saveCompare
    jr nz,invalid
    ld a,(saveBuffer+saveLength-1)
    cpl
    cp (hl)
    jr nz,invalid
    inc (hl)
    ld a,#52             ; green, valid record loaded
    jr commitCounter
emptyRecord:
    ld b,saveLength
checkBlank:
    cp (hl)
    jr nz,invalid
    inc hl
    djnz checkBlank
    ld hl,saveGameID
    ld de,saveBuffer
    ld bc,4
    ldir
    ld a,1
    ld (de),a
    ld a,#4b             ; white, first launch
commitCounter:
    push af
    ld a,(saveBuffer+4)
    cpl
    ld (saveBuffer+saveLength-1),a
ifdef WAIT_M4
    ; Diagnostic only. Wait about three seconds before the first port write.
    call prepareDisplay
    ld a,#5e          ; yellow during the wait
    call paint
    ld b,6
settle:
    ld hl,0
spin:
    dec hl
    ld a,h
    or l
    jr nz,spin
    djnz settle
endif
    call saveCommit
    pop af
    jr showState
invalid:
    ld a,#4c             ; red, leave unrecognised data alone
showState:
ifdef WAIT_M4
    push af
    call prepareDisplay
    pop af
    call paint
    ; Pulse only the border so a running CPU can be distinguished from a hang.
pulse:
    push af
    ld bc,#7f10
    out (c),c
    ld a,#54
    out (c),a
    call pauseBorder
    pop af
    out (c),a
    push af
    call pauseBorder
    pop af
    jr pulse
pauseBorder:
    ld hl,0
borderWait:
    dec hl
    ld a,h
    or l
    jr nz,borderWait
    ret
prepareDisplay:
    ld hl,crtc
    ld e,0
configure:
    ld b,#bc
    out (c),e
    ld b,#bd
    ld a,(hl)
    out (c),a
    inc hl
    inc e
    ld a,e
    cp 14
    jr nz,configure
    ret
crtc: db 63,40,46,#8e,38,0,25,30,0,7,0,0,#30,0
paint:
endif
    ld bc,#7f10
colourLoop:
    out (c),c
    out (c),a
    dec c
    jp p,colourLoop
ifdef WAIT_M4
    ret
else
idle:
    jr idle
endif
    include "dual.asm"

; Pad to the standard 512 KiB cartridge layout for both devices.
    repeat 30,i
        bank i+1
        org 0
        db 0
    rend
