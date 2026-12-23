' A JPEG that says it is 0 pixels wide.
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM s AS STRING
s = CHR$(255) + CHR$(216) + CHR$(255) + CHR$(&HC0) + pcBE16(11) + CHR$(8) + pcBE16(20) + pcBE16(0) + CHR$(1) + STRING$(3, 1)
OPEN "broken.jpg" FOR OUTPUT AS #1: CLOSE #1
OPEN "broken.jpg" FOR BINARY AS #1: PUT #1, , s: CLOSE #1
PdfNew: PdfPage
PdfImage "broken.jpg", 10, 10, 20
PRINT "not reached"
