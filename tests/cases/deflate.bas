' The deflate and inflate written in BASIC (the module's own pc names): streams
' made by zlib, and round trips of text, bytes and data that does not compress.
'$IMPORT:'pagecraft'
$CONSOLE:ONLY

DIM z AS STRING, s AS STRING, d AS STRING, i AS LONG

' made by zlib: a fixed Huffman block, a stored block, a dynamic Huffman block
z = Unhex("78dacb48cdc9c957c840220b12d353938b12d34a008e910a4a")
PRINT "fixed: ["; pcInflate(z, -1); "]"; pcgIErr
z = Unhex("7801010700f8ff73746f726564210bef02b3")
PRINT "stored: ["; pcInflate(z, -1); "]"; pcgIErr
z = Unhex("78daedcab10d00200804c05951124424510905dbbb86c55f7d34bacfcca1d5a26e2593afa21db6f5ac0ceee78a3521343434343434b47fdb03d4825111")
d = pcInflate(z, -1)
s = ""
FOR i = 0 TO 1999: s = s + CHR$(((i * i * 7 + i \ 3) MOD 26) + 97): NEXT
PRINT "dynamic:"; LEN(d); (d = s); pcgIErr

' a stream that is cut short is an error, not a crash
d = pcInflate(LEFT$(z, 20), -1)
PRINT "cut short: error"; (pcgIErr <> 0)

' round trips
Trip "empty", ""
Trip "one byte", "A"
Trip "text", "The quick brown fox jumps over the lazy dog. The quick brown fox jumps over the lazy dog."
s = "": FOR i = 0 TO 255: s = s + CHR$(i): NEXT
Trip "all bytes", s
Trip "zeros", STRING$(100000, 0)
s = "": FOR i = 1 TO 3000: s = s + "line" + STR$(i) + " of a page" + CHR$(10): NEXT
Trip "lines", s
DIM seed AS LONG: seed = 1
s = SPACE$(50000)
FOR i = 1 TO 50000
    seed = (seed * 1103515245 + 12345) AND &H7FFFFFFF
    ASC(s, i) = (seed \ 65536) AND 255
NEXT
Trip "noise", s

SUB Trip (what AS STRING, s AS STRING)
    DIM z AS STRING, back AS STRING
    z = pcDeflate(s)
    back = pcInflate(z, -1)
    PRINT what; ":"; LEN(s); "bytes,"; (back = s) AND (pcgIErr = 0); "zlib header"; ASC(z, 1) = &H78; "no larger than stored:"; LEN(z) <= LEN(s) + 5 * (LEN(s) \ 65535 + 1) + 6
END SUB

FUNCTION Unhex$ (h AS STRING)
    DIM r AS STRING, i AS LONG
    FOR i = 1 TO LEN(h) STEP 2
        r = r + CHR$(VAL("&H" + MID$(h, i, 2)))
    NEXT
    Unhex$ = r
END FUNCTION
