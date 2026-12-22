' A PNG with a number of bits its colour type cannot have.
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM s AS STRING
s = CHR$(137) + "PNG" + CHR$(13) + CHR$(10) + CHR$(26) + CHR$(10) + pcBE32(13) + "IHDR"
s = s + pcBE32(4) + pcBE32(4) + CHR$(7) + CHR$(2) + STRING$(3, 0) + "crc."
s = s + pcBE32(LEN(_DEFLATE$("abc"))) + "IDAT" + _DEFLATE$("abc") + "crc."
s = s + pcBE32(0) + "IEND" + "crc."
OPEN "broken.png" FOR OUTPUT AS #1: CLOSE #1
OPEN "broken.png" FOR BINARY AS #1: PUT #1, , s: CLOSE #1
PdfNew: PdfPage
PdfImage "broken.png", 10, 10, 20
PRINT "not reached"
