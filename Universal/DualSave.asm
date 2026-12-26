; RASM. Include at the end of bank zero. Supply saveRAM, saveSize,
; saveVersion, then emit the four ASCII game ID bytes and "M4OK".
; Choose a unique ID per game (A-Z and 0-9). See README.md for collision and version rules.
; Entry with DI, bank 0 at zero, ASIC unmapped. AF/BC/DE/HL clobbered.
    assert saveRAM>=#800c
    assert saveSize>=1 && saveSize<=16374
    assert saveVersion>=1 && saveVersion<=255
saveBuffer equ #4009
usTotal equ saveSize+9
; Call once from bank 0. Install the RAM code before touching the device.
saveInit:
    ld hl,usImage
    ld de,saveRAM
    ld bc,saveEnd-saveRAM
    ldir
    jp usLoad
usImage:
    org saveRAM,usImage
usLoad:
    ld hl,saveGameID
    ld de,usHeader
    ld bc,4
    ldir
    ld hl,usHeader
    ld b,4
usID:
    ld a,(hl)
    cp '0'
    jp c,usBad
    cp '9'+1
    jr c,usChar
    cp 'A'
    jp c,usBad
    cp 'Z'+1
    jp nc,usBad
usChar:
    inc hl
    djnz usID
    ld hl,#8000
    ld de,usMagic
    ld b,4
    call usCompareBytes
    jr nz,usTryPico
    call usFullInit
    jp nc,usBad
    ld a,2
    jr usValidate
usTryPico:
    ; Start bank 0 with DI or JP. A file ID can never start with either.
    ld a,(0)
    cp #f3
    jr z,usProbe
    cp #c3
    jp nz,usBad
usProbe:
    ld (usOpcode),a
    ld bc,5
    call usCommand
    ld a,(usOpcode)
    ld hl,0
    cp (hl)
    jr z,usAbsent
    ld de,#4000
    ld bc,#4000
    ldir
    call usStop
    ld a,1
    jr usValidate
usAbsent:
    call usStop
    xor a
    ret
usValidate:
    ld (saveDevice),a
    ld hl,#4000
    ld a,(hl)
    or a
    jr z,usBlank
    cp #ff
    jr z,usBlank
    ld de,usHeader
    ld b,7
    call usCompareBytes
    jr nz,usBad
    call usCRC
    ld hl,(#4007)
    or a
    sbc hl,de
    jr nz,usBad
    ld a,2
    ret
usBlank:
    ld bc,#4000
usScan:
    cp (hl)
    jr nz,usBad
    inc hl
    dec bc
    ld d,a
    ld a,b
    or c
    ld a,d
    jr nz,usScan
    ld hl,saveBuffer
    ld (hl),0
    if saveSize>1
        ld de,saveBuffer+1
        ld bc,saveSize-1
        ldir
    endif
    ld a,1
    ret
usBad:
    xor a
    ld (saveDevice),a
    dec a
    ret

; Carry means issued. Use only after successful init, with DI.
saveWrite:
    ld a,(saveDevice)
    dec a
    cp 2
    jr nc,usRefuse
    ld hl,usHeader
    ld de,#4000
    ld bc,7
    ldir
    call usCRC
    ld (#4007),de
    ld a,(saveDevice)
    cp 2
    jr z,usM4
    ld bc,6
    call usCommand
    ld hl,#4000
    ld de,usTotal
    ld b,0
    ; B starts and ends at zero. Give PicoGX ~1 ms to accept WRITE.
usWriteStart:
    djnz usWriteStart
usStreamPico:
    ld c,(hl)
    ld a,(bc)
    inc hl
    dec de
    ld a,d
    or e
    jr nz,usStreamPico
    ld bc,7
    call usCommand
    ; Keep all cartridge accesses suspended for 12 intervals of ~20 ms
    ; on a standard Plus. Optional hook runs from RAM with interrupts off.
    ld b,12
usWriteGuard:
ifdef SAVE_PICO_TICK
    push bc
    ld a,12
    sub b
    call SAVE_PICO_TICK
    pop bc
endif
    ld hl,2850
usGuardLoop:
    dec hl
    ld a,h
    or l
    jr nz,usGuardLoop
    djnz usWriteGuard
    call usReady
    scf
    ret
usRefuse:
    or a
    ret
usM4:
    ld hl,#4000
    ld de,0
    if usTotal>128
usChunk:
        ld a,128
        call usFullWrite
        ret nc
        ex de,hl
        ld bc,128
        add hl,bc
        ex de,hl
        ld a,d
        cp 0+((usTotal-1) >> 8)
        jr nz,usChunk
        ld a,e
        cp 0+((usTotal-1) & #80)
        jr nz,usChunk
    endif
    ld a,1+((usTotal-1) & 127)
    call usFullWrite
    ret nc
    ld d,#20-(((usTotal-1) >> 8) & #20)
    call usFullFinish
    scf
    ret

usCommand:
    ld a,(#133c)
    ld a,(#25c4)
    ld a,(bc)
    ret
usStop:
    ld bc,7
    call usCommand
    ; Stay in RAM until the boot opcode and the marker are visible.
usReady:
    ld a,(usOpcode)
    ld hl,0
    cp (hl)
    jr nz,usReady
    ld hl,#3ff0
    ld de,usTag
    ld b,6
    call usCompareBytes
    jr nz,usReady
    ret

; CRC-16/CCITT-FALSE over 7 header bytes and the payload.
usCRC:
    ld de,#ffff
    ld hl,#4000
    ld bc,7
    call usCRCBlock
    ld hl,saveBuffer
    ld bc,saveSize
usCRCBlock:
    ld a,(hl)
    inc hl
    xor d
    ld d,a
    push bc
    ld b,8
usBit:
    sla e
    rl d
    jr nc,usNext
    ld a,d
    xor #10
    ld d,a
    ld a,e
    xor #21
    ld e,a
usNext:
    djnz usBit
    pop bc
    dec bc
    ld a,b
    or c
    jr nz,usCRCBlock
    ret
saveDevice: db 0
usOpcode: db 0
usHandle: db 0
usWriteCount: db 0
usTag: db "M4SAVE"
usHeader: ds 4,0
    db saveVersion
    dw saveSize
; Internal M4SAVE v2 transport, namespaced for this library.
; M4SAVE v2, 16 KiB fixed data at #4000. All mutable state
; is in cartridge RAM. Call once from bank 0 before clearing that RAM.
usFullInit:
    ld hl,#8000
    ld de,usMagic
    ld b,4
    call usCompareBytes
    jr nz,usReject
    xor a
    ld (#8000),a
    ld a,(hl)
    or a
    jr z,usReject
    cp #ff
    jr z,usReject
    ld c,a
    inc hl
    cpl
    cp (hl)
    jr nz,usReject
    inc hl
    ld de,usHeader
    ld b,4
    call usCompareBytes
    jr nz,usReject
    ld a,(hl)
    inc hl
    or a
    jr nz,usReject
    ld a,(hl)
    cp #40
    jr nz,usReject
    ld a,c
    ld (usHandle),a
    scf
    ret
usReject:
    xor a
    ld (usHandle),a
    ret
usCompareBytes:
    ld a,(de)
    cp (hl)
    ret nz
    inc hl
    inc de
    djnz usCompareBytes
    ret
usMagic: db "M4S2"
; DI. Input HL = data pointer, DE = file offset, A = 1..128.
; Carry means issued, not confirmed. Never write beyond the 16 KiB.
usFullWrite:
    or a
    ret z
    cp 129
    jr nc,usInvalid
    ld (usWriteCount),a
    push hl
    ld l,a
    ld h,0
    add hl,de
    jr c,usOutside
    dec hl
    ld a,h
    cp #40
    jr nc,usOutside

    ld a,(usHandle)
    or a
    jr z,usOutside
    ld bc,#fe00
    ld a,7
    out (c),a
    ld a,5
    out (c),a
    ld a,#43
    out (c),a
    ld a,(usHandle)
    out (c),a
    out (c),e
    out (c),d
    out (c),c
    out (c),c
    call usIssue
    ld b,#fe
    ld a,(usWriteCount)
    add a,3
    out (c),a
    ld a,3
    out (c),a
    ld a,#43
    out (c),a
    ld a,(usHandle)
    out (c),a
    pop hl
    ld a,(usWriteCount)
usStream:
    inc b
    outi
    dec a
    jr nz,usStream
    call usIssue
    scf
    ret
usOutside:
    pop hl
usInvalid:
    or a
    ret
usIssue:
    ld b,#fc
    out (c),c
    ret
; Seek into a different sector and request a byte for writeback.
; Caller specifies D = #00 or #20 according to last written sector.
usFullFinish:
    ld a,(usHandle)
    or a
    ret z
    ld bc,#fe00
    ld a,7
    out (c),a
    ld a,5
    out (c),a
    ld a,#43
    out (c),a
    ld a,(usHandle)
    out (c),a
    out (c),c
    out (c),d
    out (c),c
    out (c),c
    call usIssue
    ld b,#fe
    ld a,5
    out (c),a
    ld a,2
    out (c),a
    ld a,#43
    out (c),a
    ld a,(usHandle)
    out (c),a
    ld a,1
    out (c),a
    out (c),c
    jp usIssue
saveEnd:
    assert saveEnd<=#c000
    org usImage+(saveEnd-saveRAM)
    assert $<=#3ff0
    ds #3ff0-$,0
    db "M4SAVE",2,128
saveGameID:
