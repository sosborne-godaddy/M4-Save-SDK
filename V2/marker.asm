; Include at the end of bank 0, then emit four game ID bytes and "M4OK".
    assert $<=#3ff0
    ds #3ff0-$,0
    db "M4SAVE",2,128
gameID:
