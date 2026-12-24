; Provisional M4SAVE v2, 16 KiB fixed data at #4000. All mutable state
; is in cartridge RAM. Call once from bank 0 before clearing that RAM.
fullInit:
    ld hl,#8000
    ld de,magic
    ld b,4
    call compareBytes
    jr nz,reject
    xor a
    ld (#8000),a
    ld a,(hl)
    or a
    jr z,reject
    cp #ff
    jr z,reject
    ld c,a
    inc hl
    cpl
    cp (hl)
    jr nz,reject
    inc hl
    ld de,gameID
    ld b,4
    call compareBytes
    jr nz,reject
    ld a,(hl)
    inc hl
    or a
    jr nz,reject
    ld a,(hl)
    cp #40
    jr nz,reject
    ld a,c
    ld (handle),a
    scf
    ret
reject:
    xor a
    ld (handle),a
    ret
compareBytes:
    ld a,(de)
    cp (hl)
    ret nz
    inc hl
    inc de
    djnz compareBytes
    ret
magic: db "M4S2"
; DI. Input HL = data pointer, DE = file offset, A = 1..128.
; Carry means issued, not confirmed. Never write beyond the 16 KiB.
fullWrite:
    or a
    ret z
    cp 129
    jr nc,invalid
    ld (writeCount),a
    push hl
    ld l,a
    ld h,0
    add hl,de
    jr c,outside
    dec hl
    ld a,h
    cp #40
    jr nc,outside

    ld a,(handle)
    or a
    jr z,outside
    ld bc,#fe00
    ld a,7
    out (c),a
    ld a,5
    out (c),a
    ld a,#43
    out (c),a
    ld a,(handle)
    out (c),a
    out (c),e
    out (c),d
    out (c),c
    out (c),c
    call issue
    ld b,#fe
    ld a,(writeCount)
    add a,3
    out (c),a
    ld a,3
    out (c),a
    ld a,#43
    out (c),a
    ld a,(handle)
    out (c),a
    pop hl
    ld a,(writeCount)
stream:
    inc b
    outi
    dec a
    jr nz,stream
    call issue
    scf
    ret
outside:
    pop hl
invalid:
    or a
    ret
issue:
    ld b,#fc
    out (c),c
    ret
; Seek into a different sector and request a byte for writeback.
; Caller specifies D = #00 or #20 according to last written sector.
fullFinish:
    ld a,(handle)
    or a
    ret z
    ld bc,#fe00
    ld a,7
    out (c),a
    ld a,5
    out (c),a
    ld a,#43
    out (c),a
    ld a,(handle)
    out (c),a
    out (c),c
    out (c),d
    out (c),c
    out (c),c
    call issue
    ld b,#fe
    ld a,5
    out (c),a
    ld a,2
    out (c),a
    ld a,#43
    out (c),a
    ld a,(handle)
    out (c),a
    ld a,1
    out (c),a
    out (c),c
    jp issue
