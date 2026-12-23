; Include in cartridge bank 0 at the end of the bank. The caller appends
; exactly four game ID bytes followed by "M4OK". See README.md.
    assert $ <= #3ff0
    assert saveLength >= 16
    assert saveLength <= 128
    ds #3ff0-$,0
    db "M4SAVE",1,saveLength
saveGameID:
