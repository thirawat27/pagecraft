'===============================================================================
' pagecraft_password ('$IMPORT:'pagecraft_password')
'===============================================================================
' Encrypted PDF files for pagecraft (AES with a key of 256 bits, ISO 32000-2):
'
'   '$IMPORT:'pagecraft_password'
'   PdfPage
'   PdfPrint "Between us"
'   PdfPassword "a long password"
'   PdfSave "sealed.pdf"
'
' The key of the file, the salts and the starting blocks are random bytes of the
' system, from webnest_crypto of the webnest package (which does not bring the web
' server). It is a module of its own so that programs without passwords do not
' carry it.
'===============================================================================

$LET PAGECRAFT_PASSWORD = 1

'$IMPORT:'pagecraft'
'$IMPORT:'webnest_crypto'
'$IMPORT:'hash'

' the passwords, what the user may do, and the key of the file
DIM SHARED pcgPwUser AS STRING, pcgPwOwner AS STRING, pcgPwAllow AS LONG, pcgKey AS STRING
' the constants of SHA-384 and AES, and the key AES works with
DIM SHARED pcgShaReady AS LONG, pcgShaK(0 TO 79) AS _UNSIGNED _INTEGER64
DIM SHARED pcgAesReady AS LONG, pcgSbox(0 TO 255) AS LONG, pcgAesT(0 TO 1023) AS _UNSIGNED LONG
DIM SHARED pcgAesK(0 TO 59) AS _UNSIGNED LONG, pcgAesR AS LONG

' Encrypts the file (AES with a key of 256 bits). user: the password to open it ("": anyone
' can open it); owner: the one that may do everything; allow: what the user may do in a reader
' that keeps to it: "all", "none", or some of print, copy, edit, notes and fill, separated by commas.
' Letters, digits and signs of ASCII, 127 at most. PdfPassword "" takes it off.
SUB PdfPassword (user AS STRING, OPTIONAL owner AS STRING = "", OPTIONAL allow AS STRING = "all")
    REDIM parts(0) AS STRING
    DIM i AS LONG, n AS LONG, p AS _INTEGER64, t AS STRING
    pcNeed
    pcgPwOn = 0
    t = user + owner
    IF LEN(t) = 0 THEN EXIT SUB
    IF LEN(user) > 127 OR LEN(owner) > 127 THEN pcFail "PdfPassword: more than 127 letters"
    FOR i = 1 TO LEN(t)
        IF ASC(t, i) < 32 OR ASC(t, i) > 126 THEN pcFail "PdfPassword: only letters, digits and signs of ASCII"
    NEXT
    ' the bits that are always 1, and that text can be read aloud
    p = 4294963392&& + 512
    n = pcSplit(allow, ",", parts())
    FOR i = 1 TO n
        SELECT CASE LCASE$(LTRIM$(RTRIM$(parts(i))))
            CASE "all": p = p OR 4 OR 8 OR 16 OR 32 OR 256 OR 1024 OR 2048
            CASE "none", ""
            CASE "print": p = p OR 4 OR 2048
            CASE "copy": p = p OR 16
            CASE "edit": p = p OR 8 OR 1024
            CASE "notes": p = p OR 32
            CASE "fill": p = p OR 256
            CASE ELSE: pcFail "PdfPassword: all, none, print, copy, edit, notes or fill, not " + parts(i)
        END SELECT
    NEXT
    IF (p AND 3388) <> 3388 AND LEN(owner) = 0 THEN pcFail "PdfPassword: limits need an owner password"
    IF LEN(owner) > 0 AND owner = user AND (p AND 3388) <> 3388 THEN pcFail "PdfPassword: limits need an owner password that is not the user's"
    pcgPwOn = -1: pcgPwUser = user: pcgPwOwner = owner: pcgPwAllow = p - 4294967296&&
    IF LEN(owner) = 0 THEN pcgPwOwner = user
END SUB

' The encryption dictionary (security handler revision 6), after making the key of the file. The
' key and the salts are random, as ISO 32000-2 wants them: the salts can be read by anyone, and
' the key is in the file only encrypted with the slow hash of each password.
FUNCTION pcEncryptDict$
    DIM u AS STRING, o AS STRING, uk AS STRING, ok AS STRING, ue AS STRING, oe AS STRING, salt AS STRING, p AS STRING, i AS LONG, v AS LONG, zero AS STRING
    zero = STRING$(16, 0)
    salt = RandomBytes(32)
    u = pcPwHash(pcgPwUser, LEFT$(salt, 8), "") + LEFT$(salt, 16)
    uk = pcPwHash(pcgPwUser, MID$(salt, 9, 8), "")
    o = pcPwHash(pcgPwOwner, MID$(salt, 17, 8), u) + MID$(salt, 17, 16)
    ok = pcPwHash(pcgPwOwner, MID$(salt, 25, 8), u)
    pcgKey = RandomBytes(32)
    pcAesKey uk: ue = pcAesCbc(pcgKey, zero)
    pcAesKey ok: oe = pcAesCbc(pcgKey, zero)
    v = pcgPwAllow
    FOR i = 0 TO 3: p = p + CHR$(_SHR(v, 8 * i) AND 255): NEXT
    pcAesKey pcgKey
    p = pcAesCbc(p + STRING$(4, 255) + "Tadb" + RandomBytes(4), zero)
    pcEncryptDict$ = "<< /Filter /Standard /V 5 /R 6 /Length 256 /CF << /StdCF << /Type /CryptFilter /CFM /AESV3 /AuthEvent /DocOpen /Length 32 >> >> /StmF /StdCF /StrF /StdCF /P " + pcI(pcgPwAllow) + " /U <" + pcHexOf(u) + "> /UE <" + pcHexOf(ue) + "> /O <" + pcHexOf(o) + "> /OE <" + pcHexOf(oe) + "> /Perms <" + pcHexOf(p) + "> >>"
END FUNCTION

FUNCTION pcHexOf$ (s AS STRING)
    DIM i AS LONG, r AS STRING
    r = SPACE$(LEN(s) * 2)
    FOR i = 1 TO LEN(s): MID$(r, i * 2 - 1, 2) = MID$(pcgHex2, ASC(s, i) * 2 + 1, 2): NEXT
    pcHexOf$ = r
END FUNCTION

' The bytes of a string or stream, encrypted: a random block, then the data filled
' up to whole blocks. (The key is in pcAesKey since pcEncryptDict.)
FUNCTION pcSeal$ (s AS STRING)
    DIM iv AS STRING, pad AS LONG
    iv = RandomBytes(16)
    pad = 16 - LEN(s) MOD 16
    pcSeal$ = iv + pcAesCbc(s + STRING$(pad, pad), iv)
END FUNCTION

' The body of an object with every string in it encrypted.
FUNCTION pcSealStrings$ (body AS STRING)
    DIM i AS LONG, c AS LONG, r AS STRING, t AS STRING, st AS LONG
    i = 1: st = 1
    DO WHILE i <= LEN(body)
        c = ASC(body, i)
        IF c = 60 AND MID$(body, i + 1, 1) = "<" THEN
            i = i + 2
        ELSEIF c = 60 THEN
            r = r + MID$(body, st, i - st): t = "": i = i + 1
            DO WHILE ASC(body, i) <> 62: t = t + CHR$(VAL("&H" + MID$(body, i, 2))): i = i + 2: LOOP
            r = r + "<" + pcHexOf(pcSeal(t)) + ">": i = i + 1: st = i
        ELSEIF c = 40 THEN
            r = r + MID$(body, st, i - st): t = "": i = i + 1
            DO
                c = ASC(body, i)
                IF c = 41 THEN EXIT DO
                IF c = 92 THEN i = i + 1
                t = t + MID$(body, i, 1): i = i + 1
            LOOP
            r = r + "<" + pcHexOf(pcSeal(t)) + ">": i = i + 1: st = i
        ELSE
            i = i + 1
        END IF
    LOOP
    pcSealStrings$ = r + MID$(body, st)
END FUNCTION

' The hash of a password with a salt (revision 6 of the standard security handler).
FUNCTION pcPwHash$ (pw AS STRING, salt AS STRING, more AS STRING)
    DIM k AS STRING, k1 AS STRING, e AS STRING, n AS LONG, i AS LONG, m AS LONG
    k = pcSha2(pw + salt + more, 256)
    DO
        n = n + 1
        k1 = pw + k + more
        e = ""
        FOR i = 1 TO 64: e = e + k1: NEXT
        pcAesKey LEFT$(k, 16)
        e = pcAesCbc(e, MID$(k, 17, 16))
        m = 0
        FOR i = 1 TO 16: m = m + ASC(e, i): NEXT
        SELECT CASE m MOD 3
            CASE 0: k = pcSha2(e, 256)
            CASE 1: k = pcSha2(e, 384)
            CASE 2: k = pcSha2(e, 512)
        END SELECT
        IF n >= 64 THEN IF ASC(e, LEN(e)) <= n - 32 THEN EXIT DO
    LOOP
    pcPwHash$ = LEFT$(k, 32)
END FUNCTION

' SHA-256, SHA-384 or SHA-512 of s, as bytes. The library hash has no SHA-384: that is made here.
FUNCTION pcSha2$ (s AS STRING, bits AS LONG)
    SELECT CASE bits
        CASE 256: pcSha2$ = Hex_Decode(Hash_Sha256(s))
        CASE 512: pcSha2$ = Hex_Decode(Hash_Sha512(s))
        CASE ELSE: pcSha2$ = pcSha384(s)
    END SELECT
END FUNCTION

FUNCTION pcHex64~&& (s AS STRING, k AS LONG)
    DIM a AS _UNSIGNED _INTEGER64, b AS _UNSIGNED _INTEGER64
    a = VAL("&H" + MID$(s, k * 16 + 1, 8)) AND 4294967295&&: b = VAL("&H" + MID$(s, k * 16 + 9, 8)) AND 4294967295&&
    pcHex64~&& = _SHL(a, 32) OR b
END FUNCTION

SUB pcShaSetup
    DIM s AS STRING, i AS LONG
    IF pcgShaReady THEN EXIT SUB
    pcgShaReady = -1
    s = s + "428A2F98D728AE227137449123EF65CDB5C0FBCFEC4D3B2FE9B5DBA58189DBBC3956C25BF348B53859F111F1B605D019923F82A4AF194F9B"
    s = s + "AB1C5ED5DA6D8118D807AA98A303024212835B0145706FBE243185BE4EE4B28C550C7DC3D5FFB4E272BE5D74F27B896F80DEB1FE3B1696B1"
    s = s + "9BDC06A725C71235C19BF174CF692694E49B69C19EF14AD2EFBE4786384F25E30FC19DC68B8CD5B5240CA1CC77AC9C652DE92C6F592B0275"
    s = s + "4A7484AA6EA6E4835CB0A9DCBD41FBD476F988DA831153B5983E5152EE66DFABA831C66D2DB43210B00327C898FB213FBF597FC7BEEF0EE4"
    s = s + "C6E00BF33DA88FC2D5A79147930AA72506CA6351E003826F142929670A0E6E7027B70A8546D22FFC2E1B21385C26C9264D2C6DFC5AC42AED"
    s = s + "53380D139D95B3DF650A73548BAF63DE766A0ABB3C77B2A881C2C92E47EDAEE692722C851482353BA2BFE8A14CF10364A81A664BBC423001"
    s = s + "C24B8B70D0F89791C76C51A30654BE30D192E819D6EF5218D69906245565A910F40E35855771202A106AA07032BBD1B819A4C116B8D2D0C8"
    s = s + "1E376C085141AB532748774CDF8EEB9934B0BCB5E19B48A8391C0CB3C5C95A634ED8AA4AE3418ACB5B9CCA4F7763E373682E6FF3D6B2B8A3"
    s = s + "748F82EE5DEFB2FC78A5636F43172F6084C87814A1F0AB728CC702081A6439EC90BEFFFA23631E28A4506CEBDE82BDE9BEF9A3F7B2C67915"
    s = s + "C67178F2E372532BCA273ECEEA26619CD186B8C721C0C207EADA7DD6CDE0EB1EF57D4F7FEE6ED17806F067AA72176FBA0A637DC5A2C898A6"
    s = s + "113F9804BEF90DAE1B710B35131C471B28DB77F523047D8432CAAB7B40C724933C9EBE0A15C9BEBC431D67C49C100D4C4CC5D4BECB3E42B6"
    s = s + "597F299CFC657E2A5FCB6FAB3AD6FAEC6C44198C4A475817"
    FOR i = 0 TO 79: pcgShaK(i) = pcHex64(s, i): NEXT
END SUB

' SHA-384 (FIPS 180-4). Here and in AES the shifts are divisions and products by powers of 2: _SHR
' and _SHL take many times longer in a loop.
FUNCTION pcSha384$ (dat AS STRING)
    DIM m AS STRING, n AS LONG
    DIM w(0 TO 79) AS _UNSIGNED _INTEGER64, h(0 TO 7) AS _UNSIGNED _INTEGER64, i AS LONG, p AS LONG, r AS STRING, s AS STRING, j AS LONG
    DIM a AS _UNSIGNED _INTEGER64, b AS _UNSIGNED _INTEGER64, c AS _UNSIGNED _INTEGER64, d AS _UNSIGNED _INTEGER64
    DIM e AS _UNSIGNED _INTEGER64, f AS _UNSIGNED _INTEGER64, g AS _UNSIGNED _INTEGER64, hh AS _UNSIGNED _INTEGER64
    DIM t1 AS _UNSIGNED _INTEGER64, t2 AS _UNSIGNED _INTEGER64, x AS _UNSIGNED _INTEGER64
    pcShaSetup
    n = LEN(dat)
    m = dat + CHR$(128) + STRING$((239 - n MOD 128) MOD 128 + 8, 0) + pcBE32(n \ 536870912) + pcBE32((n * 8&&) AND 4294967295&&)
    s = "CBBB9D5DC1059ED8629A292A367CD5079159015A3070DD17152FECD8F70E593967332667FFC00B318EB44A8768581511DB0C2E0D64F98FA747B5481DBEFA4FA4"
    FOR i = 0 TO 7: h(i) = pcHex64(s, i): NEXT
    FOR p = 1 TO LEN(m) STEP 128
        FOR i = 0 TO 15
            x = 0
            FOR j = 0 TO 7: x = x * 256 + ASC(m, p + i * 8 + j): NEXT
            w(i) = x
        NEXT
        FOR i = 16 TO 79
            x = w(i - 15): t1 = (x \ 2 OR x * 9223372036854775808~&&) XOR (x \ 256 OR x * 72057594037927936~&&) XOR (x \ 128)
            x = w(i - 2): t2 = (x \ 524288 OR x * 35184372088832~&&) XOR (x \ 2305843009213693952&& OR x * 8~&&) XOR (x \ 64)
            w(i) = w(i - 16) + t1 + w(i - 7) + t2
        NEXT
        a = h(0): b = h(1): c = h(2): d = h(3): e = h(4): f = h(5): g = h(6): hh = h(7)
        FOR i = 0 TO 79
            t1 = hh + ((e \ 16384 OR e * 1125899906842624~&&) XOR (e \ 262144 OR e * 70368744177664~&&) XOR (e \ 2199023255552&& OR e * 8388608~&&)) + (g XOR (e AND (f XOR g))) + pcgShaK(i) + w(i)
            t2 = ((a \ 268435456 OR a * 68719476736~&&) XOR (a \ 17179869184&& OR a * 1073741824~&&) XOR (a \ 549755813888&& OR a * 33554432~&&)) + ((a AND b) OR (c AND (a OR b)))
            hh = g: g = f: f = e: e = d + t1: d = c: c = b: b = a: a = t1 + t2
        NEXT
        h(0) = h(0) + a: h(1) = h(1) + b: h(2) = h(2) + c: h(3) = h(3) + d
        h(4) = h(4) + e: h(5) = h(5) + f: h(6) = h(6) + g: h(7) = h(7) + hh
    NEXT
    FOR i = 0 TO 5: r = r + pcBE32(h(i) \ 4294967296&&) + pcBE32(h(i) AND 4294967295&&): NEXT
    pcSha384$ = r
END FUNCTION

' AES (FIPS 197): the tables, made from the arithmetic they stand for.
SUB pcAesSetup
    DIM i AS LONG, x AS LONG, y AS LONG, s AS LONG, s2 AS LONG, t AS _UNSIGNED LONG
    DIM ex(0 TO 255) AS LONG, lg(0 TO 255) AS LONG
    IF pcgAesReady THEN EXIT SUB
    pcgAesReady = -1
    ' powers of 3, and which power every number is
    x = 1
    FOR i = 0 TO 254
        ex(i) = x: lg(x) = i
        y = x * 2: IF y > 255 THEN y = y XOR &H11B
        x = x XOR y
    NEXT
    FOR i = 0 TO 255
        IF i = 0 THEN x = 0 ELSE x = ex((255 - lg(i)) MOD 255)
        s = x XOR (x * 2) XOR (x * 4) XOR (x * 8) XOR (x * 16)
        s = ((s AND 255) XOR _SHR(s, 8)) XOR &H63
        pcgSbox(i) = s
        s2 = s * 2: IF s2 > 255 THEN s2 = s2 XOR &H11B
        t = _SHL(s2, 24) OR _SHL(s, 16) OR _SHL(s, 8) OR (s2 XOR s)
        FOR x = 0 TO 3
            pcgAesT(x * 256 + i) = t
            t = _SHR(t, 8) OR _SHL(t, 24)
        NEXT
    NEXT
END SUB

' Makes the round keys of a key of 16 or 32 bytes.
SUB pcAesKey (k AS STRING)
    DIM n AS LONG, i AS LONG, t AS _UNSIGNED LONG, rc AS LONG
    pcAesSetup
    n = LEN(k) \ 4: pcgAesR = n + 6
    FOR i = 0 TO n - 1
        pcgAesK(i) = pcWordAt(k, i * 4 + 1)
    NEXT
    rc = 1
    FOR i = n TO 4 * pcgAesR + 3
        t = pcgAesK(i - 1)
        IF i MOD n = 0 THEN
            t = _SHL(t, 8) OR _SHR(t, 24)
            t = pcAesSub(t) XOR _SHL(rc, 24)
            rc = rc * 2: IF rc > 255 THEN rc = rc XOR &H11B
        ELSEIF n > 6 AND i MOD n = 4 THEN
            t = pcAesSub(t)
        END IF
        pcgAesK(i) = pcgAesK(i - n) XOR t
    NEXT
END SUB

FUNCTION pcAesSub~& (t AS _UNSIGNED LONG)
    pcAesSub~& = _SHL(pcgSbox(_SHR(t, 24)), 24) OR _SHL(pcgSbox(_SHR(t, 16) AND 255), 16) OR _SHL(pcgSbox(_SHR(t, 8) AND 255), 8) OR pcgSbox(t AND 255)
END FUNCTION

' The 4 bytes of s from place p on as a number.
FUNCTION pcWordAt&& (s AS STRING, p AS LONG)
    pcWordAt&& = ASC(s, p) * 16777216&& + ASC(s, p + 1) * 65536 + ASC(s, p + 2) * 256& + ASC(s, p + 3)
END FUNCTION

' Encrypts whole blocks of 16 bytes with the key of pcAesKey, each one mixed with the one
' before it (CBC); iv is before the first.
FUNCTION pcAesCbc$ (s AS STRING, iv AS STRING)
    DIM p AS LONG, r AS LONG, k AS LONG, ob AS STRING, part AS STRING, o AS LONG
    ' (numbers of 32 bits, in wider ones: no sign is in the way)
    DIM a AS _INTEGER64, b AS _INTEGER64, c AS _INTEGER64, d AS _INTEGER64
    DIM e AS _INTEGER64, f AS _INTEGER64, g AS _INTEGER64, h AS _INTEGER64
    ' (setting a byte of a long string takes long: it is made in parts)
    ob = SPACE$(LEN(s)): part = SPACE$(1024): o = 1
    a = pcWordAt(iv, 1)
    b = pcWordAt(iv, 5)
    c = pcWordAt(iv, 9)
    d = pcWordAt(iv, 13)
    FOR p = 1 TO LEN(s) - 15 STEP 16
        a = a XOR pcgAesK(0) XOR (ASC(s, p) * 16777216&& + ASC(s, p + 1) * 65536 + ASC(s, p + 2) * 256& + ASC(s, p + 3))
        b = b XOR pcgAesK(1) XOR (ASC(s, p + 4) * 16777216&& + ASC(s, p + 5) * 65536 + ASC(s, p + 6) * 256& + ASC(s, p + 7))
        c = c XOR pcgAesK(2) XOR (ASC(s, p + 8) * 16777216&& + ASC(s, p + 9) * 65536 + ASC(s, p + 10) * 256& + ASC(s, p + 11))
        d = d XOR pcgAesK(3) XOR (ASC(s, p + 12) * 16777216&& + ASC(s, p + 13) * 65536 + ASC(s, p + 14) * 256& + ASC(s, p + 15))
        k = 4
        FOR r = 2 TO pcgAesR
            e = pcgAesT(a \ 16777216) XOR pcgAesT(256 + ((b \ 65536) AND 255)) XOR pcgAesT(512 + ((c \ 256) AND 255)) XOR pcgAesT(768 + (d AND 255)) XOR pcgAesK(k)
            f = pcgAesT(b \ 16777216) XOR pcgAesT(256 + ((c \ 65536) AND 255)) XOR pcgAesT(512 + ((d \ 256) AND 255)) XOR pcgAesT(768 + (a AND 255)) XOR pcgAesK(k + 1)
            g = pcgAesT(c \ 16777216) XOR pcgAesT(256 + ((d \ 65536) AND 255)) XOR pcgAesT(512 + ((a \ 256) AND 255)) XOR pcgAesT(768 + (b AND 255)) XOR pcgAesK(k + 2)
            h = pcgAesT(d \ 16777216) XOR pcgAesT(256 + ((a \ 65536) AND 255)) XOR pcgAesT(512 + ((b \ 256) AND 255)) XOR pcgAesT(768 + (c AND 255)) XOR pcgAesK(k + 3)
            a = e: b = f: c = g: d = h: k = k + 4
        NEXT
        e = pcgAesK(k) XOR (pcgSbox(a \ 16777216) * 16777216&& + pcgSbox((b \ 65536) AND 255) * 65536 + pcgSbox((c \ 256) AND 255) * 256& + pcgSbox(d AND 255))
        f = pcgAesK(k + 1) XOR (pcgSbox(b \ 16777216) * 16777216&& + pcgSbox((c \ 65536) AND 255) * 65536 + pcgSbox((d \ 256) AND 255) * 256& + pcgSbox(a AND 255))
        g = pcgAesK(k + 2) XOR (pcgSbox(c \ 16777216) * 16777216&& + pcgSbox((d \ 65536) AND 255) * 65536 + pcgSbox((a \ 256) AND 255) * 256& + pcgSbox(b AND 255))
        h = pcgAesK(k + 3) XOR (pcgSbox(d \ 16777216) * 16777216&& + pcgSbox((a \ 65536) AND 255) * 65536 + pcgSbox((b \ 256) AND 255) * 256& + pcgSbox(c AND 255))
        a = e: b = f: c = g: d = h
        ASC(part, o) = e \ 16777216: ASC(part, o + 1) = (e \ 65536) AND 255: ASC(part, o + 2) = (e \ 256) AND 255: ASC(part, o + 3) = e AND 255
        ASC(part, o + 4) = f \ 16777216: ASC(part, o + 5) = (f \ 65536) AND 255: ASC(part, o + 6) = (f \ 256) AND 255: ASC(part, o + 7) = f AND 255
        ASC(part, o + 8) = g \ 16777216: ASC(part, o + 9) = (g \ 65536) AND 255: ASC(part, o + 10) = (g \ 256) AND 255: ASC(part, o + 11) = g AND 255
        ASC(part, o + 12) = h \ 16777216: ASC(part, o + 13) = (h \ 65536) AND 255: ASC(part, o + 14) = (h \ 256) AND 255: ASC(part, o + 15) = h AND 255
        o = o + 16
        IF o > 1024 THEN MID$(ob, p - 1008, 1024) = part: o = 1
    NEXT
    IF o > 1 THEN MID$(ob, LEN(s) - o + 2, o - 1) = LEFT$(part, o - 1)
    pcAesCbc$ = ob
END FUNCTION
