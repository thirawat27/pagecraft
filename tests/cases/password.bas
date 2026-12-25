' A password on the file. The key, the salts and the starting blocks are random, so no byte of
' them is compared with a known one: only what has to be the same or different is looked at.
'$IMPORT:'pagecraft_password'
'$IMPORT:'qbtest'
$CONSOLE:ONLY

DIM d AS STRING, e AS STRING, s AS STRING, i AS LONG, u AS STRING, o AS STRING, k AS STRING, k2 AS STRING

TestTiming 0
' the numbers are those of FIPS 180-4 and of hashlib and cryptography in Python
Test "SHA-384 and AES, which the password needs"
Fresh
ExpectText LCASE$(pcHexOf(pcSha2("abc", 384))), "cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7"
FOR i = 0 TO 31: s = s + CHR$(i): NEXT
pcAesKey s
ExpectText LCASE$(pcHexOf(pcAesCbc(Unhex("00112233445566778899aabbccddeeff"), STRING$(16, 0)))), "8ea2b7ca516745bfeafc49904b496089"

Test "a password seals the text and the title"
Fresh
PdfTitle "Secret title"
PdfPrint "secret"
PdfPassword "open", "owner", "print,copy"
d = PdfData: k = pcgKey
ExpectContains d, "/Filter /Standard /V 5 /R 6"
ExpectContains d, "/CFM /AESV3"
Expect INSTR(d, "Secret title") = 0, "without " + "Secret title"
Expect INSTR(d, "736563726574") = 0, "without " + "736563726574"

Test "the right password opens it, another one does not"
' as a reader does it: the hash of the password with the salt for checking is in /U and /O
u = Unhex(HexAfter(d, "/U <", 96)): o = Unhex(HexAfter(d, "/O <", 96))
Expect pcPwHash("open", MID$(u, 33, 8), "") = LEFT$(u, 32), "open"
Expect pcPwHash("Open", MID$(u, 33, 8), "") <> LEFT$(u, 32), "not Open"
Expect pcPwHash("owner", MID$(o, 33, 8), u) = LEFT$(o, 32), "owner"
Expect pcPwHash("open", MID$(o, 33, 8), u) <> LEFT$(o, 32), "open is not the owner"
' with the salt for the key it gives what the key of the file is encrypted with
pcAesKey pcPwHash("open", MID$(u, 41, 8), "")
Expect pcAesCbc(k, STRING$(16, 0)) = Unhex(HexAfter(d, "/UE <", 64)), "the key in /UE"
pcAesKey pcPwHash("owner", MID$(o, 41, 8), u)
Expect pcAesCbc(k, STRING$(16, 0)) = Unhex(HexAfter(d, "/OE <", 64)), "the key in /OE"

Test "the same document again has other salts, keys and starting blocks"
e = PdfData: k2 = pcgKey
ExpectEqual LEN(k), 32
Expect k <> k2, "the key"
Expect HexAfter(d, "/U <", 64) <> HexAfter(e, "/U <", 64), "the hash of the user's password"
Expect MID$(u, 33, 8) <> MID$(Unhex(HexAfter(e, "/U <", 96)), 33, 8), "a salt of /U"
Expect MID$(u, 41, 8) <> MID$(Unhex(HexAfter(e, "/U <", 96)), 41, 8), "the other salt of /U"
Expect MID$(o, 33, 8) <> MID$(Unhex(HexAfter(e, "/O <", 96)), 33, 8), "a salt of /O"
Expect MID$(o, 41, 8) <> MID$(Unhex(HexAfter(e, "/O <", 96)), 41, 8), "the other salt of /O"
Expect HexAfter(d, "/UE <", 64) <> HexAfter(e, "/UE <", 64), "/UE"
Expect HexAfter(d, "/OE <", 64) <> HexAfter(e, "/OE <", 64), "/OE"
Expect HexAfter(d, "/Perms <", 32) <> HexAfter(e, "/Perms <", 32), "/Perms"
Expect HexAfter(d, "/ID [<", 32) <> HexAfter(e, "/ID [<", 32), "/ID"
Expect HexAfter(d, "/Title <", 32) <> HexAfter(e, "/Title <", 32), "the block of a string"
Expect HexAfter(d, "stream" + CHR$(10), 16) <> HexAfter(e, "stream" + CHR$(10), 16), "the block of a stream"
Expect HexAfter(d, "/CreationDate <", 32) <> HexAfter(d, "/ModDate <", 32), "two strings of one file"
ExpectEqual LEN(d), LEN(e)

Test "without the password it is plain again, and the same every time"
PdfPassword ""
e = PdfData
ExpectContains e, "Secret title"
Expect INSTR(e, "/Encrypt") = 0, "without " + "/Encrypt"
Expect e = PdfData, "the same bytes"

TestDone

SUB Fresh
    PdfNew "A5": PdfCompress 0: PdfDate "2026-12-14": PdfPage: PdfFont "Helvetica", 10
END SUB

' The n characters of s after what.
FUNCTION HexAfter$ (s AS STRING, what AS STRING, n AS LONG)
    HexAfter$ = MID$(s, INSTR(s, what) + LEN(what), n)
END FUNCTION

FUNCTION Unhex$ (h AS STRING)
    DIM i AS LONG, r AS STRING
    FOR i = 1 TO LEN(h) STEP 2: r = r + CHR$(VAL("&H" + MID$(h, i, 2))): NEXT
    Unhex$ = r
END FUNCTION
