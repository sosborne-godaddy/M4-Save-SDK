; RASM. Copy this whole module to writable RAM. Enter with DI, bank 0 at
; zero, ASIC registers unmapped, stack and saveBuffer outside bank 0.
; Clobbers AF, BC, DE, HL. See README.md for record validation rules.
saveInit:
    xor a
    ld (saveDevice),a
    ld hl,(#7000)
    ld (#7000),a
    ld de,#344d
    or a
    sbc hl,de
    jr nz,saveTryPico
    ld hl,(#7002)
    ld de,#3153
    or a
    sbc hl,de
    jr nz,saveTryPico
    ld hl,(#7004)
    ld a,h
    cpl
    cp l
    jr nz,saveDisabled
    or a
    jr z,saveDisabled
    cp #ff
    jr z,saveDisabled
    ld (saveSeek+3),a
    ld (saveNext+3),a
    ld (saveRead+3),a
    ld (savePacket+3),a
    ld hl,#7006
    ld de,saveGameID-1
    ld b,5
    call saveCompare
    jr nz,saveDisabled
    ld de,saveBuffer
    ld bc,saveLength
    ldir
    ld a,2
    jr saveFound
saveTryPico:
    ld hl,#5000
saveWait:
    dec hl
    ld a,h
    or l
    jr nz,saveWait
    ld a,(#133c)
    ld a,(#25c4)
    ld a,(5)
    ld hl,0
    ld de,saveBuffer
    ld bc,saveLength
    ldir
    ld a,(#133c)
    ld a,(#25c4)
    ld a,(7)
    ld hl,0
    ld de,saveBuffer
    ld b,saveLength
    call saveCompare
    jr z,saveDisabled
    ld a,1
saveFound:
    ld (saveDevice),a
    ret
saveDisabled:
    xor a
    ret
saveCompare:
    ld a,(de)
    cp (hl)
    ret nz
    inc de
    inc hl
    djnz saveCompare
    ret

; Call only after validating the original record and building a new one.
saveCommit:
    ld a,(saveDevice)
    or a
    ret z
    ld hl,saveBuffer
    ld de,saveGameID
    ld b,4
    call saveCompare
    ret nz
    ld a,(saveDevice)
    cp 2
    jr z,saveM4
    cp 1
    ret nz
    ld hl,saveBuffer
    ld b,0
    ld d,saveLength
    ld a,(#133c)
    ld a,(#25c4)
    ld a,(6)
    ; B starts and ends at zero. Give PicoGX ~1 ms to accept WRITE.
saveWriteStart:
    djnz saveWriteStart
saveSequential:
    ld c,(hl)
    ld a,(bc)
    inc hl
    dec d
    jr nz,saveSequential
    ld a,(#133c)
    ld a,(#25c4)
    ld a,(7)
    ; Keep all cartridge accesses suspended for 12 intervals of ~20 ms
    ; on a standard Plus. Optional hook runs from RAM with interrupts off.
    ld b,12
saveWriteGuard:
ifdef SAVE_PICO_TICK
    push bc
    ld a,12
    sub b
    call SAVE_PICO_TICK
    pop bc
endif
    ld hl,2850
saveGuardLoop:
    dec hl
    ld a,h
    or l
    jr nz,saveGuardLoop
    djnz saveWriteGuard
    ret
saveM4:
    ld hl,saveSeek
    call saveSend
    ld hl,savePacket
    call saveSend
    ld hl,saveNext
    call saveSend
    ld hl,saveRead
saveSend:
    ld bc,#fe00
    ld a,(hl)
    inc a
saveOut:
    inc b
    outi
    dec a
    jr nz,saveOut
    ld b,#fc
    out (c),c
    ret
saveDevice: db 0
saveSeek: db 7,5,#43,0,0,0,0,0
saveNext: db 7,5,#43,0,1,#20,0,0
saveRead: db 5,2,#43,0,1,0
savePacket: db 3+saveLength,3,#43,0
saveBuffer: ds saveLength,0
saveModuleEnd:
