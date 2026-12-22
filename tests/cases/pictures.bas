' Pictures that programs other than the usual ones write: PNG data flushed on the
' way, high bytes that compress to a stream with the right checksum, the turn a
' camera notes in a JPEG, and a picture that is measured but not drawn. The files
' are made here: small, and without the checksums of PNG, which are not read.
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM d AS STRING, z AS STRING, s AS STRING, i AS LONG, p AS LONG, k AS LONG

WriteFile "flushed.png", Png$(4, 4, 6, Unhex$("78da626070ebf9af91b7e570c0b43bed15fb58bc1938fd01000000ffff9afadfb07cefe1c8f94fdb1b8ff37a330845ccfb6fd500000000ffff3b763869c5bbf6ae0b62de0cd289cbff3b779e3f9cbdf17bfbe49bf2de0042902139"))
' 200 x 200 white with some transparency
s = "": FOR i = 1 TO 200: s = s + CHR$(0) + STRING$(799, 255) + CHR$(254): NEXT
WriteFile "white.png", Png$(200, 200, 6, _DEFLATE$(s))
PdfNew: PdfPage
PdfImage "flushed.png", 10, 10, 20
PdfImage "white.png", 10, 40, 20
d = PdfData
p = INSTR(d, "/Subtype /Image")
DO WHILE p
    k = VAL(MID$(d, INSTR(p, d, "/Length ") + 8))
    z = MID$(d, INSTR(p, d, "stream" + CHR$(10)) + 7, k)
    s = _INFLATE$(z)
    PRINT MID$(d, INSTR(p, d, "/Width"), 25); " bytes"; LEN(s); " hash "; LEFT$(pcHashHex(s), 8); " checksum right:"; RIGHT$(z, 4) = Adler$(s)
    p = INSTR(p + 1, d, "/Subtype /Image")
LOOP

' only asked for its size: not in the file
PdfNew: PdfPage
PRINT "measured:"; PdfImageWidth("white.png"); "x"; PdfImageHeight("white.png");
PRINT " pictures in the file:"; INSTR(PdfData, "/Subtype /Image") > 0

' the eight ways to hold a camera, in the two byte orders of Exif
PdfNew: PdfUnit "pt": PdfPageSize "200x200": PdfCompress 0: PdfPage
FOR i = 1 TO 8
    s = "turn" + LTRIM$(STR$(i)) + ".jpg"
    WriteFile s, Jpeg$(i, i MOD 2)
    PRINT i; PdfImageWidth(s); "x"; PdfImageHeight(s);
    PdfImage s, 50, 50, 60
    d = PdfData
    p = INSTR(d, " cm /Im" + LTRIM$(STR$(i)) + " Do")
    k = _INSTRREV(p, d, "q ")
    PRINT " "; MID$(d, k + 2, p - k - 2)
NEXT

' a PNG file of 8 bits a channel
FUNCTION Png$ (w AS LONG, h AS LONG, ct AS LONG, z AS STRING)
    Png$ = CHR$(137) + "PNG" + CHR$(13) + CHR$(10) + CHR$(26) + CHR$(10) + Chunk$("IHDR", pcBE32(w) + pcBE32(h) + CHR$(8) + CHR$(ct) + STRING$(3, 0)) + Chunk$("IDAT", z) + Chunk$("IEND", "")
END FUNCTION

FUNCTION Chunk$ (nm AS STRING, s AS STRING)
    Chunk$ = pcBE32(LEN(s)) + nm + s + STRING$(4, 0)
END FUNCTION

' the head of a JPEG of 40 x 20 with an orientation: all that pagecraft reads of it
FUNCTION Jpeg$ (turn AS LONG, intel AS LONG)
    DIM t AS STRING
    IF intel THEN
        t = "49492a0008000000" + "0100" + "1201" + "0300" + "01000000" + "0" + LTRIM$(STR$(turn)) + "000000" + "00000000"
    ELSE
        t = "4d4d002a00000008" + "0001" + "0112" + "0003" + "00000001" + "000" + LTRIM$(STR$(turn)) + "0000" + "00000000"
    END IF
    Jpeg$ = Unhex$("ffd8" + "ffe10022" + "457869660000" + t + "ffc00011080014002803012200021101031101" + "ffda0002" + "ffd9")
END FUNCTION

FUNCTION Adler$ (s AS STRING)
    DIM a AS LONG, b AS LONG, i AS LONG
    a = 1
    FOR i = 1 TO LEN(s)
        a = (a + ASC(s, i)) MOD 65521: b = (b + a) MOD 65521
    NEXT
    Adler$ = CHR$(b \ 256) + CHR$(b AND 255) + CHR$(a \ 256) + CHR$(a AND 255)
END FUNCTION

FUNCTION Unhex$ (h AS STRING)
    DIM r AS STRING, i AS LONG
    FOR i = 1 TO LEN(h) STEP 2
        r = r + CHR$(VAL("&H" + MID$(h, i, 2)))
    NEXT
    Unhex$ = r
END FUNCTION

SUB WriteFile (f AS STRING, s AS STRING)
    DIM h AS LONG
    h = FREEFILE
    OPEN f FOR OUTPUT AS #h: CLOSE #h
    OPEN f FOR BINARY AS #h: PUT #h, , s: CLOSE #h
END SUB
