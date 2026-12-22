' A PNG that says it is far larger than its data can be: a message, and no attempt
' to find memory for it.
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM s AS STRING
s = CHR$(137) + "PNG" + CHR$(13) + CHR$(10) + CHR$(26) + CHR$(10) + pcBE32(13) + "IHDR"
s = s + pcBE32(60000) + pcBE32(60000) + CHR$(8) + CHR$(6) + STRING$(3, 0) + "crc."
s = s + pcBE32(LEN(_DEFLATE$("abc"))) + "IDAT" + _DEFLATE$("abc") + "crc."
s = s + pcBE32(0) + "IEND" + "crc."
OPEN "broken.png" FOR OUTPUT AS #1: CLOSE #1
OPEN "broken.png" FOR BINARY AS #1: PUT #1, , s: CLOSE #1
PdfNew: PdfPage
PdfImage "broken.png", 10, 10, 20
PRINT "not reached"
