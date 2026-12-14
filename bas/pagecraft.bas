'===============================================================================
' pagecraft ('$IMPORT:'pagecraft')
'===============================================================================
' PDF documents written from BASIC, as plain statements:
'
'   '$IMPORT:'pagecraft'
'   PdfNew
'   PdfPage
'   PdfFont "Helvetica-Bold", 20
'   PdfPrint "Hello"
'   PdfFont "Helvetica", 11
'   PdfPrint "A paragraph that wraps at the margins by itself."
'   PdfSave "hello.pdf"
'
' Pages (A4, A5, Letter, any size, portrait or landscape) with margins; text in
' the 14 standard PDF fonts or in a TrueType font embedded from a .ttf file
' (Thai and every other script, with the marks placed by the font's own GPOS
' table); word wrap, alignment, text boxes; lines, rectangles, rounded
' rectangles, circles, colours; PNG and JPEG pictures; tables whose header row
' comes back on every page; headers and footers with page X of Y; links;
' title and author. Content is compressed with a deflate written in BASIC.
'
' Positions are measured from the top-left corner of the page, in millimetres
' unless PdfUnit says otherwise. y is the top of a line of text.
'
' Names that start with pc are the module's own and may change.
'===============================================================================

' the document
DIM SHARED pcgReady AS LONG, pcgK AS DOUBLE, pcgUnit AS STRING
DIM SHARED pcgDefW AS DOUBLE, pcgDefH AS DOUBLE
DIM SHARED pcgML AS DOUBLE, pcgMT AS DOUBLE, pcgMR AS DOUBLE, pcgMB AS DOUBLE
DIM SHARED pcgCompress AS LONG, pcgDate AS STRING
DIM SHARED pcgInfo(1 TO 5) AS STRING

' pages: size in points, content, the page being written, the cursor (points from the top-left)
DIM SHARED pcgPages AS LONG, pcgPage AS LONG, pcgX AS DOUBLE, pcgY AS DOUBLE
REDIM SHARED pcgPW(0) AS DOUBLE, pcgPH(0) AS DOUBLE, pcgPC(0) AS STRING

' the state of the page's content (what was written last) and what the program asked for
DIM SHARED pcgEmFill AS STRING, pcgEmStroke AS STRING, pcgEmLW AS STRING, pcgEmDash AS STRING
DIM SHARED pcgTextCol AS STRING, pcgFillCol AS STRING, pcgLineCol AS STRING, pcgLW AS DOUBLE, pcgDash AS STRING
DIM SHARED pcgAlign AS LONG, pcgVAlign AS LONG, pcgLS AS DOUBLE, pcgOverflow AS STRING

' fonts: 1 to 14 are the standard ones, then the TrueType fonts the program loads
DIM SHARED pcgFN AS LONG, pcgFont AS LONG, pcgSize AS DOUBLE
REDIM SHARED pcgFKey(0) AS STRING, pcgFType(0) AS LONG, pcgFUsed(0) AS LONG, pcgFData(0) AS STRING
REDIM SHARED pcgFBase(0) AS LONG, pcgFFull(0) AS LONG, pcgFUpm(0) AS LONG, pcgFNumG(0) AS LONG
REDIM SHARED pcgFAsc(0) AS DOUBLE, pcgFDesc(0) AS DOUBLE, pcgFCap(0) AS DOUBLE, pcgFItalic(0) AS DOUBLE
REDIM SHARED pcgFFixed(0) AS LONG, pcgFBBox(0) AS STRING, pcgFSpace(0) AS DOUBLE
REDIM SHARED pcgFHmtx(0) AS LONG, pcgFNumHM(0) AS LONG, pcgFLoca(0) AS LONG, pcgFLocaFmt(0) AS LONG
REDIM SHARED pcgFGlyf(0) AS LONG, pcgFCmap(0) AS LONG, pcgFCmapFmt(0) AS LONG, pcgFCmapSym(0) AS LONG
REDIM SHARED pcgFGdef(0) AS LONG, pcgFMk(0) AS STRING, pcgFMap(0) AS STRING, pcgFPs(0) AS STRING
REDIM SHARED pcgFDir(0) AS STRING, pcgFMode(0) AS LONG, pcgFGs(0) AS STRING, pcgFGl(0) AS STRING, pcgFGm(0) AS STRING, pcgFGn(0) AS STRING, pcgFMac(0) AS LONG
DIM SHARED pcgStdW(1 TO 8, 32 TO 255) AS LONG
' where marks go, as found in GPOS: font, kind, mark, base -> result, dx, dy
DIM SHARED pcgAcK(0 TO 8191) AS _INTEGER64, pcgAcR(0 TO 8191) AS LONG, pcgAcX(0 TO 8191) AS DOUBLE
DIM SHARED pcgAcY(0 TO 8191) AS DOUBLE, pcgAcN AS LONG

' text shaped into glyphs: code point, its byte in the text, glyph, offset and advance (font units), mark
DIM SHARED pcgCN AS LONG
REDIM SHARED pcgCp(0) AS LONG, pcgCb(0) AS LONG, pcgGId(0) AS LONG, pcgGX(0) AS DOUBLE
REDIM SHARED pcgGY(0) AS DOUBLE, pcgGA(0) AS DOUBLE, pcgGM(0) AS LONG, pcgBrk(0) AS LONG

' text wrapped into lines
DIM SHARED pcgLineN AS LONG
REDIM SHARED pcgLine(0) AS STRING, pcgLineLast(0) AS LONG, pcgLineOff(0) AS LONG

' pictures
DIM SHARED pcgImN AS LONG
REDIM SHARED pcgImKey(0) AS STRING, pcgImW(0) AS LONG, pcgImH(0) AS LONG, pcgImDict(0) AS STRING
REDIM SHARED pcgImData(0) AS STRING, pcgImMask(0) AS STRING, pcgImMaskDict(0) AS STRING

' links
DIM SHARED pcgLkN AS LONG
REDIM SHARED pcgLkPage(0) AS LONG, pcgLkRect(0) AS STRING, pcgLkUrl(0) AS STRING

' header (1) and footer (2): left, center, right text, font, size, colour
DIM SHARED pcgHF(1 TO 6) AS STRING, pcgHFFont(1 TO 2) AS LONG, pcgHFSize(1 TO 2) AS DOUBLE
DIM SHARED pcgHFCol(1 TO 2) AS STRING, pcgHFOn(1 TO 2) AS LONG

' the table being written
DIM SHARED pcgTbN AS LONG, pcgTbW(1 TO 64) AS DOUBLE, pcgTbA(1 TO 64) AS LONG, pcgTbX AS DOUBLE
DIM SHARED pcgTbHead AS STRING, pcgTbHFont AS LONG, pcgTbHSize AS DOUBLE, pcgTbHCol AS STRING
DIM SHARED pcgTbHFill AS STRING, pcgTbBorder AS LONG, pcgTbPad AS DOUBLE, pcgTbStripe AS STRING
DIM SHARED pcgTbRow AS LONG, pcgTbOn AS LONG
REDIM SHARED pcgTbCell(0) AS STRING

' deflate and inflate
DIM SHARED pcgZReady AS LONG
DIM SHARED pcgLBase(0 TO 28) AS LONG, pcgLExt(0 TO 28) AS LONG, pcgDBase(0 TO 29) AS LONG, pcgDExt(0 TO 29) AS LONG
DIM SHARED pcgFixC(0 TO 287) AS LONG, pcgFixL(0 TO 287) AS LONG, pcgDRev(0 TO 29) AS LONG, pcgLenCode(0 TO 258) AS LONG
DIM SHARED pcgZ AS STRING, pcgZN AS LONG, pcgBB AS LONG, pcgBN AS LONG
DIM SHARED pcgIn AS STRING, pcgIP AS LONG, pcgIB AS LONG, pcgIC AS LONG, pcgIErr AS LONG, pcgIOver AS LONG
DIM SHARED pcgO AS STRING, pcgON AS LONG
DIM SHARED pcgLitT(0 TO 32767) AS LONG, pcgDistT(0 TO 32767) AS LONG
DIM SHARED pcgHead(0 TO 32767) AS LONG, pcgPrev(0 TO 32767) AS LONG

' the file being written
DIM SHARED pcgOut AS STRING
REDIM SHARED pcgObjOff(0) AS LONG

'-------------------------------------------------------------------------------
' The document
'-------------------------------------------------------------------------------

' Starts a new document; the one before it is forgotten. size: the size of the
' pages, as for PdfPageSize ("A4" when left out).
SUB PdfNew (OPTIONAL size AS STRING = "A4")
    DIM i AS LONG
    pcgReady = -1
    pcgUnit = "mm": pcgK = 72 / 25.4
    pcSizeOf size, pcgDefW, pcgDefH
    pcgML = 15 * pcgK: pcgMT = 15 * pcgK: pcgMR = 15 * pcgK: pcgMB = 15 * pcgK
    pcgCompress = -1: pcgDate = ""
    FOR i = 1 TO 5: pcgInfo(i) = "": NEXT
    pcgInfo(5) = "pagecraft"
    pcgPages = 0: pcgPage = 0: pcgX = pcgML: pcgY = pcgMT
    REDIM pcgPW(0) AS DOUBLE, pcgPH(0) AS DOUBLE, pcgPC(0) AS STRING
    pcgTextCol = "0 0 0": pcgFillCol = "0 0 0": pcgLineCol = "0 0 0": pcgLW = 0.57: pcgDash = ""
    pcgAlign = 0: pcgVAlign = 0: pcgLS = 1.25: pcgOverflow = ""
    pcStdFonts
    pcgFont = 1: pcgSize = 11
    pcAttachClear
    pcgImN = 0: REDIM pcgImKey(0) AS STRING, pcgImW(0) AS LONG, pcgImH(0) AS LONG, pcgImDict(0) AS STRING
    REDIM pcgImData(0) AS STRING, pcgImMask(0) AS STRING, pcgImMaskDict(0) AS STRING
    pcgLkN = 0: REDIM pcgLkPage(0) AS LONG, pcgLkRect(0) AS STRING, pcgLkUrl(0) AS STRING
    FOR i = 1 TO 6: pcgHF(i) = "": NEXT
    pcgHFOn(1) = 0: pcgHFOn(2) = 0
    pcgTbOn = 0: pcgTbBorder = 1: pcgTbPad = 1.5 * pcgK: pcgTbHFill = "0.9 0.9 0.9": pcgTbStripe = ""
END SUB

' The size of the pages added from now on: "A4" (the default), "A3", "A5",
' "Letter", "Legal", or "W x H" in the units of PdfUnit, such as "100x150".
' Add " landscape" for the long side across: "A4 landscape".
SUB PdfPageSize (size AS STRING)
    pcNeed
    pcSizeOf size, pcgDefW, pcgDefH
END SUB

' The unit of every position and size from now on: "mm" (the default), "cm",
' "in" or "pt" (1/72 inch). Font sizes are always in points.
SUB PdfUnit (unit AS STRING)
    pcNeed
    SELECT CASE LCASE$(LTRIM$(RTRIM$(unit)))
        CASE "mm": pcgK = 72 / 25.4
        CASE "cm": pcgK = 72 / 2.54
        CASE "in", "inch": pcgK = 72
        CASE "pt", "point": pcgK = 1
        CASE ELSE: pcFail "PdfUnit: not a unit: " + unit
    END SELECT
    pcgUnit = LCASE$(LTRIM$(RTRIM$(unit)))
END SUB

' The margins of the pages: text wraps between left and right, and a new page
' begins before the bottom one. 15 mm each by default.
SUB PdfMargins (leftM AS DOUBLE, topM AS DOUBLE, rightM AS DOUBLE, bottomM AS DOUBLE)
    pcNeed
    pcgML = leftM * pcgK: pcgMT = topM * pcgK: pcgMR = rightM * pcgK: pcgMB = bottomM * pcgK
END SUB

' Adds a page and goes to its top-left margin. size: as for PdfPageSize, for
' this page only ("" or left out: the size of PdfPageSize).
SUB PdfPage (OPTIONAL size AS STRING = "")
    DIM w AS DOUBLE, h AS DOUBLE
    pcNeed
    IF LEN(LTRIM$(size)) THEN pcSizeOf size, w, h ELSE w = pcgDefW: h = pcgDefH
    pcgPages = pcgPages + 1
    REDIM _PRESERVE pcgPW(pcgPages) AS DOUBLE, pcgPH(pcgPages) AS DOUBLE, pcgPC(pcgPages) AS STRING
    pcgPW(pcgPages) = w: pcgPH(pcgPages) = h: pcgPC(pcgPages) = ""
    pcgPage = pcgPages
    pcEmitReset
    pcgX = pcgML: pcgY = pcgMT
END SUB

' Goes back to page n (1 to PdfPageCount) to add to it; PdfPage still adds a page at the end.
SUB PdfSetPage (n AS LONG)
    pcNeed
    IF n < 1 OR n > pcgPages THEN pcFail "PdfSetPage: there is no page" + STR$(n)
    pcgPage = n
    pcEmitReset
END SUB

' How many pages the document has.
FUNCTION PdfPageCount&
    PdfPageCount& = pcgPages
END FUNCTION

' The number of the page being written (0 before the first page).
FUNCTION PdfPageNumber&
    PdfPageNumber& = pcgPage
END FUNCTION

' The width of the page being written (of the next page before the first one).
FUNCTION PdfPageWidth#
    pcNeed
    IF pcgPage THEN PdfPageWidth# = pcgPW(pcgPage) / pcgK ELSE PdfPageWidth# = pcgDefW / pcgK
END FUNCTION

' The height of the page being written (of the next page before the first one).
FUNCTION PdfPageHeight#
    pcNeed
    IF pcgPage THEN PdfPageHeight# = pcgPH(pcgPage) / pcgK ELSE PdfPageHeight# = pcgDefH / pcgK
END FUNCTION

' The title, author, subject and keywords a PDF reader shows in the
' document's properties. UTF-8.
SUB PdfTitle (t AS STRING)
    pcNeed: pcgInfo(1) = t
END SUB

SUB PdfAuthor (t AS STRING)
    pcNeed: pcgInfo(2) = t
END SUB

SUB PdfSubject (t AS STRING)
    pcNeed: pcgInfo(3) = t
END SUB

SUB PdfKeywords (t AS STRING)
    pcNeed: pcgInfo(4) = t
END SUB

' The program that made the document ("pagecraft" by default).
SUB PdfCreator (t AS STRING)
    pcNeed: pcgInfo(5) = t
END SUB

' The creation date written in the document: "2026-12-14 09:30:00" or
' "2026-12-14". "" (the default) is the time of PdfSave. A fixed date makes the
' same program write the same bytes every time.
SUB PdfDate (when AS STRING)
    DIM d AS STRING, i AS LONG, c AS STRING
    pcNeed
    d = ""
    FOR i = 1 TO LEN(when)
        c = MID$(when, i, 1)
        IF c >= "0" AND c <= "9" THEN d = d + c
    NEXT
    IF LEN(when) > 0 AND LEN(d) <> 8 AND LEN(d) <> 12 AND LEN(d) <> 14 THEN pcFail "PdfDate: not a date: " + when
    pcgDate = LEFT$(d + "000000", 14)
    IF LEN(when) = 0 THEN pcgDate = ""
END SUB

' -1 (the default) compresses the pages, fonts and pictures; 0 writes them as
' they are, which is larger but can be read in a text editor.
SUB PdfCompress (onOff AS LONG)
    pcNeed: pcgCompress = onOff
END SUB

'-------------------------------------------------------------------------------
' Module helpers: setup, numbers, bytes
'-------------------------------------------------------------------------------

SUB pcNeed
    IF NOT pcgReady THEN PdfNew
END SUB

SUB pcNeedPage
    pcNeed
    IF pcgPage = 0 THEN PdfPage
END SUB

SUB pcFail (msg AS STRING)
    PRINT "pagecraft: " + msg
    SYSTEM 1
END SUB

' The size of a page in points: "A4", "letter landscape", "100x150".
SUB pcSizeOf (size AS STRING, w AS DOUBLE, h AS DOUBLE)
    DIM s AS STRING, land AS LONG, p AS LONG, t AS DOUBLE, mm AS DOUBLE
    mm = 72 / 25.4
    s = LCASE$(LTRIM$(RTRIM$(size)))
    p = INSTR(s, "landscape")
    IF p THEN land = -1: s = RTRIM$(LEFT$(s, p - 1))
    p = INSTR(s, "portrait")
    IF p THEN s = RTRIM$(LEFT$(s, p - 1))
    SELECT CASE s
        CASE "a3": w = 297 * mm: h = 420 * mm
        CASE "a4", "": w = 210 * mm: h = 297 * mm
        CASE "a5": w = 148 * mm: h = 210 * mm
        CASE "a6": w = 105 * mm: h = 148 * mm
        CASE "b5": w = 176 * mm: h = 250 * mm
        CASE "letter": w = 612: h = 792
        CASE "legal": w = 612: h = 1008
        CASE ELSE
            p = INSTR(s, "x")
            IF p = 0 THEN p = INSTR(s, "*")
            IF p = 0 THEN pcFail "not a page size: " + size
            w = VAL(LEFT$(s, p - 1)) * pcgK: h = VAL(MID$(s, p + 1)) * pcgK
            IF w <= 0 OR h <= 0 THEN pcFail "not a page size: " + size
    END SELECT
    IF land AND h > w THEN t = w: w = h: h = t
END SUB

' A number as PDF writes it: at most 3 decimals, no exponent.
FUNCTION pcN$ (v AS DOUBLE)
    DIM r AS _INTEGER64, ip AS _INTEGER64, fp AS LONG, s AS STRING, f AS STRING
    IF v >= 0 THEN r = INT(v * 1000 + 0.5) ELSE r = -INT(-v * 1000 + 0.5)
    IF r = 0 THEN pcN$ = "0": EXIT FUNCTION
    s = ""
    IF r < 0 THEN s = "-": r = -r
    ip = r \ 1000: fp = r MOD 1000
    s = s + LTRIM$(STR$(ip))
    IF fp THEN
        f = RIGHT$("00" + LTRIM$(STR$(fp)), 3)
        DO WHILE RIGHT$(f, 1) = "0": f = LEFT$(f, LEN(f) - 1): LOOP
        s = s + "." + f
    END IF
    pcN$ = s
END FUNCTION

' A whole number without the space STR$ puts in front.
FUNCTION pcI$ (v AS _INTEGER64)
    pcI$ = LTRIM$(STR$(v))
END FUNCTION

' r g b (0 to 255) as a PDF colour "r g b" (0 to 1).
FUNCTION pcCol$ (r AS DOUBLE, g AS DOUBLE, b AS DOUBLE)
    pcCol$ = pcN$(pcClamp(r) / 255) + " " + pcN$(pcClamp(g) / 255) + " " + pcN$(pcClamp(b) / 255)
END FUNCTION

FUNCTION pcClamp# (v AS DOUBLE)
    IF v < 0 THEN pcClamp# = 0 ELSE IF v > 255 THEN pcClamp# = 255 ELSE pcClamp# = v
END FUNCTION

' Big-endian numbers in a string (off counts from 0, as in font tables).
FUNCTION pcU8& (s AS STRING, ofs AS LONG)
    IF ofs < 0 OR ofs >= LEN(s) THEN pcU8& = 0 ELSE pcU8& = ASC(s, ofs + 1)
END FUNCTION

FUNCTION pcU16& (s AS STRING, ofs AS LONG)
    IF ofs < 0 OR ofs + 2 > LEN(s) THEN pcU16& = 0: EXIT FUNCTION
    pcU16& = ASC(s, ofs + 1) * 256& + ASC(s, ofs + 2)
END FUNCTION

FUNCTION pcS16& (s AS STRING, ofs AS LONG)
    DIM v AS LONG
    v = pcU16(s, ofs)
    IF v >= 32768 THEN v = v - 65536
    pcS16& = v
END FUNCTION

FUNCTION pcU32& (s AS STRING, ofs AS LONG)
    DIM v AS _INTEGER64
    IF ofs < 0 OR ofs + 4 > LEN(s) THEN pcU32& = 0: EXIT FUNCTION
    v = ASC(s, ofs + 1) * 16777216 + ASC(s, ofs + 2) * 65536 + ASC(s, ofs + 3) * 256 + ASC(s, ofs + 4)
    IF v > 2147483647 THEN v = 2147483647
    pcU32& = v
END FUNCTION

FUNCTION pcBE16$ (v AS LONG)
    pcBE16$ = CHR$(_SHR(v, 8) AND 255) + CHR$(v AND 255)
END FUNCTION

FUNCTION pcBE32$ (v AS _INTEGER64)
    pcBE32$ = CHR$(_SHR(v, 24) AND 255) + CHR$(_SHR(v, 16) AND 255) + CHR$(_SHR(v, 8) AND 255) + CHR$(v AND 255)
END FUNCTION

' 4 hex digits.
FUNCTION pcHex4$ (v AS LONG)
    pcHex4$ = RIGHT$("000" + HEX$(v), 4)
END FUNCTION

' Reads a whole file ("" when there is no such file).
FUNCTION pcReadFile$ (fpath AS STRING)
    DIM f AS LONG, s AS STRING
    IF NOT _FILEEXISTS(fpath) THEN pcReadFile$ = "": EXIT FUNCTION
    f = FREEFILE
    OPEN fpath FOR BINARY AS #f
    s = SPACE$(LOF(f))
    IF LEN(s) THEN GET #f, , s
    CLOSE #f
    pcReadFile$ = s
END FUNCTION

' The next code point of UTF-8 text at byte p, and the byte after it. A byte that
' is not UTF-8 is taken as itself (Latin-1).
FUNCTION pcUtf8& (s AS STRING, p AS LONG, nxt AS LONG)
    DIM c AS LONG, n AS LONG, k AS LONG, v AS LONG, b AS LONG
    c = ASC(s, p)
    IF c < &H80 THEN pcUtf8& = c: nxt = p + 1: EXIT FUNCTION
    IF c >= &HF0 AND c < &HF8 THEN
        n = 3: v = c AND 7
    ELSEIF c >= &HE0 THEN
        n = 2: v = c AND 15
    ELSEIF c >= &HC2 AND c < &HE0 THEN
        n = 1: v = c AND 31
    ELSE
        pcUtf8& = c: nxt = p + 1: EXIT FUNCTION
    END IF
    IF c >= &HF8 OR p + n > LEN(s) THEN pcUtf8& = c: nxt = p + 1: EXIT FUNCTION
    FOR k = 1 TO n
        b = ASC(s, p + k)
        IF (b AND &HC0) <> &H80 THEN pcUtf8& = c: nxt = p + 1: EXIT FUNCTION
        v = v * 64 + (b AND 63)
    NEXT
    pcUtf8& = v: nxt = p + n + 1
END FUNCTION

' A code point as UTF-16BE hex (for ToUnicode and text strings).
FUNCTION pcUtf16Hex$ (cp AS LONG)
    DIM v AS LONG
    IF cp < &H10000 THEN pcUtf16Hex$ = pcHex4(cp): EXIT FUNCTION
    v = cp - &H10000
    pcUtf16Hex$ = pcHex4(&HD800& + _SHR(v, 10)) + pcHex4(&HDC00& + (v AND 1023))
END FUNCTION

' A text string for the document information: plain when it is ASCII, else UTF-16BE.
FUNCTION pcTextString$ (s AS STRING)
    DIM i AS LONG, nx AS LONG, cp AS LONG, ascii AS LONG, h AS STRING
    ascii = -1
    FOR i = 1 TO LEN(s)
        IF ASC(s, i) >= 128 OR ASC(s, i) < 32 THEN ascii = 0: EXIT FOR
    NEXT
    IF ascii THEN pcTextString$ = "(" + pcEsc(s) + ")": EXIT FUNCTION
    h = "<FEFF": i = 1
    DO WHILE i <= LEN(s)
        cp = pcUtf8(s, i, nx): h = h + pcUtf16Hex(cp): i = nx
    LOOP
    pcTextString$ = h + ">"
END FUNCTION

' A PDF literal string: \ ( and ) escaped.
FUNCTION pcEsc$ (s AS STRING)
    DIM i AS LONG, c AS STRING, r AS STRING
    r = ""
    FOR i = 1 TO LEN(s)
        c = MID$(s, i, 1)
        IF c = "\" OR c = "(" OR c = ")" THEN r = r + "\"
        r = r + c
    NEXT
    pcEsc$ = r
END FUNCTION

' 32 hex digits made from the bytes of s (for the document ID and font tags).
FUNCTION pcHashHex$ (s AS STRING)
    DIM i AS LONG, k AS LONG, h AS _UNSIGNED LONG, r AS STRING
    r = ""
    FOR k = 1 TO 4
        h = 2166136261 XOR (k * 16777619)
        FOR i = 1 TO LEN(s)
            h = (h XOR ASC(s, i)) * 16777619
        NEXT
        h = h XOR LEN(s)
        r = r + RIGHT$("0000000" + HEX$(h), 8)
    NEXT
    pcHashHex$ = r
END FUNCTION

' The parts of text between sep (a list of "|"-separated cells, say).
FUNCTION pcSplit& (s AS STRING, sep AS STRING, parts() AS STRING)
    DIM n AS LONG, p AS LONG, q AS LONG
    n = 0: p = 1
    DO
        q = INSTR(p, s, sep)
        n = n + 1
        IF n > UBOUND(parts) THEN REDIM _PRESERVE parts(n + 16) AS STRING
        IF q = 0 THEN parts(n) = MID$(s, p): EXIT DO
        parts(n) = MID$(s, p, q - p): p = q + LEN(sep)
    LOOP
    pcSplit& = n
END FUNCTION

'-------------------------------------------------------------------------------
' Deflate (zlib streams, RFC 1950/1951): compression with fixed Huffman codes,
' decompression of every kind of block (for PNG pictures)
'-------------------------------------------------------------------------------

SUB pcZInit
    DIM i AS LONG, c AS LONG, ln AS LONG, k AS LONG, r AS LONG
    IF pcgZReady THEN EXIT SUB
    pcgZReady = -1
    pcList "3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258", pcgLBase()
    pcList "0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0", pcgLExt()
    pcList "1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577", pcgDBase()
    pcList "0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13", pcgDExt()
    FOR i = 0 TO 287
        IF i < 144 THEN
            c = &H30 + i: ln = 8
        ELSEIF i < 256 THEN
            c = &H190 + i - 144: ln = 9
        ELSEIF i < 280 THEN
            c = i - 256: ln = 7
        ELSE
            c = &HC0 + i - 280: ln = 8
        END IF
        pcgFixC(i) = pcRevBits(c, ln): pcgFixL(i) = ln
    NEXT
    FOR i = 0 TO 29: pcgDRev(i) = pcRevBits(i, 5): NEXT
    FOR i = 0 TO 28
        IF i < 28 THEN r = pcgLBase(i + 1) - 1 ELSE r = 258
        FOR k = pcgLBase(i) TO r: pcgLenCode(k) = i: NEXT
    NEXT
    pcgLenCode(258) = 28
END SUB

' Numbers separated by commas into a() from its first element on.
SUB pcList (s AS STRING, a() AS LONG)
    DIM i AS LONG, p AS LONG, q AS LONG
    i = LBOUND(a): p = 1
    DO
        q = INSTR(p, s, ",")
        IF q = 0 THEN a(i) = VAL(MID$(s, p)): EXIT DO
        a(i) = VAL(MID$(s, p, q - p)): p = q + 1: i = i + 1
    LOOP
END SUB

FUNCTION pcRevBits& (v AS LONG, n AS LONG)
    DIM r AS LONG, i AS LONG
    r = 0
    FOR i = 0 TO n - 1
        IF v AND _SHL(1, i) THEN r = r OR _SHL(1, n - 1 - i)
    NEXT
    pcRevBits& = r
END FUNCTION

SUB pcZByte (b AS LONG)
    pcgZN = pcgZN + 1
    IF pcgZN > LEN(pcgZ) THEN pcgZ = pcgZ + SPACE$(LEN(pcgZ) + 4096)
    ASC(pcgZ, pcgZN) = b
END SUB

' Writes n bits of v, the lowest first.
SUB pcZBits (v AS LONG, n AS LONG)
    pcgBB = pcgBB OR _SHL(v, pcgBN)
    pcgBN = pcgBN + n
    DO WHILE pcgBN >= 8
        pcZByte pcgBB AND 255
        pcgBB = _SHR(pcgBB, 8): pcgBN = pcgBN - 8
    LOOP
END SUB

' Adler-32 of s, as 4 big-endian bytes.
FUNCTION pcAdler$ (s AS STRING)
    DIM a AS LONG, b AS LONG, i AS LONG, n AS LONG
    a = 1: b = 0: n = 0
    FOR i = 1 TO LEN(s)
        a = a + ASC(s, i): b = b + a
        n = n + 1
        IF n = 4000 THEN a = a MOD 65521: b = b MOD 65521: n = 0
    NEXT
    a = a MOD 65521: b = b MOD 65521
    pcAdler$ = pcBE16(b) + pcBE16(a)
END FUNCTION

' s compressed as a zlib stream (what /FlateDecode reads).
FUNCTION pcDeflate$ (s AS STRING)
    DIM n AS LONG, i AS LONG, h AS LONG, cand AS LONG, chain AS LONG, best AS LONG, dist AS LONG
    DIM l AS LONG, maxL AS LONG, c AS LONG, k AS LONG, j AS LONG, lc AS LONG, nc AS LONG
    pcZInit
    n = LEN(s)
    pcgZ = SPACE$(n \ 2 + 1024): pcgZN = 0: pcgBB = 0: pcgBN = 0
    pcZByte &H78: pcZByte &H9C
    pcZBits 1, 1: pcZBits 1, 2
    FOR i = 0 TO 32767: pcgHead(i) = 0: NEXT
    i = 1
    DO WHILE i <= n
        best = 0
        IF i + 2 <= n THEN
            h = (ASC(s, i) * 1024 XOR ASC(s, i + 1) * 32 XOR ASC(s, i + 2)) AND 32767
            cand = pcgHead(h)
            pcgPrev(i AND 32767) = cand: pcgHead(h) = i
            maxL = n - i + 1
            IF maxL > 258 THEN maxL = 258
            chain = 0
            DO WHILE cand > 0 AND i - cand < 32768 AND chain < 64
                IF ASC(s, cand + best) = ASC(s, i + best) THEN
                    l = 0
                    DO WHILE l < maxL
                        IF ASC(s, cand + l) <> ASC(s, i + l) THEN EXIT DO
                        l = l + 1
                    LOOP
                    IF l > best THEN
                        best = l: dist = i - cand
                        IF l >= maxL THEN EXIT DO
                    END IF
                END IF
                nc = pcgPrev(cand AND 32767)
                IF nc >= cand THEN EXIT DO
                cand = nc: chain = chain + 1
            LOOP
        END IF
        IF best >= 3 THEN
            lc = pcgLenCode(best)
            pcZBits pcgFixC(257 + lc), pcgFixL(257 + lc)
            IF pcgLExt(lc) THEN pcZBits best - pcgLBase(lc), pcgLExt(lc)
            k = 29
            DO WHILE pcgDBase(k) > dist: k = k - 1: LOOP
            pcZBits pcgDRev(k), 5
            IF pcgDExt(k) THEN pcZBits dist - pcgDBase(k), pcgDExt(k)
            FOR j = i + 1 TO i + best - 1
                IF j + 2 <= n THEN
                    h = (ASC(s, j) * 1024 XOR ASC(s, j + 1) * 32 XOR ASC(s, j + 2)) AND 32767
                    pcgPrev(j AND 32767) = pcgHead(h): pcgHead(h) = j
                END IF
            NEXT
            i = i + best
        ELSE
            c = ASC(s, i)
            pcZBits pcgFixC(c), pcgFixL(c)
            i = i + 1
        END IF
    LOOP
    pcZBits pcgFixC(256), pcgFixL(256)
    IF pcgBN > 0 THEN pcZBits 0, 8 - pcgBN
    IF pcgZN > n + 5 * (n \ 65535 + 1) + 2 THEN
        ' data that does not compress: stored blocks
        pcgZ = CHR$(&H78) + CHR$(1): i = 1
        DO
            k = n - i + 1
            IF k > 65535 THEN k = 65535
            IF i + k > n THEN c = 1 ELSE c = 0
            pcgZ = pcgZ + CHR$(c) + CHR$(k AND 255) + CHR$(_SHR(k, 8)) + CHR$((NOT k) AND 255) + CHR$(_SHR(NOT k, 8) AND 255) + MID$(s, i, k)
            i = i + k
        LOOP WHILE i <= n
        pcgZN = LEN(pcgZ)
    END IF
    pcDeflate$ = LEFT$(pcgZ, pcgZN) + pcAdler(s)
    pcgZ = ""
END FUNCTION

' Fills the bit buffer of the reader to at least n bits (zeros past the end).
SUB pcIFill (n AS LONG)
    DIM b AS LONG
    DO WHILE pcgIC < n
        IF pcgIP <= LEN(pcgIn) THEN b = ASC(pcgIn, pcgIP) ELSE b = 0: pcgIOver = pcgIOver + 1
        pcgIP = pcgIP + 1
        pcgIB = pcgIB OR _SHL(b, pcgIC): pcgIC = pcgIC + 8
    LOOP
END SUB

FUNCTION pcIBits& (n AS LONG)
    IF n = 0 THEN pcIBits& = 0: EXIT FUNCTION
    pcIFill n
    pcIBits& = pcgIB AND (_SHL(1, n) - 1)
    pcgIB = _SHR(pcgIB, n): pcgIC = pcgIC - n
END FUNCTION

' Builds a decoding table (index: the next 15 bits; entry: symbol * 16 + length).
SUB pcIBuild (lens() AS LONG, count AS LONG, t() AS LONG)
    DIM blc(0 TO 15) AS LONG, nxt(0 TO 15) AS LONG, i AS LONG, c AS LONG, ln AS LONG, r AS LONG, k AS LONG
    FOR i = 0 TO 32767: t(i) = 0: NEXT
    FOR i = 0 TO count - 1: blc(lens(i)) = blc(lens(i)) + 1: NEXT
    blc(0) = 0: c = 0
    FOR i = 1 TO 15
        c = (c + blc(i - 1)) * 2: nxt(i) = c
    NEXT
    FOR i = 0 TO count - 1
        ln = lens(i)
        IF ln THEN
            r = pcRevBits(nxt(ln), ln): nxt(ln) = nxt(ln) + 1
            k = r
            DO WHILE k < 32768
                t(k) = i * 16 + ln
                k = k + _SHL(1, ln)
            LOOP
        END IF
    NEXT
END SUB

FUNCTION pcIDecode& (t() AS LONG)
    DIM e AS LONG, ln AS LONG
    pcIFill 15
    e = t(pcgIB AND 32767)
    ln = e AND 15
    IF ln = 0 THEN pcgIErr = 3: pcIDecode& = -1: EXIT FUNCTION
    pcgIB = _SHR(pcgIB, ln): pcgIC = pcgIC - ln
    pcIDecode& = _SHR(e, 4)
END FUNCTION

SUB pcIOut (b AS LONG)
    pcgON = pcgON + 1
    IF pcgON > LEN(pcgO) THEN pcgO = pcgO + SPACE$(LEN(pcgO) + 65536)
    ASC(pcgO, pcgON) = b
END SUB

' The bytes of a zlib stream (zlib = -1) or of a raw deflate stream (0). When
' the stream is broken the result is "" and pcgIErr is not 0.
FUNCTION pcInflate$ (s AS STRING, zlib AS LONG)
    DIM final AS LONG, btype AS LONG, i AS LONG, ln AS LONG, sym AS LONG, dist AS LONG, k AS LONG
    DIM hlit AS LONG, hdist AS LONG, hclen AS LONG, n AS LONG, prevL AS LONG, rep AS LONG
    DIM lens(0 TO 319) AS LONG, cl(0 TO 18) AS LONG, dl(0 TO 31) AS LONG, ord AS STRING
    pcZInit
    pcgIn = s: pcgIP = 1: pcgIB = 0: pcgIC = 0: pcgIErr = 0: pcgIOver = 0
    pcgO = SPACE$(LEN(s) * 4 + 65536): pcgON = 0
    IF zlib THEN
        IF LEN(s) < 2 THEN pcgIErr = 1 ELSE IF (ASC(s, 1) AND 15) <> 8 THEN pcgIErr = 1
        pcgIP = 3
    END IF
    ord = CHR$(16) + CHR$(17) + CHR$(18) + CHR$(0) + CHR$(8) + CHR$(7) + CHR$(9) + CHR$(6) + CHR$(10) + CHR$(5)
    ord = ord + CHR$(11) + CHR$(4) + CHR$(12) + CHR$(3) + CHR$(13) + CHR$(2) + CHR$(14) + CHR$(1) + CHR$(15)
    DO WHILE pcgIErr = 0
        final = pcIBits(1): btype = pcIBits(2)
        IF btype = 0 THEN
            pcgIB = 0: pcgIC = 0
            IF pcgIP + 3 > LEN(pcgIn) THEN pcgIErr = 2: EXIT DO
            ln = ASC(pcgIn, pcgIP) + 256& * ASC(pcgIn, pcgIP + 1)
            pcgIP = pcgIP + 4
            IF pcgIP + ln - 1 > LEN(pcgIn) THEN pcgIErr = 2: EXIT DO
            IF pcgON + ln > LEN(pcgO) THEN pcgO = pcgO + SPACE$(ln + LEN(pcgO))
            IF ln THEN MID$(pcgO, pcgON + 1, ln) = MID$(pcgIn, pcgIP, ln)
            pcgON = pcgON + ln: pcgIP = pcgIP + ln
        ELSEIF btype = 1 OR btype = 2 THEN
            IF btype = 1 THEN
                FOR i = 0 TO 287
                    IF i < 144 THEN
                        lens(i) = 8
                    ELSEIF i < 256 THEN
                        lens(i) = 9
                    ELSEIF i < 280 THEN
                        lens(i) = 7
                    ELSE
                        lens(i) = 8
                    END IF
                NEXT
                pcIBuild lens(), 288, pcgLitT()
                FOR i = 0 TO 29: dl(i) = 5: NEXT
                pcIBuild dl(), 30, pcgDistT()
            ELSE
                hlit = pcIBits(5) + 257: hdist = pcIBits(5) + 1: hclen = pcIBits(4) + 4
                FOR i = 0 TO 18: cl(i) = 0: NEXT
                FOR i = 1 TO hclen: cl(ASC(ord, i)) = pcIBits(3): NEXT
                pcIBuild cl(), 19, pcgDistT()
                n = 0: prevL = 0
                DO WHILE n < hlit + hdist AND pcgIErr = 0
                    sym = pcIDecode(pcgDistT())
                    IF sym < 0 THEN EXIT DO
                    IF sym < 16 THEN
                        lens(n) = sym: prevL = sym: n = n + 1
                    ELSE
                        IF sym = 16 THEN
                            rep = 3 + pcIBits(2): ln = prevL
                        ELSEIF sym = 17 THEN
                            rep = 3 + pcIBits(3): ln = 0
                        ELSE
                            rep = 11 + pcIBits(7): ln = 0
                        END IF
                        IF n + rep > hlit + hdist THEN pcgIErr = 3: EXIT DO
                        FOR k = 1 TO rep: lens(n) = ln: n = n + 1: NEXT
                    END IF
                LOOP
                IF pcgIErr THEN EXIT DO
                pcIBuild lens(), hlit, pcgLitT()
                FOR i = 0 TO 31: dl(i) = 0: NEXT
                FOR i = 0 TO hdist - 1: dl(i) = lens(hlit + i): NEXT
                pcIBuild dl(), 32, pcgDistT()
            END IF
            DO
                sym = pcIDecode(pcgLitT())
                IF sym < 0 THEN EXIT DO
                IF sym < 256 THEN
                    pcIOut sym
                ELSEIF sym = 256 THEN
                    EXIT DO
                ELSE
                    sym = sym - 257
                    IF sym > 28 THEN pcgIErr = 4: EXIT DO
                    ln = pcgLBase(sym) + pcIBits(pcgLExt(sym))
                    k = pcIDecode(pcgDistT())
                    IF k < 0 OR k > 29 THEN pcgIErr = 4: EXIT DO
                    dist = pcgDBase(k) + pcIBits(pcgDExt(k))
                    IF dist > pcgON THEN pcgIErr = 5: EXIT DO
                    IF pcgON + ln > LEN(pcgO) THEN pcgO = pcgO + SPACE$(LEN(pcgO) + ln)
                    FOR i = 1 TO ln
                        pcgON = pcgON + 1
                        ASC(pcgO, pcgON) = ASC(pcgO, pcgON - dist)
                    NEXT
                END IF
                IF pcgIOver > 8 THEN pcgIErr = 2: EXIT DO
            LOOP
        ELSE
            pcgIErr = 6
        END IF
        IF pcgIOver > 8 THEN pcgIErr = 2
        IF final THEN EXIT DO
    LOOP
    IF pcgIErr THEN pcInflate$ = "" ELSE pcInflate$ = LEFT$(pcgO, pcgON)
    pcgO = "": pcgIn = ""
END FUNCTION
' Widths of the standard fonts for codes 32 to 255 (WinAnsiEncoding; Symbol and
' ZapfDingbats in their own encoding), 3 hex digits each, from Adobe's metrics.
FUNCTION pcStdWidthData$ (k AS LONG)
    DIM s AS STRING
    SELECT CASE k
        CASE 1
            s = "11611616322C22C37929B0BF14D14D18524811614D11611622C22C22C22C22C22C22C22C22C22C11611624824824822C"
            s = s + "3F729B29B2D22D229B26330A2D21161F429B22C3412D230A29B30A2D229B2632D229B3B029B29B2631161161161D522C"
            s = s + "14D22C22C1F422C22C11622C22C0DE0DE1F40DE34122C22C22C22C14D1F411622C1F42D21F41F41F414E10414E248000"
            s = s + "22C0000DE22C14D3E822C22C14D3E829B14D3E80002630000000DE0DE14D14D15E22C3E814D3E81F414D3B00001F429B"
            s = s + "11614D22C22C22C22C10422C14D2E117222C24814D2E114D19024800000014D22C21911614D00016D22C342342342263"
            s = s + "29B29B29B29B29B29B3E82D229B29B29B29B1161161161162D22D230A30A30A30A30A24830A2D22D22D22D229B29B263"
            s = s + "22C22C22C22C22C22C3791F422C22C22C22C11611611611622C22C22C22C22C22C22C24826322C22C22C22C1F422C1F4"
        CASE 2
            s = "11614D1DA22C22C3792D20EE14D14D18524811614D11611622C22C22C22C22C22C22C22C22C22C14D14D248248248263"
            s = s + "3CF2D22D22D22D229B26330A2D211622C2D22633412D230A29B30A2D229B2632D229B3B029B29B26314D11614D24822C"
            s = s + "14D22C26322C26322C14D26326311611622C11637926326326326318522C14D26322C30A22C22C1F4185118185248000"
            s = s + "22C00011622C1F43E822C22C14D3E829B14D3E80002630000001161161F41F415E22C3E814D3E822C14D3B00001F429B"
            s = s + "11614D22C22C22C22C11822C14D2E117222C24814D2E114D19024800000014D26322C11614D00016D22C342342342263"
            s = s + "2D22D22D22D22D22D23E82D229B29B29B29B1161161161162D22D230A30A30A30A30A24830A2D22D22D22D229B29B263"
            s = s + "22C22C22C22C22C22C37922C22C22C22C22C11611611611626326326326326326326324826326326326326322C26322C"
        CASE 3
            s = "0FA14D1981F41F434130A0B414D14D1F42340FA14D0FA1161F41F41F41F41F41F41F41F41F41F41161162342342341BC"
            s = s + "3992D229B29B2D226322C2D22D214D1852D22633792D22D222C2D229B22C2632D22D23B02D22D226314D11614D1D51F4"
            s = s + "14D1BC1F41BC1F41BC14D1F41F41161161F411630A1F41F41F41F414D1851161F41F42D21F41F41BC1E00C81E021D000"
            s = s + "1F400014D1F41BC3E81F41F414D3E822C14D37900026300000014D14D1BC1BC15E1F43E814D3D418514D2D20001BC2D2"
            s = s + "0FA14D1F41F41F41F40C81F414D2F81141F423414D2F814D19023400000014D1F41C50FA14D0001361F42EE2EE2EE1BC"
            s = s + "2D22D22D22D22D22D237929B26326326326314D14D14D14D2D22D22D22D22D22D22D22342D22D22D22D22D22D222C1F4"
            s = s + "1BC1BC1BC1BC1BC1BC29B1BC1BC1BC1BC1BC1161161161161F41F41F41F41F41F41F42341F41F41F41F41F41F41F41F4"
        CASE 4
            s = "0FA14D22B1F41F43E834111614D14D1F423A0FA14D0FA1161F41F41F41F41F41F41F41F41F41F414D14D23A23A23A1F4"
            s = s + "3A22D229B2D22D229B26330A30A1851F430A29B3B02D230A26330A2D222C29B2D22D23E82D22D229B14D11614D2451F4"
            s = s + "14D1F422C1BC22C1BC14D1F422C11614D22C11634122C1F422C22C1BC18514D22C1F42D21F41F41BC18A0DC18A208000"
            s = s + "1F400014D1F41F43E81F41F414D3E822C14D3E800029B00000014D14D1F41F415E1F43E814D3E818514D2D20001BC2D2"
            s = s + "0FA14D1F41F41F41F40DC1F414D2EB12C1F423A14D2EB14D19023A00000014D22C21C0FA14D00014A1F42EE2EE2EE1F4"
            s = s + "2D22D22D22D22D22D23E82D229B29B29B29B1851851851852D22D230A30A30A30A30A23A30A2D22D22D22D22D226322C"
            s = s + "1F41F41F41F41F41F42D21BC1BC1BC1BC1BC1161161161161F422C1F41F41F41F41F423A1F422C22C22C22C1F422C1F4"
        CASE 5
            s = "0FA14D1A41F41F434130A0D614D14D1F42A30FA14D0FA1161F41F41F41F41F41F41F41F41F41F414D14D2A32A32A31F4"
            s = s + "39826326329B2D22632632D22D214D1BC29B22C34129B2D22632D22631F422C2D226334126322C22C1851161851A61F4"
            s = s + "14D1F41F41BC1F41BC1161F41F41161161BC1162D21F41F41F41F41851851161F41BC29B1BC1BC18519011319021D000"
            s = s + "1F400014D1F422C3791F41F414D3E81F414D3B000022C00000014D14D22C22C15E1F437914D3D418514D29B00018522C"
            s = s + "0FA1851F41F41F41F41131F414D2F81141F42A314D2F814D1902A300000014D1F420B0FA14D0001361F42EE2EE2EE1F4"
            s = s + "26326326326326326337929B26326326326314D14D14D14D2D229B2D22D22D22D22D22A32D22D22D22D22D222C2631F4"
            s = s + "1F41F41F41F41F41F429B1BC1BC1BC1BC1BC1161161161161F41F41F41F41F41F41F42A31F41F41F41F41F41BC1F41BC"
        CASE 6
            s = "0FA18522B1F41F434130A11614D14D1F423A0FA14D0FA1161F41F41F41F41F41F41F41F41F41F414D14D23A23A23A1F4"
            s = s + "34029B29B29B2D229B29B2D230A1851F429B2633792D22D22632D229B22C2632D229B37929B26326314D11614D23A1F4"
            s = s + "14D1F41F41BC1F41BC14D1F422C1161161F411630A22C1F41F41F418518511622C1BC29B1F41BC18515C0DC15C23A000"
            s = s + "1F400014D1F41F43E81F41F414D3E822C14D3B000026300000014D14D1F41F415E1F43E814D3E818514D2D2000185263"
            s = s + "0FA1851F41F41F41F40DC1F414D2EB10A1F425E14D2EB14D19023A00000014D2401F40FA14D00012C1F42EE2EE2EE1F4"
            s = s + "29B29B29B29B29B29B3B029B29B29B29B29B1851851851852D22D22D22D22D22D22D223A2D22D22D22D22D22632631F4"
            s = s + "1F41F41F41F41F41F42D21BC1BC1BC1BC1BC1161161161161F422C1F41F41F41F41F423A1F422C22C22C22C1BC1F41BC"
        CASE 7
            s = "0FA14D2C91F422534130A1B714D14D1F42250FA2250FA1161F41F41F41F41F41F41F41F41F41F41161162252252251BC"
            s = s + "2252D229B2D22642632FB25B2D214D2772D22AE3792D22D23002E522C2502632B21B730028531B26314D35F14D2921F4"
            s = s + "1F42772252251EE1B720919B25B14925B22522524020922522520922525B1B72402C92AE1ED2AE1EE1E00C81E0225000"
            s = s + "000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
            s = s + "2EE26C0F72250A72C91F42F12F12F12F14123DB25B3DB25B19022519B2252252C91EE1CC2252252252253E825B3E8292"
            s = s + "3372AE31B3DB3003003373003002C92C92C92C92C92C92C93002C931631637A3372250FA2C925B25B4123DB25B3DB25B"
            s = s + "1EE1493163163122C91801801801801801801EE1EE1EE1EE0001491122AE2AE2AE1801801801801801801EE1EE1EE000"
        CASE 8
            s = "1163CE3C13CE3D42CF3153163172B23C03AB22535738F3A538F3B13CE2F334E2FA2F923B2A52FB2F82F72F21EE228219"
            s = s + "2412B431231431431631931A33033731534933734133033F39B2E82D32ED3163182B73083003182F72C32C42AA2BD33A"
            s = s + "32F3153152C32AF2B82B13123132C93173113173692F92FA2FA2F72F737C37C3143101B608A11519F18818829C29C000"
            s = s + "18618613D13D1141141FD1FD19A19A0EA0EA14E14E000000000000000000000000000000000000000000000000000000"
            s = s + "0002DC22022038E29B2F82F83082532B6272314314314314314314314314314314314314314314314314314314314314"
            s = s + "31431431431431431431431431431431431431431431431431431431431437E3463F81CA2EC39C2EC39639F3A03A0342"
            s = s + "36933C39C39C3953A23A31CF3733443443633632B82B836A00036A2F83B23033613033783C737833F36939F3CA396000"
    END SELECT
    pcStdWidthData$ = s
END FUNCTION

'-------------------------------------------------------------------------------
' Fonts
'-------------------------------------------------------------------------------

' Chooses the font of the text from now on, and its size in points (the size
' stays when it is left out). name: one of the 14 standard fonts, Helvetica,
' Helvetica-Bold, Helvetica-Oblique, Helvetica-BoldOblique, Times-Roman,
' Times-Bold, Times-Italic, Times-BoldItalic, Courier, Courier-Bold,
' Courier-Oblique, Courier-BoldOblique, Symbol, ZapfDingbats; or the name given
' to PdfLoadFont. Letters may be in any case. The standard fonts are not
' embedded and only have the characters of Windows-1252 (Western European).
SUB PdfFont (fontName AS STRING, OPTIONAL size AS DOUBLE = 0)
    DIM f AS LONG
    pcNeed
    f = pcFindFont(fontName)
    IF f = 0 THEN pcFail "PdfFont: no font called " + fontName + " (PdfLoadFont loads a .ttf file)"
    pcgFont = f
    IF size > 0 THEN pcgSize = size
END SUB

' The size of the text from now on, in points.
SUB PdfFontSize (size AS DOUBLE)
    pcNeed
    IF size > 0 THEN pcgSize = size
END SUB

' Loads a TrueType font (.ttf, or the first font of a .ttc) and calls it
' fontName for PdfFont. embed: "subset" (the default) puts only the letters
' the document uses into the PDF; "full" puts the whole font file in. Text in
' it can be any UTF-8 text the font has letters for, Thai included; the PDF
' knows which letters they are, so a reader can copy and search the text.
SUB PdfLoadFont (fontName AS STRING, fpath AS STRING, OPTIONAL embed AS STRING = "subset")
    DIM d AS STRING
    pcNeed
    d = pcReadFile(fpath)
    IF LEN(d) = 0 THEN pcFail "PdfLoadFont: cannot read the font file " + fpath
    pcAddTTF fontName, d, embed, fpath
END SUB

' As PdfLoadFont, with the bytes of the font file in a string.
SUB PdfLoadFontData (fontName AS STRING, fontData AS STRING, OPTIONAL embed AS STRING = "subset")
    pcNeed
    IF LEN(fontData) = 0 THEN pcFail "PdfLoadFontData: no font data"
    pcAddTTF fontName, fontData, embed, fontName
END SUB

' The full path of the first of the font files in files (separated by ";")
' found in the font folders of Windows, Linux or macOS, or as it is written;
' "" when none is there. PdfFindFont("tahoma.ttf;Garuda.ttf;Thonburi.ttc").
FUNCTION PdfFindFont$ (files AS STRING)
    DIM n AS LONG, i AS LONG, k AS LONG, d AS STRING, hm AS STRING, p AS STRING, nd AS LONG
    REDIM parts(0) AS STRING
    DIM dirs(32) AS STRING
    hm = ENVIRON$("HOME")
    nd = 0
    IF LEN(ENVIRON$("WINDIR")) THEN nd = nd + 1: dirs(nd) = ENVIRON$("WINDIR") + "\Fonts"
    IF LEN(ENVIRON$("LOCALAPPDATA")) THEN nd = nd + 1: dirs(nd) = ENVIRON$("LOCALAPPDATA") + "\Microsoft\Windows\Fonts"
    d = "/usr/share/fonts/truetype/tlwg;/usr/share/fonts/truetype/thai;/usr/share/fonts/truetype/noto;"
    d = d + "/usr/share/fonts/truetype/dejavu;/usr/share/fonts/truetype/liberation;/usr/share/fonts/truetype/freefont;"
    d = d + "/usr/share/fonts/truetype;/usr/share/fonts/TTF;/usr/share/fonts/noto;/usr/share/fonts/google-noto;"
    d = d + "/usr/share/fonts/thai-scalable;/usr/local/share/fonts;/Library/Fonts;/System/Library/Fonts;"
    d = d + "/System/Library/Fonts/Supplemental"
    k = pcSplit(d, ";", parts())
    FOR i = 1 TO k: nd = nd + 1: dirs(nd) = parts(i): NEXT
    IF LEN(hm) THEN
        nd = nd + 1: dirs(nd) = hm + "/.fonts"
        nd = nd + 1: dirs(nd) = hm + "/.local/share/fonts"
        nd = nd + 1: dirs(nd) = hm + "/Library/Fonts"
    END IF
    n = pcSplit(files, ";", parts())
    FOR i = 1 TO n
        p = LTRIM$(RTRIM$(parts(i)))
        IF LEN(p) THEN
            IF _FILEEXISTS(p) THEN PdfFindFont$ = p: EXIT FUNCTION
            FOR k = 1 TO nd
                IF _FILEEXISTS(dirs(k) + "/" + p) THEN PdfFindFont$ = dirs(k) + "/" + p: EXIT FUNCTION
            NEXT
        END IF
    NEXT
    PdfFindFont$ = ""
END FUNCTION

' The font number of a name (0 when there is none).
FUNCTION pcFindFont& (fontName AS STRING)
    DIM k AS STRING, i AS LONG
    k = LCASE$(LTRIM$(RTRIM$(fontName)))
    IF k = "times" THEN k = "times-roman"
    IF k = "arial" THEN k = "helvetica"
    FOR i = 1 TO pcgFN
        IF pcgFKey(i) = k THEN pcFindFont& = i: EXIT FUNCTION
    NEXT
    pcFindFont& = 0
END FUNCTION

SUB pcFontSlots (n AS LONG)
    IF n <= UBOUND(pcgFKey) THEN EXIT SUB
    REDIM _PRESERVE pcgFKey(n) AS STRING, pcgFType(n) AS LONG, pcgFUsed(n) AS LONG, pcgFData(n) AS STRING
    REDIM _PRESERVE pcgFBase(n) AS LONG, pcgFFull(n) AS LONG, pcgFUpm(n) AS LONG, pcgFNumG(n) AS LONG
    REDIM _PRESERVE pcgFAsc(n) AS DOUBLE, pcgFDesc(n) AS DOUBLE, pcgFCap(n) AS DOUBLE, pcgFItalic(n) AS DOUBLE
    REDIM _PRESERVE pcgFFixed(n) AS LONG, pcgFBBox(n) AS STRING, pcgFSpace(n) AS DOUBLE
    REDIM _PRESERVE pcgFHmtx(n) AS LONG, pcgFNumHM(n) AS LONG, pcgFLoca(n) AS LONG, pcgFLocaFmt(n) AS LONG
    REDIM _PRESERVE pcgFGlyf(n) AS LONG, pcgFCmap(n) AS LONG, pcgFCmapFmt(n) AS LONG, pcgFCmapSym(n) AS LONG
    REDIM _PRESERVE pcgFGdef(n) AS LONG, pcgFMk(n) AS STRING, pcgFMap(n) AS STRING, pcgFPs(n) AS STRING
    REDIM _PRESERVE pcgFDir(n) AS STRING, pcgFMode(n) AS LONG, pcgFGs(n) AS STRING, pcgFGl(n) AS STRING, pcgFGm(n) AS STRING, pcgFGn(n) AS STRING, pcgFMac(n) AS LONG
END SUB

' The 14 standard fonts are fonts 1 to 14.
SUB pcStdFonts
    DIM names AS STRING, parts(16) AS STRING, i AS LONG, k AS LONG, c AS LONG, s AS STRING, wt AS LONG
    pcgFN = 0
    REDIM pcgFKey(0) AS STRING, pcgFType(0) AS LONG, pcgFUsed(0) AS LONG, pcgFData(0) AS STRING
    REDIM pcgFBase(0) AS LONG, pcgFFull(0) AS LONG, pcgFUpm(0) AS LONG, pcgFNumG(0) AS LONG
    REDIM pcgFAsc(0) AS DOUBLE, pcgFDesc(0) AS DOUBLE, pcgFCap(0) AS DOUBLE, pcgFItalic(0) AS DOUBLE
    REDIM pcgFFixed(0) AS LONG, pcgFBBox(0) AS STRING, pcgFSpace(0) AS DOUBLE
    REDIM pcgFHmtx(0) AS LONG, pcgFNumHM(0) AS LONG, pcgFLoca(0) AS LONG, pcgFLocaFmt(0) AS LONG
    REDIM pcgFGlyf(0) AS LONG, pcgFCmap(0) AS LONG, pcgFCmapFmt(0) AS LONG, pcgFCmapSym(0) AS LONG
    REDIM pcgFGdef(0) AS LONG, pcgFMk(0) AS STRING, pcgFMap(0) AS STRING, pcgFPs(0) AS STRING
    REDIM pcgFDir(0) AS STRING, pcgFMode(0) AS LONG, pcgFGs(0) AS STRING, pcgFGl(0) AS STRING, pcgFGm(0) AS STRING, pcgFGn(0) AS STRING, pcgFMac(0) AS LONG
    pcFontSlots 14
    names = "Helvetica,Helvetica-Bold,Helvetica-Oblique,Helvetica-BoldOblique,Times-Roman,Times-Bold,Times-Italic,"
    names = names + "Times-BoldItalic,Courier,Courier-Bold,Courier-Oblique,Courier-BoldOblique,Symbol,ZapfDingbats"
    k = pcSplit(names, ",", parts())
    FOR i = 1 TO 14
        pcgFN = i
        pcgFKey(i) = LCASE$(parts(i)): pcgFPs(i) = parts(i): pcgFType(i) = 1: pcgFUpm(i) = 1000
        SELECT CASE i
            CASE 1, 3: wt = 1
            CASE 2, 4: wt = 2
            CASE 5 TO 8: wt = i - 2
            CASE 13: wt = 7
            CASE 14: wt = 8
            CASE ELSE: wt = 0
        END SELECT
        pcgFBase(i) = wt
        SELECT CASE i
            CASE 1 TO 4: pcgFAsc(i) = 0.718: pcgFDesc(i) = -0.207
            CASE 5 TO 8: pcgFAsc(i) = 0.683: pcgFDesc(i) = -0.217
            CASE 9 TO 12: pcgFAsc(i) = 0.629: pcgFDesc(i) = -0.157
            CASE 13: pcgFAsc(i) = 1.01: pcgFDesc(i) = -0.293
            CASE 14: pcgFAsc(i) = 0.82: pcgFDesc(i) = -0.143
        END SELECT
        pcgFSpace(i) = 250
        IF wt = 0 THEN pcgFSpace(i) = 600
    NEXT
    FOR k = 1 TO 8
        s = pcStdWidthData(k)
        FOR c = 32 TO 255
            pcgStdW(k, c) = VAL("&H" + MID$(s, (c - 32) * 3 + 1, 3))
        NEXT
    NEXT
    pcgFSpace(1) = pcgStdW(1, 32): pcgFSpace(2) = pcgStdW(2, 32)
END SUB

' The width of code c of standard font f (1/1000 of the size).
FUNCTION pcStdWidth& (f AS LONG, c AS LONG)
    IF c < 32 OR c > 255 THEN pcStdWidth& = 0: EXIT FUNCTION
    IF pcgFBase(f) = 0 THEN pcStdWidth& = 600 ELSE pcStdWidth& = pcgStdW(pcgFBase(f), c)
END FUNCTION

' A code point in WinAnsiEncoding (63, "?", when it has none; -1 for nothing).
FUNCTION pcWinAnsi& (cp AS LONG)
    DIM r AS LONG
    IF cp = 9 THEN pcWinAnsi& = 32: EXIT FUNCTION
    IF cp < 32 OR cp = 127 THEN pcWinAnsi& = -1: EXIT FUNCTION
    IF cp < 127 OR (cp >= 160 AND cp <= 255) THEN pcWinAnsi& = cp: EXIT FUNCTION
    SELECT CASE cp
        CASE &H20AC: r = &H80
        CASE &H201A: r = &H82
        CASE &H192: r = &H83
        CASE &H201E: r = &H84
        CASE &H2026: r = &H85
        CASE &H2020: r = &H86
        CASE &H2021: r = &H87
        CASE &H2C6: r = &H88
        CASE &H2030: r = &H89
        CASE &H160: r = &H8A
        CASE &H2039: r = &H8B
        CASE &H152: r = &H8C
        CASE &H17D: r = &H8E
        CASE &H2018: r = &H91
        CASE &H2019: r = &H92
        CASE &H201C: r = &H93
        CASE &H201D: r = &H94
        CASE &H2022: r = &H95
        CASE &H2013: r = &H96
        CASE &H2014: r = &H97
        CASE &H2DC: r = &H98
        CASE &H2122: r = &H99
        CASE &H161: r = &H9A
        CASE &H203A: r = &H9B
        CASE &H153: r = &H9C
        CASE &H17E: r = &H9E
        CASE &H178: r = &H9F
        CASE &H200B, &H200C, &H200D, &HFEFF&: r = -1
        CASE &H2212: r = 45
        CASE ELSE: r = 63
    END SELECT
    pcWinAnsi& = r
END FUNCTION

'-------------------------------------------------------------------------------
' TrueType fonts
'-------------------------------------------------------------------------------

' The offset of a table of font f (-1 when it has none); its length in ln.
FUNCTION pcTab& (f AS LONG, tag AS STRING, ln AS LONG)
    DIM i AS LONG, d AS STRING
    d = pcgFDir(f)
    FOR i = 1 TO LEN(d) STEP 12
        IF MID$(d, i, 4) = tag THEN
            pcTab& = pcU32(d, i + 3): ln = pcU32(d, i + 7): EXIT FUNCTION
        END IF
    NEXT
    ln = 0: pcTab& = -1
END FUNCTION

SUB pcAddTTF (fontName AS STRING, d AS STRING, embed AS STRING, what AS STRING)
    DIM f AS LONG, ofs AS LONG, nt AS LONG, i AS LONG, rec AS LONG, ln AS LONG, t AS LONG, k AS STRING
    DIM head AS LONG, hhea AS LONG, maxp AS LONG, os2 AS LONG, post AS LONG, nm AS LONG, cm AS LONG
    DIM best AS LONG, bestFmt AS LONG, pid AS LONG, eid AS LONG, sbt AS LONG, fmt AS LONG, score AS LONG, bestScore AS LONG
    DIM upm AS LONG, ps AS STRING, cnt AS LONG, so AS LONG, nid AS LONG, sl AS LONG, sp AS LONG, j AS LONG
    k = LCASE$(LTRIM$(RTRIM$(fontName)))
    IF LEN(k) = 0 THEN pcFail "PdfLoadFont: the font needs a name"
    f = pcFindFont(k)
    IF f > 0 AND f <= 14 THEN pcFail "PdfLoadFont: " + fontName + " is the name of a standard font"
    IF f = 0 THEN pcgFN = pcgFN + 1: f = pcgFN: pcFontSlots f
    ofs = 0
    IF LEFT$(d, 4) = "ttcf" THEN ofs = pcU32(d, 12)
    IF MID$(d, ofs + 1, 4) = "OTTO" THEN pcFail what + ": an OpenType font with PostScript outlines (CFF); pagecraft embeds TrueType (.ttf) fonts"
    IF pcU32(d, ofs) <> &H10000 AND MID$(d, ofs + 1, 4) <> "true" THEN pcFail what + ": not a TrueType font"
    pcgFKey(f) = k: pcgFType(f) = 2: pcgFData(f) = d: pcgFUsed(f) = 0
    pcgFFull(f) = 0
    IF LCASE$(LTRIM$(RTRIM$(embed))) = "full" THEN pcgFFull(f) = -1 ELSE IF LCASE$(LTRIM$(RTRIM$(embed))) <> "subset" THEN pcFail "PdfLoadFont: embed is " + CHR$(34) + "subset" + CHR$(34) + " or " + CHR$(34) + "full" + CHR$(34)
    IF ofs > 0 THEN pcgFBase(f) = -1 ELSE pcgFBase(f) = 0
    nt = pcU16(d, ofs + 4)
    pcgFDir(f) = ""
    FOR i = 0 TO nt - 1
        rec = ofs + 12 + 16 * i
        pcgFDir(f) = pcgFDir(f) + MID$(d, rec + 1, 4) + pcBE32(pcU32(d, rec + 8)) + pcBE32(pcU32(d, rec + 12))
    NEXT
    head = pcTab(f, "head", ln): hhea = pcTab(f, "hhea", ln): maxp = pcTab(f, "maxp", ln)
    IF head < 0 OR hhea < 0 OR maxp < 0 OR pcTab(f, "glyf", ln) < 0 OR pcTab(f, "loca", ln) < 0 OR pcTab(f, "hmtx", ln) < 0 THEN
        pcFail what + ": the font has no TrueType outlines (glyf)"
    END IF
    upm = pcU16(d, head + 18)
    IF upm < 16 THEN upm = 1000
    pcgFUpm(f) = upm
    pcgFBBox(f) = pcN(pcS16(d, head + 36) * 1000 / upm) + " " + pcN(pcS16(d, head + 38) * 1000 / upm) + " " + pcN(pcS16(d, head + 40) * 1000 / upm) + " " + pcN(pcS16(d, head + 42) * 1000 / upm)
    pcgFLocaFmt(f) = pcS16(d, head + 50)
    pcgFAsc(f) = pcS16(d, hhea + 4) / upm: pcgFDesc(f) = pcS16(d, hhea + 6) / upm
    pcgFNumHM(f) = pcU16(d, hhea + 34)
    pcgFNumG(f) = pcU16(d, maxp + 4)
    pcgFHmtx(f) = pcTab(f, "hmtx", ln): pcgFLoca(f) = pcTab(f, "loca", ln): pcgFGlyf(f) = pcTab(f, "glyf", ln)
    os2 = pcTab(f, "OS/2", ln)
    pcgFCap(f) = pcgFAsc(f) * 0.7
    IF os2 >= 0 THEN
        IF (pcU16(d, os2 + 8) AND 15) = 2 THEN pcFail what + ": the font's licence does not allow it to be embedded"
        ' the licence allows the whole font only: no subset
        IF pcU16(d, os2 + 8) AND &H100 THEN pcgFFull(f) = -1
        IF pcU16(d, os2) >= 2 AND ln >= 90 THEN
            IF pcS16(d, os2 + 88) > 0 THEN pcgFCap(f) = pcS16(d, os2 + 88) / upm
        END IF
    END IF
    post = pcTab(f, "post", ln)
    pcgFItalic(f) = 0: pcgFFixed(f) = 0
    IF post >= 0 THEN
        pcgFItalic(f) = pcS16(d, post + 4) + pcU16(d, post + 6) / 65536
        IF pcU32(d, post + 12) <> 0 THEN pcgFFixed(f) = -1
    END IF
    ' the PostScript name
    ps = ""
    nm = pcTab(f, "name", ln)
    IF nm >= 0 THEN
        cnt = pcU16(d, nm + 2): so = nm + pcU16(d, nm + 4)
        FOR i = 0 TO cnt - 1
            rec = nm + 6 + 12 * i
            pid = pcU16(d, rec): eid = pcU16(d, rec + 2): nid = pcU16(d, rec + 6)
            sl = pcU16(d, rec + 8): sp = so + pcU16(d, rec + 10)
            IF nid = 6 AND ps = "" THEN
                IF pid = 3 OR pid = 0 THEN
                    FOR j = 0 TO sl - 2 STEP 2: ps = ps + CHR$(pcU8(d, sp + j + 1)): NEXT
                ELSE
                    ps = MID$(d, sp + 1, sl)
                END IF
            END IF
        NEXT
    END IF
    pcgFPs(f) = pcPsName(ps, fontName)
    ' the character map: Unicode full repertoire, then BMP, then a symbol font
    cm = pcTab(f, "cmap", ln)
    IF cm < 0 THEN pcFail what + ": the font has no cmap table"
    cnt = pcU16(d, cm + 2): bestScore = 0: best = -1
    FOR i = 0 TO cnt - 1
        rec = cm + 4 + 8 * i
        pid = pcU16(d, rec): eid = pcU16(d, rec + 2): sbt = cm + pcU32(d, rec + 4)
        fmt = pcU16(d, sbt): score = 0
        IF fmt = 12 AND ((pid = 3 AND eid = 10) OR pid = 0) THEN score = 5
        IF fmt = 4 AND pid = 3 AND eid = 1 THEN score = 4
        IF fmt = 4 AND pid = 0 THEN score = 3
        IF fmt = 4 AND pid = 3 AND eid = 0 THEN score = 2
        IF score > bestScore THEN bestScore = score: best = sbt: bestFmt = fmt: pcgFCmapSym(f) = (score = 2)
    NEXT
    IF best < 0 THEN pcFail what + ": the font has no Unicode character map"
    pcgFCmap(f) = best: pcgFCmapFmt(f) = bestFmt
    ' glyph classes and the GPOS lookups that place marks
    pcgFGdef(f) = 0: pcgFMac(f) = 0
    t = pcTab(f, "GDEF", ln)
    IF t >= 0 THEN
        IF pcU16(d, t + 4) THEN pcgFGdef(f) = t + pcU16(d, t + 4)
        IF pcU16(d, t + 10) THEN pcgFMac(f) = t + pcU16(d, t + 10)
    END IF
    pcgFMk(f) = pcMarkLookups(f)
    pcgFGs(f) = pcSubstLookups(f, "thai")
    pcgFGl(f) = pcSubstLookups(f, "DFLT latn cyrl grek")
    pcgFGm(f) = pcLookupMaps(f, pcgFGs(f)): pcgFGn(f) = pcLookupMaps(f, pcgFGl(f))
    IF LEN(pcgFMk(f)) THEN
        pcgFMode(f) = 1
    ELSEIF pcGid(f, &HF701&) > 0 AND pcGid(f, &HF70A&) > 0 THEN
        pcgFMode(f) = 2
    ELSE
        pcgFMode(f) = 3
    END IF
    pcgFMap(f) = STRING$(pcgFNumG(f) * 4 + 4, 0)
    pcgFSpace(f) = pcAdv(f, pcGid(f, 32)) * 1000 / upm
END SUB

' A PostScript name with only the characters a PDF name may have.
FUNCTION pcPsName$ (ps AS STRING, fallback AS STRING)
    DIM s AS STRING, r AS STRING, i AS LONG, c AS LONG
    s = ps
    IF LEN(s) = 0 THEN s = fallback
    r = ""
    FOR i = 1 TO LEN(s)
        c = ASC(s, i)
        IF c > 32 AND c < 127 AND INSTR("()<>[]{}/%#", CHR$(c)) = 0 THEN r = r + CHR$(c)
    NEXT
    IF LEN(r) = 0 THEN r = "Font"
    pcPsName$ = LEFT$(r, 100)
END FUNCTION

' The glyph of code point cp in TrueType font f (0 when it has none).
FUNCTION pcGid& (f AS LONG, cpIn AS LONG)
    DIM t AS LONG, segX2 AS LONG, lo AS LONG, hi AS LONG, md AS LONG, e AS LONG, st AS LONG
    DIM delta AS LONG, ro AS LONG, g AS LONG, n AS LONG, gs AS LONG, ge AS LONG, cp AS LONG
    cp = cpIn
    t = pcgFCmap(f)
    IF pcgFCmapSym(f) AND cp < 256 THEN cp = cp + &HF000&
    IF pcgFCmapFmt(f) = 4 THEN
        IF cp > 65535 THEN pcGid& = 0: EXIT FUNCTION
        segX2 = pcU16(pcgFData(f), t + 6)
        lo = 0: hi = segX2 \ 2 - 1
        DO WHILE lo < hi
            md = (lo + hi) \ 2
            IF pcU16(pcgFData(f), t + 14 + md * 2) < cp THEN lo = md + 1 ELSE hi = md
        LOOP
        e = pcU16(pcgFData(f), t + 14 + lo * 2)
        st = pcU16(pcgFData(f), t + 16 + segX2 + lo * 2)
        IF cp > e OR cp < st THEN pcGid& = 0: EXIT FUNCTION
        delta = pcU16(pcgFData(f), t + 16 + 2 * segX2 + lo * 2)
        ro = pcU16(pcgFData(f), t + 16 + 3 * segX2 + lo * 2)
        IF ro = 0 THEN
            g = (cp + delta) AND 65535
        ELSE
            g = pcU16(pcgFData(f), t + 16 + 3 * segX2 + lo * 2 + ro + 2 * (cp - st))
            IF g THEN g = (g + delta) AND 65535
        END IF
    ELSE
        n = pcU32(pcgFData(f), t + 12)
        lo = 0: hi = n - 1: g = 0
        DO WHILE lo <= hi
            md = (lo + hi) \ 2
            gs = pcU32(pcgFData(f), t + 16 + md * 12): ge = pcU32(pcgFData(f), t + 20 + md * 12)
            IF cp < gs THEN
                hi = md - 1
            ELSEIF cp > ge THEN
                lo = md + 1
            ELSE
                g = pcU32(pcgFData(f), t + 24 + md * 12) + cp - gs: EXIT DO
            END IF
        LOOP
    END IF
    IF g >= pcgFNumG(f) THEN g = 0
    pcGid& = g
END FUNCTION

' The advance width of glyph g (font units).
FUNCTION pcAdv& (f AS LONG, gIn AS LONG)
    DIM g AS LONG
    g = gIn
    IF g < 0 THEN pcAdv& = 0: EXIT FUNCTION
    IF g >= pcgFNumHM(f) THEN g = pcgFNumHM(f) - 1
    pcAdv& = pcU16(pcgFData(f), pcgFHmtx(f) + 4 * g)
END FUNCTION

' Where the outline of glyph g starts in glyf and how long it is.
FUNCTION pcGlyphAt& (f AS LONG, g AS LONG, ln AS LONG)
    DIM a AS LONG, b AS LONG
    IF g < 0 OR g >= pcgFNumG(f) THEN ln = 0: pcGlyphAt& = 0: EXIT FUNCTION
    IF pcgFLocaFmt(f) = 0 THEN
        a = pcU16(pcgFData(f), pcgFLoca(f) + 2 * g) * 2: b = pcU16(pcgFData(f), pcgFLoca(f) + 2 * g + 2) * 2
    ELSE
        a = pcU32(pcgFData(f), pcgFLoca(f) + 4 * g): b = pcU32(pcgFData(f), pcgFLoca(f) + 4 * g + 4)
    END IF
    IF b < a THEN b = a
    ln = b - a
    pcGlyphAt& = pcgFGlyf(f) + a
END FUNCTION

' The box of the outline of glyph g; 0 when the glyph is empty.
FUNCTION pcGlyphBox& (f AS LONG, g AS LONG, x0 AS DOUBLE, y0 AS DOUBLE, x1 AS DOUBLE, y1 AS DOUBLE)
    DIM o AS LONG, ln AS LONG
    o = pcGlyphAt(f, g, ln)
    IF ln < 10 THEN x0 = 0: y0 = 0: x1 = 0: y1 = 0: pcGlyphBox& = 0: EXIT FUNCTION
    x0 = pcS16(pcgFData(f), o + 2): y0 = pcS16(pcgFData(f), o + 4)
    x1 = pcS16(pcgFData(f), o + 6): y1 = pcS16(pcgFData(f), o + 8)
    pcGlyphBox& = -1
END FUNCTION

' The class of glyph g in GDEF (1 base, 2 ligature, 3 mark, 4 component; 0 unknown).
FUNCTION pcGClass& (f AS LONG, g AS LONG)
    IF pcgFGdef(f) = 0 THEN pcGClass& = 0 ELSE pcGClass& = pcClassOf(f, pcgFGdef(f), g)
END FUNCTION

' The class of glyph g in the ClassDef table at t.
FUNCTION pcClassOf& (f AS LONG, t AS LONG, g AS LONG)
    DIM st AS LONG, n AS LONG, lo AS LONG, hi AS LONG, md AS LONG
    pcClassOf& = 0
    IF pcU16(pcgFData(f), t) = 1 THEN
        st = pcU16(pcgFData(f), t + 2): n = pcU16(pcgFData(f), t + 4)
        IF g >= st AND g < st + n THEN pcClassOf& = pcU16(pcgFData(f), t + 6 + 2 * (g - st))
    ELSE
        n = pcU16(pcgFData(f), t + 2): lo = 0: hi = n - 1
        DO WHILE lo <= hi
            md = (lo + hi) \ 2
            IF g < pcU16(pcgFData(f), t + 4 + md * 6) THEN
                hi = md - 1
            ELSEIF g > pcU16(pcgFData(f), t + 6 + md * 6) THEN
                lo = md + 1
            ELSE
                pcClassOf& = pcU16(pcgFData(f), t + 8 + md * 6): EXIT FUNCTION
            END IF
        LOOP
    END IF
END FUNCTION

' -1 for a code point that combines with the letter before it.
FUNCTION pcCpMark& (cp AS LONG)
    SELECT CASE cp
        CASE &H300 TO &H36F, &HE31, &HE34 TO &HE3A, &HE47 TO &HE4E, &HEB1, &HEB4 TO &HEBC, &HEC8 TO &HECD
            pcCpMark& = -1
        CASE &H1AB0 TO &H1AFF, &H1DC0 TO &H1DFF, &H20D0 TO &H20FF, &HFE20& TO &HFE2F&
            pcCpMark& = -1
        CASE ELSE
            pcCpMark& = 0
    END SELECT
END FUNCTION

' The index of glyph g in a Coverage table (-1 when it is not covered).
FUNCTION pcCov& (f AS LONG, t AS LONG, g AS LONG)
    DIM n AS LONG, lo AS LONG, hi AS LONG, md AS LONG, v AS LONG
    n = pcU16(pcgFData(f), t + 2): lo = 0: hi = n - 1
    pcCov& = -1
    IF pcU16(pcgFData(f), t) = 1 THEN
        DO WHILE lo <= hi
            md = (lo + hi) \ 2: v = pcU16(pcgFData(f), t + 4 + md * 2)
            IF g < v THEN
                hi = md - 1
            ELSEIF g > v THEN
                lo = md + 1
            ELSE
                pcCov& = md: EXIT FUNCTION
            END IF
        LOOP
    ELSE
        DO WHILE lo <= hi
            md = (lo + hi) \ 2
            IF g < pcU16(pcgFData(f), t + 4 + md * 6) THEN
                hi = md - 1
            ELSEIF g > pcU16(pcgFData(f), t + 6 + md * 6) THEN
                lo = md + 1
            ELSE
                pcCov& = pcU16(pcgFData(f), t + 8 + md * 6) + g - pcU16(pcgFData(f), t + 4 + md * 6): EXIT FUNCTION
            END IF
        LOOP
    END IF
END FUNCTION

' The subtables (type byte + offset) of the GPOS lookups of the features mark,
' mkmk, abvm and blwm that are MarkToBase (4) or MarkToMark (6).
FUNCTION pcMarkLookups$ (f AS LONG)
    DIM g AS LONG, ln AS LONG, fl AS LONG, ll AS LONG, nf AS LONG, i AS LONG, rec AS LONG, tg AS STRING
    DIM fo AS LONG, cnt AS LONG, k AS LONG, li AS LONG, nl AS LONG, want AS STRING, r AS STRING
    DIM lo AS LONG, typ AS LONG, nsub AS LONG, s AS LONG, so AS LONG, t AS LONG
    g = pcTab(f, "GPOS", ln)
    pcMarkLookups$ = ""
    IF g < 0 THEN EXIT FUNCTION
    fl = g + pcU16(pcgFData(f), g + 6): ll = g + pcU16(pcgFData(f), g + 8)
    nf = pcU16(pcgFData(f), fl): nl = pcU16(pcgFData(f), ll)
    IF nl = 0 THEN EXIT FUNCTION
    want = STRING$(nl, 0)
    FOR i = 0 TO nf - 1
        rec = fl + 2 + 6 * i: tg = MID$(pcgFData(f), rec + 1, 4)
        IF tg = "mark" OR tg = "mkmk" OR tg = "abvm" OR tg = "blwm" THEN
            fo = fl + pcU16(pcgFData(f), rec + 4): cnt = pcU16(pcgFData(f), fo + 2)
            FOR k = 0 TO cnt - 1
                li = pcU16(pcgFData(f), fo + 4 + 2 * k)
                IF li < nl THEN ASC(want, li + 1) = 1
            NEXT
        END IF
    NEXT
    r = ""
    FOR li = 0 TO nl - 1
        IF ASC(want, li + 1) THEN
            lo = ll + pcU16(pcgFData(f), ll + 2 + 2 * li)
            typ = pcU16(pcgFData(f), lo): nsub = pcU16(pcgFData(f), lo + 4)
            FOR s = 0 TO nsub - 1
                so = lo + pcU16(pcgFData(f), lo + 6 + 2 * s): t = typ
                IF t = 9 THEN t = pcU16(pcgFData(f), so + 2): so = so + pcU32(pcgFData(f), so + 4)
                IF (t = 4 OR t = 6) AND pcU16(pcgFData(f), so) = 1 THEN r = r + CHR$(t) + pcBE32(so)
            NEXT
        END IF
    NEXT
    pcMarkLookups$ = r
END FUNCTION

' Where mark glyph m goes on glyph b (a base for kind 4, a mark for kind 6):
' dx, dy from the origin of b to the origin of m. 0 when the font does not say.
FUNCTION pcAttach& (f AS LONG, kind AS LONG, m AS LONG, b AS LONG, dx AS DOUBLE, dy AS DOUBLE)
    DIM key AS _INTEGER64, h AS LONG, r AS LONG
    key = ((f * 8& + kind) * 65536 + m) * 65536 + b
    h = (key * 2654435761&&) AND 8191
    DO WHILE pcgAcK(h) <> 0
        IF pcgAcK(h) = key THEN
            dx = pcgAcX(h): dy = pcgAcY(h): pcAttach& = pcgAcR(h): EXIT FUNCTION
        END IF
        h = (h + 1) AND 8191
    LOOP
    r = pcAttachFind(f, kind, m, b, dx, dy)
    IF pcgAcN > 6000 THEN pcAttachClear: h = (key * 2654435761&&) AND 8191
    pcgAcN = pcgAcN + 1
    pcgAcK(h) = key: pcgAcR(h) = r: pcgAcX(h) = dx: pcgAcY(h) = dy
    pcAttach& = r
END FUNCTION

SUB pcAttachClear
    DIM i AS LONG
    FOR i = 0 TO 8191: pcgAcK(i) = 0: NEXT
    pcgAcN = 0
END SUB

FUNCTION pcAttachFind& (f AS LONG, kind AS LONG, m AS LONG, b AS LONG, dx AS DOUBLE, dy AS DOUBLE)
    DIM i AS LONG, s AS LONG, mi AS LONG, bi AS LONG, ncls AS LONG, ma AS LONG, ba AS LONG
    DIM mcl AS LONG, mAnc AS LONG, o AS LONG, bAnc AS LONG, mk AS STRING
    mk = pcgFMk(f)
    FOR i = 1 TO LEN(mk) STEP 5
        IF ASC(mk, i) = kind THEN
            s = pcU32(mk, i)
            mi = pcCov(f, s + pcU16(pcgFData(f), s + 2), m)
            IF mi >= 0 THEN
                bi = pcCov(f, s + pcU16(pcgFData(f), s + 4), b)
                IF bi >= 0 THEN
                    ncls = pcU16(pcgFData(f), s + 6)
                    ma = s + pcU16(pcgFData(f), s + 8): ba = s + pcU16(pcgFData(f), s + 10)
                    mcl = pcU16(pcgFData(f), ma + 2 + mi * 4)
                    mAnc = ma + pcU16(pcgFData(f), ma + 4 + mi * 4)
                    o = pcU16(pcgFData(f), ba + 2 + (bi * ncls + mcl) * 2)
                    IF o > 0 AND mcl < ncls THEN
                        bAnc = ba + o
                        dx = pcS16(pcgFData(f), bAnc + 2) - pcS16(pcgFData(f), mAnc + 2)
                        dy = pcS16(pcgFData(f), bAnc + 4) - pcS16(pcgFData(f), mAnc + 4)
                        pcAttachFind& = -1: EXIT FUNCTION
                    END IF
                END IF
            END IF
        END IF
    NEXT
    dx = 0: dy = 0: pcAttachFind& = 0
END FUNCTION

'-------------------------------------------------------------------------------
' Text into glyphs
'-------------------------------------------------------------------------------

SUB pcShapeSlots (n AS LONG)
    IF n <= UBOUND(pcgCp) THEN EXIT SUB
    n = n + 64
    REDIM pcgCp(n) AS LONG, pcgCb(n) AS LONG, pcgGId(n) AS LONG, pcgGX(n) AS DOUBLE
    REDIM pcgGY(n) AS DOUBLE, pcgGA(n) AS DOUBLE, pcgGM(n) AS LONG, pcgBrk(n) AS LONG
END SUB

' Thai letters for the placement of marks.
FUNCTION pcThaiTall& (cp AS LONG)
    pcThaiTall& = (cp = &HE1B OR cp = &HE1D OR cp = &HE1F OR cp = &HE2C)
END FUNCTION

FUNCTION pcThaiUpper& (cp AS LONG)
    pcThaiUpper& = (cp = &HE31 OR (cp >= &HE34 AND cp <= &HE37) OR (cp >= &HE47 AND cp <= &HE4E))
END FUNCTION

FUNCTION pcThaiVowelUp& (cp AS LONG)
    pcThaiVowelUp& = (cp = &HE31 OR (cp >= &HE34 AND cp <= &HE37) OR cp = &HE47 OR cp = &HE4D)
END FUNCTION

' Shapes text in the current font into pcgCN glyphs: code point, byte, glyph,
' x (from the start of the text) and y of its origin, advance, mark; all in
' font units. Returns the width in font units.
FUNCTION pcShape# (s AS STRING)
    DIM f AS LONG, n AS LONG, i AS LONG, nx AS LONG, cp AS LONG, raw AS LONG, pn AS DOUBLE
    DIM bs AS LONG, pm AS LONG, dx AS DOUBLE, dy AS DOUBLE, placed AS LONG, j AS LONG, am AS LONG
    DIM k AS LONG, nk AS LONG, vx AS DOUBLE, vy AS DOUBLE, x0 AS DOUBLE, y0 AS DOUBLE, x1 AS DOUBLE, y1 AS DOUBLE
    DIM ax0 AS DOUBLE, ay0 AS DOUBLE, ax1 AS DOUBLE, ay1 AS DOUBLE, gap AS DOUBLE, top AS DOUBLE, mode AS LONG
    DIM bx0 AS DOUBLE, by0 AS DOUBLE, bx1 AS DOUBLE, by1 AS DOUBLE, upper AS LONG, hasUp AS LONG, pu AS LONG
    f = pcgFont
    pcShapeSlots LEN(s) + 2
    raw = (f = 13 OR f = 14)
    n = 0: i = 1
    DO WHILE i <= LEN(s)
        n = n + 1
        IF raw THEN cp = ASC(s, i): nx = i + 1 ELSE cp = pcUtf8(s, i, nx)
        pcgCp(n) = cp: pcgCb(n) = i: i = nx
    LOOP
    pcgCb(n + 1) = LEN(s) + 1: pcgCp(n + 1) = 0: pcgCp(0) = 0
    pcgCN = n
    pn = 0
    IF pcgFType(f) = 1 THEN
        FOR i = 1 TO n
            IF raw THEN j = pcgCp(i) ELSE j = pcWinAnsi(pcgCp(i))
            IF j >= 0 THEN
                IF pcStdWidth(f, j) = 0 AND NOT raw THEN j = 63
            END IF
            pcgGId(i) = j: pcgGY(i) = 0: pcgGM(i) = 0: pcgGX(i) = pn
            IF j >= 0 THEN pcgGA(i) = pcStdWidth(f, j) ELSE pcgGA(i) = 0
            pn = pn + pcgGA(i)
        NEXT
        pcShape# = pn: EXIT FUNCTION
    END IF
    mode = pcgFMode(f)
    FOR i = 1 TO n
        cp = pcgCp(i)
        SELECT CASE cp
            CASE 0 TO 8, 10 TO 31, &H200B TO &H200D, &HFEFF&, &HAD: pcgGId(i) = -1
            CASE 9: pcgGId(i) = pcGid(f, 32)
            CASE ELSE: pcgGId(i) = pcGid(f, cp)
        END SELECT
        IF pcgGId(i) >= 0 THEN
            IF pcgFGdef(f) THEN pcgGM(i) = (pcGClass(f, pcgGId(i)) = 3) ELSE pcgGM(i) = pcCpMark(cp)
            IF pcgGM(i) = 0 AND pcCpMark(cp) AND pcAdv(f, pcgGId(i)) = 0 THEN pcgGM(i) = -1
        ELSE
            pcgGM(i) = 0
        END IF
    NEXT
    j = 0: k = 0
    FOR i = 1 TO n
        IF pcgCp(i) >= &HE00 AND pcgCp(i) <= &HE7F THEN j = -1 ELSE IF pcgCp(i) >= &H300 THEN k = -1
    NEXT
    IF j AND LEN(pcgFGs(f)) > 0 THEN pcSubstitute f, pcgFGs(f), pcgFGm(f)
    IF k AND LEN(pcgFGl(f)) > 0 THEN pcSubstitute f, pcgFGl(f), pcgFGn(f)
    IF (j OR k) AND (LEN(pcgFGs(f)) > 0 OR LEN(pcgFGl(f)) > 0) THEN
        FOR i = 1 TO n
            IF pcgGId(i) >= 0 AND pcgFGdef(f) <> 0 THEN pcgGM(i) = (pcGClass(f, pcgGId(i)) = 3) OR (pcgGM(i) AND pcCpMark(pcgCp(i)))
        NEXT
    END IF
    IF mode = 2 THEN pcThaiPua f
    gap = pcgFUpm(f) * 0.04
    bs = 0: pm = 0
    FOR i = 1 TO n
        pcgGY(i) = 0: pcgGX(i) = pn: pcgGA(i) = 0
        IF pcgGId(i) < 0 THEN _CONTINUE
        IF NOT pcgGM(i) THEN
            pcgGA(i) = pcAdv(f, pcgGId(i)): pn = pn + pcgGA(i)
            bs = i: pm = 0: pu = 0: hasUp = 0
            _CONTINUE
        END IF
        cp = pcgCp(i): placed = 0
        upper = pcThaiUpper(cp)
        ' is the cluster followed by sara am (its nikhahit goes under the tone mark)?
        am = 0
        IF cp >= &HE48 AND cp <= &HE4B AND hasUp = 0 THEN
            j = i + 1
            DO WHILE j <= n
                IF NOT pcgGM(j) THEN EXIT DO
                j = j + 1
            LOOP
            IF j <= n THEN
                IF pcgCp(j) = &HE33 THEN am = j
            END IF
        END IF
        IF mode = 1 AND bs > 0 THEN
            IF pm > 0 THEN
                IF pcAttach(f, 6, pcgGId(i), pcgGId(pm), dx, dy) THEN
                    pcgGX(i) = pcgGX(pm) + dx: pcgGY(i) = pcgGY(pm) + dy: placed = -1
                END IF
            END IF
            IF placed = 0 AND am > 0 THEN
                nk = pcGid(f, &HE4D)
                IF nk > 0 THEN
                    IF pcAttach(f, 4, nk, pcgGId(bs), vx, vy) THEN
                        IF pcAttach(f, 6, pcgGId(i), nk, dx, dy) THEN
                            pcgGX(i) = pcgGX(bs) + vx + dx: pcgGY(i) = pcgGY(bs) + vy + dy: placed = -1
                        END IF
                    END IF
                END IF
            END IF
            IF placed = 0 THEN
                IF pcAttach(f, 4, pcgGId(i), pcgGId(bs), dx, dy) THEN
                    pcgGX(i) = pcgGX(bs) + dx: pcgGY(i) = pcgGY(bs) + dy: placed = -1
                    IF am > 0 THEN
                        ' no MarkToMark for the nikhahit: lift the tone mark above sara am
                        IF pcGlyphBox(f, pcgGId(am), ax0, ay0, ax1, ay1) AND pcGlyphBox(f, pcgGId(i), x0, y0, x1, y1) THEN
                            IF y0 + pcgGY(i) < ay1 + gap THEN pcgGY(i) = ay1 + gap - y0
                        END IF
                    END IF
                END IF
            END IF
        END IF
        IF placed = 0 AND mode = 3 AND bs > 0 AND cp >= &HE31 AND cp <= &HE4E THEN
            ' no GPOS and no shifted glyphs: stack the marks by the boxes of the glyphs
            dx = 0: dy = 0
            IF pcGlyphBox(f, pcgGId(i), x0, y0, x1, y1) AND pcGlyphBox(f, pcgGId(bs), bx0, by0, bx1, by1) THEN
                IF upper THEN
                    IF pu > 0 THEN
                        top = pcgGY(pu) + pcGlyphTop(f, pcgGId(pu))
                    ELSE
                        top = by1
                        IF pcThaiTall(pcgCp(bs)) THEN top = pcGlyphTop(f, pcGid(f, &HE01))
                    END IF
                    IF am > 0 THEN
                        IF pcGlyphBox(f, pcgGId(am), ax0, ay0, ax1, ay1) THEN
                            IF ay1 > top THEN top = ay1
                        END IF
                    END IF
                    dy = top + gap - y0
                    IF pcThaiTall(pcgCp(bs)) THEN dx = -(bx1 - bx0) * 0.3
                ELSEIF pcgCp(bs) = &HE0E OR pcgCp(bs) = &HE0F THEN
                    dy = by0 - gap - y1
                END IF
            END IF
            pcgGX(i) = pn + dx: pcgGY(i) = dy: placed = -1
        END IF
        IF placed = 0 THEN
            pcgGX(i) = pn: pcgGA(i) = pcAdv(f, pcgGId(i)): pn = pn + pcgGA(i)
        END IF
        IF pcThaiVowelUp(cp) THEN hasUp = -1
        IF upper THEN pu = i
        pm = i
    NEXT
    pcShape# = pn
END FUNCTION

' The top of the outline of glyph g.
FUNCTION pcGlyphTop# (f AS LONG, g AS LONG)
    DIM x0 AS DOUBLE, y0 AS DOUBLE, x1 AS DOUBLE, y1 AS DOUBLE
    IF pcGlyphBox(f, g, x0, y0, x1, y1) THEN pcGlyphTop# = y1 ELSE pcGlyphTop# = 0
END FUNCTION

' Fonts without GPOS that have the shifted Thai marks at U+F700-F71A (as the
' fonts of Windows had): the marks and letters that fit each other.
SUB pcThaiPua (f AS LONG)
    DIM i AS LONG, j AS LONG, b AS LONG, cp AS LONG, hasUp AS LONG, hasLow AS LONG, nxt AS LONG, alt AS LONG, g AS LONG
    i = 1
    DO WHILE i <= pcgCN
        b = pcgCp(i)
        IF b >= &HE01 AND b <= &HE2E THEN
            hasUp = 0: hasLow = 0: j = i + 1
            DO WHILE j <= pcgCN
                IF NOT pcCpMark(pcgCp(j)) THEN EXIT DO
                IF pcThaiVowelUp(pcgCp(j)) THEN hasUp = -1
                IF pcgCp(j) >= &HE38 AND pcgCp(j) <= &HE3A THEN hasLow = -1
                j = j + 1
            LOOP
            nxt = 0
            IF j <= pcgCN THEN nxt = pcgCp(j)
            IF nxt = &HE33 THEN hasUp = -1
            IF hasLow AND b = &HE0D THEN pcPuaSet f, i, &HF70F&
            IF hasLow AND b = &HE10 THEN pcPuaSet f, i, &HF700&
            FOR g = i + 1 TO j - 1
                cp = pcgCp(g): alt = 0
                IF pcThaiTall(b) THEN
                    SELECT CASE cp
                        CASE &HE31: alt = &HF710&
                        CASE &HE34 TO &HE37: alt = &HF701& + cp - &HE34
                        CASE &HE47: alt = &HF712&
                        CASE &HE4D: alt = &HF711&
                        CASE &HE48 TO &HE4C
                            IF hasUp THEN alt = &HF713& + cp - &HE48 ELSE alt = &HF705& + cp - &HE48
                    END SELECT
                ELSE
                    IF cp >= &HE48 AND cp <= &HE4C AND hasUp = 0 THEN alt = &HF70A& + cp - &HE48
                END IF
                IF (b = &HE0E OR b = &HE0F) AND cp >= &HE38 AND cp <= &HE3A THEN alt = &HF718& + cp - &HE38
                IF alt THEN pcPuaSet f, g, alt
            NEXT
            i = j
        ELSE
            i = i + 1
        END IF
    LOOP
END SUB

SUB pcPuaSet (f AS LONG, i AS LONG, alt AS LONG)
    DIM g AS LONG
    g = pcGid(f, alt)
    IF g > 0 THEN pcgGId(i) = g
END SUB

'-------------------------------------------------------------------------------
' GSUB: the glyph substitutions of the feature ccmp (single substitutions, alone
' or in chained contexts), such as the Thai letters that lose their tail above
' a vowel below, or the tone marks that move up over a vowel
'-------------------------------------------------------------------------------

' The offsets of the GSUB lookups of the feature ccmp of the scripts (tags
' separated by spaces; the first one found counts), 4 bytes each, in lookup order.
FUNCTION pcSubstLookups$ (f AS LONG, scripts AS STRING)
    DIM g AS LONG, ln AS LONG, fl AS LONG, ll AS LONG, sl AS LONG, nf AS LONG, nl AS LONG, i AS LONG, rec AS LONG
    DIM fo AS LONG, cnt AS LONG, k AS LONG, li AS LONG, want AS STRING, r AS STRING, ns AS LONG, so AS LONG
    DIM ls AS LONG, fi AS LONG, tg AS STRING, sp AS LONG, found AS LONG
    g = pcTab(f, "GSUB", ln)
    pcSubstLookups$ = ""
    IF g < 0 THEN EXIT FUNCTION
    sl = g + pcU16(pcgFData(f), g + 4): fl = g + pcU16(pcgFData(f), g + 6): ll = g + pcU16(pcgFData(f), g + 8)
    nf = pcU16(pcgFData(f), fl): nl = pcU16(pcgFData(f), ll): ns = pcU16(pcgFData(f), sl)
    IF nl = 0 THEN EXIT FUNCTION
    want = STRING$(nl, 0)
    found = 0
    FOR sp = 1 TO LEN(scripts) STEP 5
        tg = LEFT$(MID$(scripts, sp, 4) + "    ", 4)
        FOR i = 0 TO ns - 1
            rec = sl + 2 + 6 * i
            IF MID$(pcgFData(f), rec + 1, 4) = tg AND found = 0 THEN
                so = sl + pcU16(pcgFData(f), rec + 4)
                IF pcU16(pcgFData(f), so) THEN
                    found = -1
                    ls = so + pcU16(pcgFData(f), so)
                    cnt = pcU16(pcgFData(f), ls + 4)
                    FOR k = -1 TO cnt - 1
                        IF k < 0 THEN fi = pcU16(pcgFData(f), ls + 2) ELSE fi = pcU16(pcgFData(f), ls + 6 + 2 * k)
                        IF fi < nf THEN
                            rec = fl + 2 + 6 * fi
                            IF MID$(pcgFData(f), rec + 1, 4) = "ccmp" THEN
                                fo = fl + pcU16(pcgFData(f), rec + 4)
                                FOR li = 0 TO pcU16(pcgFData(f), fo + 2) - 1
                                    IF pcU16(pcgFData(f), fo + 4 + 2 * li) < nl THEN ASC(want, pcU16(pcgFData(f), fo + 4 + 2 * li) + 1) = 1
                                NEXT
                            END IF
                        END IF
                    NEXT
                END IF
            END IF
        NEXT
    NEXT
    r = ""
    FOR li = 0 TO nl - 1
        IF ASC(want, li + 1) THEN r = r + pcBE32(ll + pcU16(pcgFData(f), ll + 2 + 2 * li))
    NEXT
    pcSubstLookups$ = r
END FUNCTION

' The type of a lookup and its subtables (offsets, through Extension lookups).
FUNCTION pcLookupSubs& (f AS LONG, lo AS LONG, extType AS LONG, subs AS STRING)
    DIM typ AS LONG, n AS LONG, s AS LONG, so AS LONG, t AS LONG
    typ = pcU16(pcgFData(f), lo): n = pcU16(pcgFData(f), lo + 4)
    subs = "": extType = typ
    FOR s = 0 TO n - 1
        so = lo + pcU16(pcgFData(f), lo + 6 + 2 * s)
        IF typ = 7 THEN t = pcU16(pcgFData(f), so + 2): so = so + pcU32(pcgFData(f), so + 4): extType = t
        subs = subs + pcBE32(so)
    NEXT
    pcLookupSubs& = pcU16(pcgFData(f), lo + 2)
END FUNCTION

' -1 when a lookup with flag fl looks past glyph g.
FUNCTION pcSkip& (f AS LONG, fl AS LONG, g AS LONG)
    DIM c AS LONG, mt AS LONG
    pcSkip& = 0
    IF g < 0 THEN pcSkip& = -1: EXIT FUNCTION
    IF pcgFGdef(f) = 0 THEN EXIT FUNCTION
    c = pcGClass(f, g)
    IF (fl AND 2) <> 0 AND c = 1 THEN pcSkip& = -1
    IF (fl AND 4) <> 0 AND c = 2 THEN pcSkip& = -1
    IF (fl AND 8) <> 0 AND c = 3 THEN pcSkip& = -1
    mt = _SHR(fl, 8) AND 255
    IF mt > 0 AND c = 3 AND pcgFMac(f) > 0 THEN
        IF pcClassOf(f, pcgFMac(f), g) <> mt THEN pcSkip& = -1
    END IF
END FUNCTION

' The glyph after glyph i (forward dir 1, backward -1) that lookup flag fl does not skip; 0 when none.
FUNCTION pcNextG& (f AS LONG, fl AS LONG, i AS LONG, dir AS LONG)
    DIM j AS LONG
    j = i + dir
    DO WHILE j >= 1 AND j <= pcgCN
        IF NOT pcSkip(f, fl, pcgGId(j)) THEN pcNextG& = j: EXIT FUNCTION
        j = j + dir
    LOOP
    pcNextG& = 0
END FUNCTION

' Applies the ccmp lookups to the glyphs of the text.
' For each lookup, a bitmap of the glyphs a subtable can start at, so that most glyphs
' are passed over without reading the tables.
FUNCTION pcLookupMaps$ (f AS LONG, lookups AS STRING)
    DIM k AS LONG, lo AS LONG, typ AS LONG, subs AS STRING, s AS LONG, t AS LONG, m AS STRING, r AS STRING
    DIM fmt AS LONG, nb AS LONG, fl AS LONG
    r = ""
    FOR k = 1 TO LEN(lookups) STEP 4
        lo = pcU32(lookups, k - 1)
        fl = pcLookupSubs(f, lo, typ, subs)
        m = STRING$(pcgFNumG(f) \ 8 + 1, 0)
        FOR s = 1 TO LEN(subs) STEP 4
            t = pcU32(subs, s - 1)
            fmt = pcU16(pcgFData(f), t)
            IF typ = 1 OR (typ = 6 AND fmt < 3) THEN
                pcCovSet f, t + pcU16(pcgFData(f), t + 2), m
            ELSEIF typ = 6 AND fmt = 3 THEN
                nb = pcU16(pcgFData(f), t + 2)
                IF pcU16(pcgFData(f), t + 4 + 2 * nb) > 0 THEN pcCovSet f, t + pcU16(pcgFData(f), t + 4 + 2 * nb + 2), m
            END IF
        NEXT
        r = r + m
    NEXT
    pcLookupMaps$ = r
END FUNCTION

SUB pcCovSet (f AS LONG, t AS LONG, m AS STRING)
    DIM n AS LONG, i AS LONG, g AS LONG, a AS LONG, b AS LONG
    n = pcU16(pcgFData(f), t + 2)
    IF pcU16(pcgFData(f), t) = 1 THEN
        FOR i = 0 TO n - 1
            g = pcU16(pcgFData(f), t + 4 + 2 * i)
            IF g < pcgFNumG(f) THEN ASC(m, g \ 8 + 1) = ASC(m, g \ 8 + 1) OR _SHL(1, g AND 7)
        NEXT
    ELSE
        FOR i = 0 TO n - 1
            a = pcU16(pcgFData(f), t + 4 + 6 * i): b = pcU16(pcgFData(f), t + 6 + 6 * i)
            IF b >= pcgFNumG(f) THEN b = pcgFNumG(f) - 1
            FOR g = a TO b
                ASC(m, g \ 8 + 1) = ASC(m, g \ 8 + 1) OR _SHL(1, g AND 7)
            NEXT
        NEXT
    END IF
END SUB

SUB pcSubstitute (f AS LONG, lookups AS STRING, maps AS STRING)
    DIM k AS LONG, lo AS LONG, fl AS LONG, typ AS LONG, subs AS STRING, i AS LONG, s AS LONG, ng AS LONG
    DIM mb AS LONG, ms AS LONG, g AS LONG, hit AS LONG
    ms = pcgFNumG(f) \ 8 + 1
    FOR k = 1 TO LEN(lookups) STEP 4
        mb = (k \ 4) * ms
        hit = 0
        FOR i = 1 TO pcgCN
            g = pcgGId(i)
            IF g >= 0 AND g < pcgFNumG(f) THEN
                IF ASC(maps, mb + g \ 8 + 1) AND _SHL(1, g AND 7) THEN hit = -1: EXIT FOR
            END IF
        NEXT
        IF hit = 0 THEN _CONTINUE
        lo = pcU32(lookups, k - 1)
        fl = pcLookupSubs(f, lo, typ, subs)
        IF typ = 1 OR typ = 6 THEN
            FOR i = 1 TO pcgCN
                g = pcgGId(i)
                IF g < 0 OR g >= pcgFNumG(f) THEN _CONTINUE
                IF (ASC(maps, mb + g \ 8 + 1) AND _SHL(1, g AND 7)) = 0 THEN _CONTINUE
                IF NOT pcSkip(f, fl, pcgGId(i)) THEN
                    FOR s = 1 TO LEN(subs) STEP 4
                        IF typ = 1 THEN
                            IF pcSingle(f, pcU32(subs, s - 1), pcgGId(i), ng) THEN pcgGId(i) = ng: EXIT FOR
                        ELSE
                            IF pcChain(f, pcU32(subs, s - 1), fl, i) THEN EXIT FOR
                        END IF
                    NEXT
                END IF
            NEXT
        END IF
    NEXT
END SUB

' A single substitution of glyph g by the subtable at t: -1 and the new glyph in ng.
FUNCTION pcSingle& (f AS LONG, t AS LONG, g AS LONG, ng AS LONG)
    DIM ci AS LONG
    pcSingle& = 0
    ci = pcCov(f, t + pcU16(pcgFData(f), t + 2), g)
    IF ci < 0 THEN EXIT FUNCTION
    IF pcU16(pcgFData(f), t) = 1 THEN
        ng = (g + pcS16(pcgFData(f), t + 4)) AND 65535
    ELSE
        IF ci >= pcU16(pcgFData(f), t + 4) THEN EXIT FUNCTION
        ng = pcU16(pcgFData(f), t + 6 + 2 * ci)
    END IF
    IF ng >= pcgFNumG(f) THEN EXIT FUNCTION
    pcSingle& = -1
END FUNCTION

' Applies lookup number li (of the GSUB lookup list) at glyph i: its single substitutions.
SUB pcApplyAt (f AS LONG, li AS LONG, i AS LONG)
    DIM g AS LONG, ln AS LONG, ll AS LONG, lo AS LONG, typ AS LONG, subs AS STRING, s AS LONG, ng AS LONG, fl AS LONG
    IF i < 1 OR i > pcgCN THEN EXIT SUB
    IF pcgGId(i) < 0 THEN EXIT SUB
    g = pcTab(f, "GSUB", ln): ll = g + pcU16(pcgFData(f), g + 8)
    IF li >= pcU16(pcgFData(f), ll) THEN EXIT SUB
    lo = ll + pcU16(pcgFData(f), ll + 2 + 2 * li)
    fl = pcLookupSubs(f, lo, typ, subs)
    IF typ <> 1 THEN EXIT SUB
    FOR s = 1 TO LEN(subs) STEP 4
        IF pcSingle(f, pcU32(subs, s - 1), pcgGId(i), ng) THEN pcgGId(i) = ng: EXIT SUB
    NEXT
END SUB

' A chained context substitution (formats 2 and 3) at glyph i; -1 when it applied.
FUNCTION pcChain& (f AS LONG, t AS LONG, fl AS LONG, i AS LONG)
    DIM fmt AS LONG, nb AS LONG, ni AS LONG, na AS LONG, ns AS LONG, p AS LONG, k AS LONG, j AS LONG
    DIM pos2(0 TO 31) AS LONG, ok AS LONG, cbt AS LONG, cin AS LONG, cla AS LONG, setOff AS LONG
    DIM nr AS LONG, r AS LONG, ro AS LONG, cl AS LONG, sq AS LONG
    fmt = pcU16(pcgFData(f), t)
    pcChain& = 0
    IF fmt = 3 THEN
        nb = pcU16(pcgFData(f), t + 2): p = t + 4 + 2 * nb
        ni = pcU16(pcgFData(f), p): p = p + 2 + 2 * ni
        na = pcU16(pcgFData(f), p): p = p + 2 + 2 * na
        ns = pcU16(pcgFData(f), p)
        IF ni = 0 OR ni > 31 THEN EXIT FUNCTION
        ' input
        j = i
        FOR k = 0 TO ni - 1
            IF k > 0 THEN j = pcNextG(f, fl, j, 1)
            IF j = 0 THEN EXIT FUNCTION
            IF pcCov(f, t + pcU16(pcgFData(f), t + 4 + 2 * nb + 2 + 2 * k), pcgGId(j)) < 0 THEN EXIT FUNCTION
            pos2(k) = j
        NEXT
        ' backtrack, the nearest first
        j = i
        FOR k = 0 TO nb - 1
            j = pcNextG(f, fl, j, -1)
            IF j = 0 THEN EXIT FUNCTION
            IF pcCov(f, t + pcU16(pcgFData(f), t + 4 + 2 * k), pcgGId(j)) < 0 THEN EXIT FUNCTION
        NEXT
        ' lookahead
        j = pos2(ni - 1)
        FOR k = 0 TO na - 1
            j = pcNextG(f, fl, j, 1)
            IF j = 0 THEN EXIT FUNCTION
            IF pcCov(f, t + pcU16(pcgFData(f), t + 4 + 2 * nb + 2 + 2 * ni + 2 + 2 * k), pcgGId(j)) < 0 THEN EXIT FUNCTION
        NEXT
        p = t + 4 + 2 * nb + 2 + 2 * ni + 2 + 2 * na + 2
        FOR k = 0 TO ns - 1
            r = pcU16(pcgFData(f), p + 4 * k)
            IF r < ni THEN pcApplyAt f, pcU16(pcgFData(f), p + 4 * k + 2), pos2(r)
        NEXT
        pcChain& = -1
    ELSEIF fmt = 2 THEN
        IF pcCov(f, t + pcU16(pcgFData(f), t + 2), pcgGId(i)) < 0 THEN EXIT FUNCTION
        cbt = t + pcU16(pcgFData(f), t + 4): cin = t + pcU16(pcgFData(f), t + 6): cla = t + pcU16(pcgFData(f), t + 8)
        cl = pcClassOf(f, cin, pcgGId(i))
        IF cl >= pcU16(pcgFData(f), t + 10) THEN EXIT FUNCTION
        setOff = pcU16(pcgFData(f), t + 12 + 2 * cl)
        IF setOff = 0 THEN EXIT FUNCTION
        setOff = t + setOff
        nr = pcU16(pcgFData(f), setOff)
        FOR r = 0 TO nr - 1
            ro = setOff + pcU16(pcgFData(f), setOff + 2 + 2 * r)
            ok = -1
            nb = pcU16(pcgFData(f), ro): p = ro + 2
            j = i
            FOR k = 0 TO nb - 1
                j = pcNextG(f, fl, j, -1)
                IF j = 0 THEN ok = 0: EXIT FOR
                IF pcClassOf(f, cbt, pcgGId(j)) <> pcU16(pcgFData(f), p + 2 * k) THEN ok = 0: EXIT FOR
            NEXT
            p = p + 2 * nb
            ni = pcU16(pcgFData(f), p): p = p + 2
            IF ni > 31 THEN ok = 0
            pos2(0) = i: j = i
            IF ok THEN
                FOR k = 1 TO ni - 1
                    j = pcNextG(f, fl, j, 1)
                    IF j = 0 THEN ok = 0: EXIT FOR
                    IF pcClassOf(f, cin, pcgGId(j)) <> pcU16(pcgFData(f), p + 2 * (k - 1)) THEN ok = 0: EXIT FOR
                    pos2(k) = j
                NEXT
            END IF
            p = p + 2 * (ni - 1)
            na = pcU16(pcgFData(f), p): p = p + 2
            IF ok THEN
                FOR k = 0 TO na - 1
                    j = pcNextG(f, fl, j, 1)
                    IF j = 0 THEN ok = 0: EXIT FOR
                    IF pcClassOf(f, cla, pcgGId(j)) <> pcU16(pcgFData(f), p + 2 * k) THEN ok = 0: EXIT FOR
                NEXT
            END IF
            p = p + 2 * na
            IF ok THEN
                ns = pcU16(pcgFData(f), p): p = p + 2
                FOR k = 0 TO ns - 1
                    sq = pcU16(pcgFData(f), p + 4 * k)
                    IF sq < ni THEN pcApplyAt f, pcU16(pcgFData(f), p + 4 * k + 2), pos2(sq)
                NEXT
                pcChain& = -1: EXIT FUNCTION
            END IF
        NEXT
    END IF
END FUNCTION

'-------------------------------------------------------------------------------
' Page content
'-------------------------------------------------------------------------------

' Adds an operator line to the page being written.
SUB pcOp (s AS STRING)
    pcgPC(pcgPage) = pcgPC(pcgPage) + s + CHR$(10)
END SUB

' At the start of a page's content nothing is set yet.
SUB pcEmitReset
    pcgEmFill = "0 0 0": pcgEmStroke = "0 0 0": pcgEmLW = "1": pcgEmDash = ""
END SUB

SUB pcSetFill (c AS STRING)
    IF c <> pcgEmFill THEN pcOp c + " rg": pcgEmFill = c
END SUB

SUB pcSetStroke
    DIM w AS STRING
    IF pcgLineCol <> pcgEmStroke THEN pcOp pcgLineCol + " RG": pcgEmStroke = pcgLineCol
    w = pcN(pcgLW)
    IF w <> pcgEmLW THEN pcOp w + " w": pcgEmLW = w
    IF pcgDash <> pcgEmDash THEN
        IF LEN(pcgDash) THEN pcOp "[" + pcgDash + "] 0 d" ELSE pcOp "[] 0 d"
        pcgEmDash = pcgDash
    END IF
END SUB

' PDF coordinates (points from the bottom-left) of a point in points from the top-left.
FUNCTION pcPY# (yTop AS DOUBLE)
    pcPY# = pcgPH(pcgPage) - yTop
END FUNCTION

' The height of a line of text in points, and where its baseline is below its top.
FUNCTION pcLineH#
    pcLineH# = pcgSize * pcgLS
END FUNCTION

FUNCTION pcBaseOff#
    DIM a AS DOUBLE, d AS DOUBLE
    a = pcgFAsc(pcgFont): d = pcgFDesc(pcgFont)
    pcBaseOff# = (pcLineH - (a - d) * pcgSize) / 2 + a * pcgSize
END FUNCTION

' Draws the glyphs of the last pcShape with their origin at x (points from the
' left) on the baseline yb (PDF y); extra points after every space.
SUB pcDrawGlyphs (x AS DOUBLE, yb AS DOUBLE, extra AS DOUBLE)
    DIM f AS LONG, i AS LONG, sc AS DOUBLE, ob AS STRING, hx AS STRING, pn AS DOUBLE, ex AS DOUBLE
    DIM target AS DOUBLE, adj AS DOUBLE, rise AS DOUBLE, dy AS DOUBLE, w AS DOUBLE, lim AS DOUBLE, g AS LONG
    DIM cid AS LONG, one AS DOUBLE
    f = pcgFont
    IF pcgCN = 0 THEN EXIT SUB
    pcgFUsed(f) = -1
    sc = 1000 / pcgFUpm(f)
    pcSetFill pcgTextCol
    lim = pcgFSpace(f) * 0.4
    IF lim < 20 THEN lim = 80
    ob = "BT /F" + pcI(f) + " " + pcN(pcgSize) + " Tf " + pcN(x) + " " + pcN(yb) + " Td ["
    hx = "": pn = 0: ex = 0: rise = 0
    FOR i = 1 TO pcgCN
        g = pcgGId(i)
        IF g >= 0 THEN
            target = pcgGX(i) * sc + ex
            adj = target - pn
            IF ABS(adj) > 0.0005 THEN
                IF LEN(hx) THEN ob = ob + "<" + hx + ">": hx = ""
                adj = -adj
                DO WHILE ABS(adj) > lim
                    IF adj > 0 THEN one = lim ELSE one = -lim
                    ob = ob + " " + pcN(one) + " ": adj = adj - one
                LOOP
                ob = ob + " " + pcN(adj) + " "
                pn = target
            END IF
            dy = pcgGY(i) * pcgSize / pcgFUpm(f)
            IF ABS(dy - rise) > 0.0005 THEN
                IF LEN(hx) THEN ob = ob + "<" + hx + ">": hx = ""
                ob = ob + "] TJ " + pcN(dy) + " Ts [": rise = dy
            END IF
            IF pcgFType(f) = 1 THEN
                hx = hx + RIGHT$("0" + HEX$(g), 2)
                w = pcStdWidth(f, g)
            ELSE
                hx = hx + pcHex4(g)
                w = INT(pcAdv(f, g) * sc + 0.5)
                cid = g * 4 + 1
                IF CVL(MID$(pcgFMap(f), cid, 4)) = 0 THEN MID$(pcgFMap(f), cid, 4) = MKL$(pcgCp(i))
            END IF
            pn = pn + w
        END IF
        IF pcgCp(i) = 32 AND extra <> 0 THEN ex = ex + extra * 1000 / pcgSize
    NEXT
    IF LEN(hx) THEN ob = ob + "<" + hx + ">"
    ob = ob + "] TJ"
    IF rise <> 0 THEN ob = ob + " 0 Ts"
    pcOp ob + " ET"
END SUB

' The width of text in the current font, in points.
FUNCTION pcWidthPt# (s AS STRING)
    pcWidthPt# = pcShape(s) * pcgSize / pcgFUpm(pcgFont)
END FUNCTION

' Draws one line of text: its top at yTop, between x and x + w, aligned (0 left,
' 1 center, 2 right, 3 justify; last: the last line of a paragraph is not justified).
SUB pcDrawLine (x AS DOUBLE, yTop AS DOUBLE, w AS DOUBLE, s AS STRING, al AS LONG, last AS LONG)
    DIM lw AS DOUBLE, xs AS DOUBLE, sp AS LONG, i AS LONG, extra AS DOUBLE
    IF LEN(s) = 0 THEN EXIT SUB
    lw = pcShape(s) * pcgSize / pcgFUpm(pcgFont)
    xs = x: extra = 0
    SELECT CASE al
        CASE 1: xs = x + (w - lw) / 2
        CASE 2: xs = x + w - lw
        CASE 3
            IF NOT last THEN
                FOR i = 1 TO pcgCN
                    IF pcgCp(i) = 32 THEN sp = sp + 1
                NEXT
                IF sp > 0 AND w > lw THEN extra = (w - lw) / sp
            END IF
    END SELECT
    pcDrawGlyphs xs, pcPY(yTop + pcBaseOff), extra
END SUB

'-------------------------------------------------------------------------------
' Lines of text
'-------------------------------------------------------------------------------

' Where a line may be broken before code point i of the last pcShape:
' 0 never, 1 between words, 2 between Thai letters, 3 anywhere (a long word).
FUNCTION pcBreakAt& (i AS LONG)
    DIM a AS LONG, b AS LONG, c AS LONG, ta AS LONG, tb AS LONG
    a = pcgCp(i - 1): b = pcgCp(i)
    IF i < pcgCN THEN c = pcgCp(i + 1) ELSE c = 0
    pcBreakAt& = 0
    IF b = 32 OR b = 9 THEN EXIT FUNCTION
    IF a = 32 OR a = 9 OR a = &H200B OR b = &H200B THEN pcBreakAt& = 1: EXIT FUNCTION
    IF pcCpMark(b) OR (b >= &HE30 AND b <= &HE3A) OR b = &HE45 OR b = &HE46 OR b = &HE2F THEN EXIT FUNCTION
    IF a >= &HE40 AND a <= &HE44 THEN EXIT FUNCTION
    IF b = 44 OR b = 46 OR b = 41 OR b = 33 OR b = 63 OR b = 58 OR b = 59 OR b = 93 OR b = 125 THEN EXIT FUNCTION
    IF a = 45 OR a = 47 THEN pcBreakAt& = 1: EXIT FUNCTION
    ta = (a >= &HE00 AND a <= &HE7F): tb = (b >= &HE00 AND b <= &HE7F)
    IF a >= &H2E80 OR b >= &H2E80 THEN pcBreakAt& = 1: EXIT FUNCTION
    IF ta AND tb THEN
        IF b >= &HE40 AND b <= &HE44 THEN pcBreakAt& = 1: EXIT FUNCTION
        IF a = &HE30 OR a = &HE33 OR a = &HE46 OR a = &HE2F THEN pcBreakAt& = 1: EXIT FUNCTION
        IF b >= &HE01 AND b <= &HE2E THEN
            IF (pcThaiUpper(c) AND c <> &HE4C) OR (c >= &HE38 AND c <= &HE3A) OR c = &HE32 OR c = &HE30 OR c = &HE33 THEN
                ' a consonant with its vowel starts a syllable, unless it is the second of a cluster
                IF a = &HE2B OR (a = &HE2D AND b = &HE22) THEN pcBreakAt& = 2: EXIT FUNCTION
                IF (b = &HE23 OR b = &HE25 OR b = &HE27) AND INSTR(CHR$(1) + CHR$(2) + CHR$(4) + CHR$(21) + CHR$(27) + CHR$(30) + CHR$(28) + CHR$(31), CHR$(a - &HE00)) > 0 THEN pcBreakAt& = 2: EXIT FUNCTION
                pcBreakAt& = 1: EXIT FUNCTION
            END IF
        END IF
        pcBreakAt& = 2: EXIT FUNCTION
    END IF
    IF ta OR tb THEN pcBreakAt& = 1: EXIT FUNCTION
    pcBreakAt& = 3
END FUNCTION

' Wraps text (UTF-8, CHR$(10) between paragraphs) to lines of at most maxW
' points in the current font: pcgLine(1 TO pcgLineN), pcgLineLast (the last
' line of a paragraph), pcgLineOff (the byte of text where the line starts).
SUB pcWrap (s AS STRING, maxW AS DOUBLE)
    DIM p AS LONG, q AS LONG, para AS STRING, n AS LONG, i AS LONG, st AS LONG, sc AS DOUBLE
    DIM b1 AS LONG, b2 AS LONG, b3 AS LONG, k AS LONG, cut AS LONG, e AS LONG, over AS LONG, w AS DOUBLE
    DIM t AS STRING, poff AS LONG
    REDIM pn(0) AS DOUBLE
    pcgLineN = 0
    t = s
    p = 1
    DO
        q = INSTR(p, t, CHR$(10))
        IF q THEN para = MID$(t, p, q - p) ELSE para = MID$(t, p)
        poff = p
        IF RIGHT$(para, 1) = CHR$(13) THEN para = LEFT$(para, LEN(para) - 1)
        IF LEN(para) = 0 THEN
            pcAddLine "", -1, poff
        ELSE
            sc = pcgSize / pcgFUpm(pcgFont)
            sc = pcShape(para)
            sc = pcgSize / pcgFUpm(pcgFont)
            n = pcgCN
            REDIM pn(0 TO n) AS DOUBLE
            pn(0) = 0
            FOR i = 1 TO n
                pn(i) = pn(i - 1)
                IF pcgGId(i) >= 0 THEN
                    IF NOT (pcgGM(i) AND pcgGA(i) = 0) THEN pn(i) = pcgGX(i) + pcgGA(i)
                END IF
                IF i > 1 THEN pcgBrk(i) = pcBreakAt(i) ELSE pcgBrk(i) = 0
            NEXT
            st = 1
            DO WHILE st <= n
                b1 = 0: b2 = 0: b3 = 0: over = 0
                FOR i = st TO n
                    IF i > st THEN
                        k = pcgBrk(i)
                        IF k = 1 THEN b1 = i ELSE IF k = 2 THEN b2 = i ELSE IF k = 3 THEN b3 = i
                    END IF
                    IF pcgCp(i) <> 32 THEN
                        w = (pn(i) - pn(st - 1)) * sc
                        IF w > maxW + 0.001 AND i > st THEN over = i: EXIT FOR
                    END IF
                NEXT
                IF over = 0 THEN
                    cut = n + 1
                ELSE
                    cut = b1
                    IF cut = 0 THEN cut = b2
                    IF cut = 0 THEN cut = b3
                    IF cut = 0 THEN
                        cut = over
                        DO WHILE cut > st + 1 AND pcgGM(cut)
                            cut = cut - 1
                        LOOP
                    END IF
                END IF
                e = cut - 1
                DO WHILE e > st AND pcgCp(e) = 32
                    e = e - 1
                LOOP
                pcAddLine MID$(para, pcgCb(st), pcgCb(e + 1) - pcgCb(st)), (cut > n), poff + pcgCb(st) - 1
                st = cut
                DO WHILE st <= n AND pcgCp(st) = 32
                    st = st + 1
                LOOP
            LOOP
        END IF
        IF q = 0 THEN EXIT DO
        p = q + 1
    LOOP
END SUB

SUB pcAddLine (s AS STRING, last AS LONG, ofs AS LONG)
    pcgLineN = pcgLineN + 1
    IF pcgLineN > UBOUND(pcgLine) THEN REDIM _PRESERVE pcgLine(pcgLineN + 32) AS STRING, pcgLineLast(pcgLineN + 32) AS LONG, pcgLineOff(pcgLineN + 32) AS LONG
    pcgLine(pcgLineN) = s: pcgLineLast(pcgLineN) = last: pcgLineOff(pcgLineN) = ofs
END SUB

'-------------------------------------------------------------------------------
' Text
'-------------------------------------------------------------------------------

' The colour of text from now on: red, green, blue from 0 to 255.
SUB PdfTextColor (r AS DOUBLE, g AS DOUBLE, b AS DOUBLE)
    pcNeed: pcgTextCol = pcCol(r, g, b)
END SUB

' How PdfPrint, PdfTextBox, PdfText and the cells of tables line text up:
' "left" (the default), "center", "right" or "justify" (both edges straight;
' the last line of a paragraph stays on the left).
SUB PdfAlign (how AS STRING)
    pcNeed: pcgAlign = pcAlignOf(how)
END SUB

FUNCTION pcAlignOf& (how AS STRING)
    SELECT CASE LCASE$(LTRIM$(RTRIM$(how)))
        CASE "left", "l", "": pcAlignOf& = 0
        CASE "center", "centre", "c": pcAlignOf& = 1
        CASE "right", "r": pcAlignOf& = 2
        CASE "justify", "j", "justified": pcAlignOf& = 3
        CASE ELSE: pcFail "not an alignment: " + how
    END SELECT
END FUNCTION

' Where the lines of PdfTextBox go when they take less room than the box:
' "top" (the default), "middle" or "bottom".
SUB PdfVAlign (how AS STRING)
    pcNeed
    SELECT CASE LCASE$(LTRIM$(RTRIM$(how)))
        CASE "top", "t", "": pcgVAlign = 0
        CASE "middle", "center", "m", "c": pcgVAlign = 1
        CASE "bottom", "b": pcgVAlign = 2
        CASE ELSE: pcFail "PdfVAlign: not an alignment: " + how
    END SELECT
END SUB

' The height of a line as a multiple of the font size (1.25 by default).
SUB PdfLineSpacing (factor AS DOUBLE)
    pcNeed
    IF factor > 0 THEN pcgLS = factor
END SUB

' The height of a line of text in the current font and spacing.
FUNCTION PdfLineHeight#
    pcNeed: PdfLineHeight# = pcLineH / pcgK
END FUNCTION

' Moves the cursor of PdfPrint: x from the left edge, y from the top edge.
SUB PdfAt (x AS DOUBLE, y AS DOUBLE)
    pcNeedPage: pcgX = x * pcgK: pcgY = y * pcgK
END SUB

' Where the cursor of PdfPrint is.
FUNCTION PdfX#
    pcNeed: PdfX# = pcgX / pcgK
END FUNCTION

FUNCTION PdfY#
    pcNeed: PdfY# = pcgY / pcgK
END FUNCTION

' Moves the cursor down (up when h is less than 0).
SUB PdfSpace (h AS DOUBLE)
    pcNeedPage: pcgY = pcgY + h * pcgK
END SUB

' The width of text in the current font and size.
FUNCTION PdfTextWidth# (s AS STRING)
    pcNeed: PdfTextWidth# = pcWidthPt(s) / pcgK
END FUNCTION

' The height text takes when it is wrapped to width w.
FUNCTION PdfTextHeight# (w AS DOUBLE, s AS STRING)
    pcNeed
    pcWrap s, w * pcgK
    PdfTextHeight# = pcgLineN * pcLineH / pcgK
END FUNCTION

' Writes one line of text with its top at y. x is its left end; with
' PdfAlign "center" its middle, with "right" its right end. It does not wrap
' and does not move the cursor.
SUB PdfText (x AS DOUBLE, y AS DOUBLE, s AS STRING)
    DIM al AS LONG
    pcNeedPage
    al = pcgAlign
    IF al = 3 THEN al = 0
    SELECT CASE al
        CASE 0: pcDrawLine x * pcgK, y * pcgK, 0, s, 0, -1
        CASE 1: pcDrawLine x * pcgK, y * pcgK, 0, s, 1, -1
        CASE 2: pcDrawLine x * pcgK, y * pcgK, 0, s, 2, -1
    END SELECT
END SUB

' Writes text from the cursor to the right margin, wrapped, aligned by
' PdfAlign, and goes to the line after it. A new page begins when the bottom
' margin is reached. CHR$(10) starts a new paragraph; "" is an empty line.
SUB PdfPrint (s AS STRING)
    DIM i AS LONG, lh AS DOUBLE, w AS DOUBLE
    pcNeedPage
    w = pcgPW(pcgPage) - pcgMR - pcgX
    IF w < pcgSize THEN w = pcgSize
    pcWrap s, w
    lh = pcLineH
    FOR i = 1 TO pcgLineN
        IF pcgY + lh > pcgPH(pcgPage) - pcgMB + 0.01 AND pcgY > pcgMT + 0.01 THEN pcBreakPage
        pcDrawLine pcgX, pcgY, w, pcgLine(i), pcgAlign, pcgLineLast(i)
        pcgY = pcgY + lh
    NEXT
END SUB

' A new page for text that goes on, at the same x.
SUB pcBreakPage
    DIM x AS DOUBLE
    x = pcgX
    IF pcgPage < pcgPages THEN
        pcgPage = pcgPage + 1: pcEmitReset: pcgY = pcgMT
    ELSE
        PdfPage
    END IF
    pcgX = x
END SUB

' Writes text wrapped in a box: left x, top y, width w, height h. Lines that do
' not fit in h are not written; PdfOverflow gives that text back (for the next
' box). h = 0: as many lines as the text has. The cursor does not move.
SUB PdfTextBox (x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, s AS STRING)
    DIM i AS LONG, lh AS DOUBLE, n AS LONG, top AS DOUBLE, used AS DOUBLE
    pcNeedPage
    pcWrap s, w * pcgK
    lh = pcLineH
    n = pcgLineN
    IF h > 0 THEN
        IF n * lh > h * pcgK + 0.01 THEN n = INT((h * pcgK + 0.01) / lh)
    END IF
    pcgOverflow = ""
    IF n < pcgLineN THEN pcgOverflow = MID$(s, pcgLineOff(n + 1))
    used = n * lh: top = y * pcgK
    IF h > 0 THEN
        IF pcgVAlign = 1 THEN top = top + (h * pcgK - used) / 2
        IF pcgVAlign = 2 THEN top = top + h * pcgK - used
    END IF
    FOR i = 1 TO n
        pcDrawLine x * pcgK, top + (i - 1) * lh, w * pcgK, pcgLine(i), pcgAlign, pcgLineLast(i)
    NEXT
END SUB

' The text the last PdfTextBox had no room for ("" when it all fitted).
FUNCTION PdfOverflow$
    PdfOverflow$ = pcgOverflow
END FUNCTION

' Writes one line of text as PdfText does, and makes it a link (see PdfLink).
SUB PdfTextLink (x AS DOUBLE, y AS DOUBLE, s AS STRING, target AS STRING)
    DIM w AS DOUBLE, x0 AS DOUBLE
    pcNeedPage
    w = pcWidthPt(s) / pcgK
    x0 = x
    IF pcgAlign = 1 THEN x0 = x - w / 2
    IF pcgAlign = 2 THEN x0 = x - w
    PdfText x, y, s
    PdfLink x0, y, w, pcLineH / pcgK, target
END SUB

'-------------------------------------------------------------------------------
' Lines and shapes
'-------------------------------------------------------------------------------

' The colour of lines and outlines from now on (0 to 255 each).
SUB PdfLineColor (r AS DOUBLE, g AS DOUBLE, b AS DOUBLE)
    pcNeed: pcgLineCol = pcCol(r, g, b)
END SUB

' The colour that shapes are filled with from now on (0 to 255 each).
SUB PdfFillColor (r AS DOUBLE, g AS DOUBLE, b AS DOUBLE)
    pcNeed: pcgFillCol = pcCol(r, g, b)
END SUB

' The width of lines from now on, in the units of PdfUnit (0.2 mm by default).
SUB PdfLineWidth (w AS DOUBLE)
    pcNeed
    IF w >= 0 THEN pcgLW = w * pcgK
END SUB

' Dashed lines from now on: dashes of length dash with gaps of length gap.
' PdfDash 0, 0 goes back to solid lines.
SUB PdfDash (dash AS DOUBLE, gap AS DOUBLE)
    pcNeed
    IF dash <= 0 THEN pcgDash = "" ELSE pcgDash = pcN(dash * pcgK) + " " + pcN(gap * pcgK)
END SUB

' A line from (x1, y1) to (x2, y2).
SUB PdfLine (x1 AS DOUBLE, y1 AS DOUBLE, x2 AS DOUBLE, y2 AS DOUBLE)
    pcNeedPage
    pcSetStroke
    pcOp pcN(x1 * pcgK) + " " + pcN(pcPY(y1 * pcgK)) + " m " + pcN(x2 * pcgK) + " " + pcN(pcPY(y2 * pcgK)) + " l S"
END SUB

' The operator that paints a path: style "" or "line" outlines it (with the
' line colour), "fill" fills it (with the fill colour), "both" does both.
FUNCTION pcPaint$ (style AS STRING)
    DIM s AS STRING
    s = LCASE$(LTRIM$(RTRIM$(style)))
    SELECT CASE s
        CASE "", "line", "d", "stroke", "outline": pcSetStroke: pcPaint$ = "S"
        CASE "fill", "f": pcSetFill pcgFillCol: pcPaint$ = "f"
        CASE "both", "fd", "df", "b": pcSetStroke: pcSetFill pcgFillCol: pcPaint$ = "B"
        CASE ELSE: pcFail "not a style: " + style + " (line, fill or both)"
    END SELECT
END FUNCTION

' A rectangle: top-left corner (x, y), width w, height h.
SUB PdfRect (x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, OPTIONAL style AS STRING = "")
    DIM op AS STRING
    pcNeedPage
    op = pcPaint(style)
    pcOp pcN(x * pcgK) + " " + pcN(pcPY((y + h) * pcgK)) + " " + pcN(w * pcgK) + " " + pcN(h * pcgK) + " re " + op
END SUB

' A rectangle with corners rounded to radius r.
SUB PdfRoundRect (x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, r AS DOUBLE, OPTIONAL style AS STRING = "")
    DIM op AS STRING, x0 AS DOUBLE, y0 AS DOUBLE, x1 AS DOUBLE, y1 AS DOUBLE, rr AS DOUBLE, c AS DOUBLE
    pcNeedPage
    op = pcPaint(style)
    x0 = x * pcgK: x1 = (x + w) * pcgK: y0 = pcPY((y + h) * pcgK): y1 = pcPY(y * pcgK)
    rr = r * pcgK
    IF rr > (x1 - x0) / 2 THEN rr = (x1 - x0) / 2
    IF rr > (y1 - y0) / 2 THEN rr = (y1 - y0) / 2
    IF rr < 0 THEN rr = 0
    c = rr * 0.5522847498
    pcOp pcN(x0 + rr) + " " + pcN(y0) + " m " + pcN(x1 - rr) + " " + pcN(y0) + " l"
    pcOp pcN(x1 - rr + c) + " " + pcN(y0) + " " + pcN(x1) + " " + pcN(y0 + rr - c) + " " + pcN(x1) + " " + pcN(y0 + rr) + " c"
    pcOp pcN(x1) + " " + pcN(y1 - rr) + " l"
    pcOp pcN(x1) + " " + pcN(y1 - rr + c) + " " + pcN(x1 - rr + c) + " " + pcN(y1) + " " + pcN(x1 - rr) + " " + pcN(y1) + " c"
    pcOp pcN(x0 + rr) + " " + pcN(y1) + " l"
    pcOp pcN(x0 + rr - c) + " " + pcN(y1) + " " + pcN(x0) + " " + pcN(y1 - rr + c) + " " + pcN(x0) + " " + pcN(y1 - rr) + " c"
    pcOp pcN(x0) + " " + pcN(y0 + rr) + " l"
    pcOp pcN(x0) + " " + pcN(y0 + rr - c) + " " + pcN(x0 + rr - c) + " " + pcN(y0) + " " + pcN(x0 + rr) + " " + pcN(y0) + " c"
    pcOp "h " + op
END SUB

' An ellipse with its centre at (x, y) and radii rx and ry.
SUB PdfEllipse (x AS DOUBLE, y AS DOUBLE, rx AS DOUBLE, ry AS DOUBLE, OPTIONAL style AS STRING = "")
    DIM op AS STRING, cx AS DOUBLE, cy AS DOUBLE, a AS DOUBLE, b AS DOUBLE, ca AS DOUBLE, cb AS DOUBLE
    pcNeedPage
    op = pcPaint(style)
    cx = x * pcgK: cy = pcPY(y * pcgK): a = rx * pcgK: b = ry * pcgK
    ca = a * 0.5522847498: cb = b * 0.5522847498
    pcOp pcN(cx + a) + " " + pcN(cy) + " m"
    pcOp pcN(cx + a) + " " + pcN(cy + cb) + " " + pcN(cx + ca) + " " + pcN(cy + b) + " " + pcN(cx) + " " + pcN(cy + b) + " c"
    pcOp pcN(cx - ca) + " " + pcN(cy + b) + " " + pcN(cx - a) + " " + pcN(cy + cb) + " " + pcN(cx - a) + " " + pcN(cy) + " c"
    pcOp pcN(cx - a) + " " + pcN(cy - cb) + " " + pcN(cx - ca) + " " + pcN(cy - b) + " " + pcN(cx) + " " + pcN(cy - b) + " c"
    pcOp pcN(cx + ca) + " " + pcN(cy - b) + " " + pcN(cx + a) + " " + pcN(cy - cb) + " " + pcN(cx + a) + " " + pcN(cy) + " c"
    pcOp "h " + op
END SUB

' A circle with its centre at (x, y) and radius r.
SUB PdfCircle (x AS DOUBLE, y AS DOUBLE, r AS DOUBLE, OPTIONAL style AS STRING = "")
    PdfEllipse x, y, r, r, style
END SUB

'-------------------------------------------------------------------------------
' Links
'-------------------------------------------------------------------------------

' Makes the area with its top-left corner at (x, y), width w and height h a
' link: to a web address ("https://...", "mailto:...") or to a page of the
' document ("#3").
SUB PdfLink (x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, target AS STRING)
    pcNeedPage
    pcgLkN = pcgLkN + 1
    REDIM _PRESERVE pcgLkPage(pcgLkN) AS LONG, pcgLkRect(pcgLkN) AS STRING, pcgLkUrl(pcgLkN) AS STRING
    pcgLkPage(pcgLkN) = pcgPage
    pcgLkRect(pcgLkN) = pcN(x * pcgK) + " " + pcN(pcPY((y + h) * pcgK)) + " " + pcN((x + w) * pcgK) + " " + pcN(pcPY(y * pcgK))
    pcgLkUrl(pcgLkN) = target
END SUB

'-------------------------------------------------------------------------------
' Headers and footers
'-------------------------------------------------------------------------------

' Text at the top of every page, in the top margin: on the left, in the
' middle and on the right. {page} is the number of the page and {pages} how
' many pages there are: PdfHeader "", "", "Page {page} of {pages}". The font,
' size and colour are the ones of the moment PdfHeader is called. Three ""
' remove the header.
SUB PdfHeader (leftText AS STRING, centerText AS STRING, rightText AS STRING)
    pcSetHF 1, leftText, centerText, rightText
END SUB

' Text at the bottom of every page, in the bottom margin, as PdfHeader.
SUB PdfFooter (leftText AS STRING, centerText AS STRING, rightText AS STRING)
    pcSetHF 2, leftText, centerText, rightText
END SUB

SUB pcSetHF (k AS LONG, a AS STRING, b AS STRING, c AS STRING)
    pcNeed
    pcgHF(k * 3 - 2) = a: pcgHF(k * 3 - 1) = b: pcgHF(k * 3) = c
    pcgHFOn(k) = (LEN(a) + LEN(b) + LEN(c) > 0)
    pcgHFFont(k) = pcgFont: pcgHFSize(k) = pcgSize: pcgHFCol(k) = pcgTextCol
END SUB

' Writes the header and footer on page p.
SUB pcDrawHF (p AS LONG)
    DIM k AS LONG, j AS LONG, s AS STRING, top AS DOUBLE, x0 AS DOUBLE, x1 AS DOUBLE
    DIM kf AS LONG, ks AS DOUBLE, kc AS STRING, kl AS DOUBLE, ka AS LONG
    kf = pcgFont: ks = pcgSize: kc = pcgTextCol: kl = pcgLS: ka = pcgAlign
    pcgPage = p: pcgLS = 1.2
    x0 = pcgML: x1 = pcgPW(p) - pcgMR
    FOR k = 1 TO 2
        IF pcgHFOn(k) THEN
            pcgFont = pcgHFFont(k): pcgSize = pcgHFSize(k): pcgTextCol = pcgHFCol(k)
            IF k = 1 THEN top = (pcgMT - pcLineH) / 2 ELSE top = pcgPH(p) - (pcgMB + pcLineH) / 2
            FOR j = 1 TO 3
                s = pcgHF(k * 3 - 3 + j)
                IF LEN(s) THEN
                    s = pcReplace(s, "{page}", pcI(p))
                    s = pcReplace(s, "{pages}", pcI(pcgPages))
                    pcDrawLine x0, top, x1 - x0, s, j - 1, -1
                END IF
            NEXT
        END IF
    NEXT
    pcgFont = kf: pcgSize = ks: pcgTextCol = kc: pcgLS = kl: pcgAlign = ka
END SUB

FUNCTION pcReplace$ (s AS STRING, a AS STRING, b AS STRING)
    DIM r AS STRING, p AS LONG, q AS LONG
    r = "": p = 1
    DO
        q = INSTR(p, s, a)
        IF q = 0 THEN EXIT DO
        r = r + MID$(s, p, q - p) + b: p = q + LEN(a)
    LOOP
    pcReplace$ = r + MID$(s, p)
END FUNCTION

'-------------------------------------------------------------------------------
' Pictures
'-------------------------------------------------------------------------------

' Draws a PNG or JPEG picture with its top-left corner at (x, y), w wide and h
' high. When w or h is 0 (or left out) it keeps the picture's proportions;
' when both are, the picture has 96 pixels to the inch. A picture used again
' is stored in the document once.
SUB PdfImage (fpath AS STRING, x AS DOUBLE, y AS DOUBLE, OPTIONAL w AS DOUBLE = 0, OPTIONAL h AS DOUBLE = 0)
    DIM i AS LONG, wp AS DOUBLE, hp AS DOUBLE, pw AS DOUBLE, ph AS DOUBLE
    pcNeedPage
    i = pcImage(fpath)
    pw = pcgImW(i): ph = pcgImH(i)
    IF w <= 0 AND h <= 0 THEN
        wp = pw * 0.75: hp = ph * 0.75
    ELSEIF w <= 0 THEN
        hp = h * pcgK: wp = hp * pw / ph
    ELSEIF h <= 0 THEN
        wp = w * pcgK: hp = wp * ph / pw
    ELSE
        wp = w * pcgK: hp = h * pcgK
    END IF
    pcOp "q " + pcN(wp) + " 0 0 " + pcN(hp) + " " + pcN(x * pcgK) + " " + pcN(pcPY(y * pcgK) - hp) + " cm /Im" + pcI(i) + " Do Q"
END SUB

' The width and height of a picture in pixels.
FUNCTION PdfImageWidth& (fpath AS STRING)
    pcNeed: PdfImageWidth& = pcgImW(pcImage(fpath))
END FUNCTION

FUNCTION PdfImageHeight& (fpath AS STRING)
    pcNeed: PdfImageHeight& = pcgImH(pcImage(fpath))
END FUNCTION

' The number of a picture, read from its file the first time.
FUNCTION pcImage& (fpath AS STRING)
    DIM i AS LONG, d AS STRING
    FOR i = 1 TO pcgImN
        IF pcgImKey(i) = fpath THEN pcImage& = i: EXIT FUNCTION
    NEXT
    d = pcReadFile(fpath)
    IF LEN(d) = 0 THEN pcFail "PdfImage: cannot read the picture " + fpath
    pcgImN = pcgImN + 1: i = pcgImN
    REDIM _PRESERVE pcgImKey(i) AS STRING, pcgImW(i) AS LONG, pcgImH(i) AS LONG, pcgImDict(i) AS STRING
    REDIM _PRESERVE pcgImData(i) AS STRING, pcgImMask(i) AS STRING, pcgImMaskDict(i) AS STRING
    pcgImKey(i) = fpath: pcgImMask(i) = "": pcgImMaskDict(i) = ""
    IF LEFT$(d, 8) = CHR$(137) + "PNG" + CHR$(13) + CHR$(10) + CHR$(26) + CHR$(10) THEN
        pcPng i, d, fpath
    ELSEIF LEFT$(d, 2) = CHR$(255) + CHR$(216) THEN
        pcJpeg i, d, fpath
    ELSE
        pcFail "PdfImage: " + fpath + " is not a PNG or JPEG picture"
    END IF
    pcImage& = i
END FUNCTION

' A JPEG goes into the PDF as it is (DCTDecode).
SUB pcJpeg (i AS LONG, d AS STRING, what AS STRING)
    DIM p AS LONG, m AS LONG, ln AS LONG, w AS LONG, h AS LONG, nc AS LONG, bpc AS LONG, adobe AS LONG, cs AS STRING
    p = 2
    DO
        IF p + 4 > LEN(d) THEN pcFail "PdfImage: " + what + ": no picture size in the JPEG"
        IF ASC(d, p + 1) <> 255 THEN pcFail "PdfImage: " + what + ": a broken JPEG"
        m = ASC(d, p + 2)
        IF m = 255 THEN
            p = p + 1
        ELSEIF m = &HD8 OR m = 1 OR (m >= &HD0 AND m <= &HD7) THEN
            p = p + 2
        ELSE
            ln = pcU16(d, p + 2)
            IF (m >= &HC0 AND m <= &HCF) AND m <> &HC4 AND m <> &HC8 AND m <> &HCC THEN
                bpc = pcU8(d, p + 4): h = pcU16(d, p + 5): w = pcU16(d, p + 7): nc = pcU8(d, p + 9)
                EXIT DO
            END IF
            IF m = &HEE AND MID$(d, p + 5, 5) = "Adobe" THEN adobe = -1
            p = p + 2 + ln
        END IF
    LOOP
    SELECT CASE nc
        CASE 1: cs = "/DeviceGray"
        CASE 3: cs = "/DeviceRGB"
        CASE 4: cs = "/DeviceCMYK"
        CASE ELSE: pcFail "PdfImage: " + what + ": a JPEG with" + STR$(nc) + " colour channels"
    END SELECT
    pcgImW(i) = w: pcgImH(i) = h
    pcgImDict(i) = "/Type /XObject /Subtype /Image /Width " + pcI(w) + " /Height " + pcI(h) + " /ColorSpace " + cs + " /BitsPerComponent " + pcI(bpc) + " /Filter /DCTDecode"
    IF nc = 4 AND adobe THEN pcgImDict(i) = pcgImDict(i) + " /Decode [1 0 1 0 1 0 1 0]"
    pcgImData(i) = d
END SUB

' A PNG: without transparency its compressed data goes into the PDF as it is
' (the PNG predictors are a /FlateDecode option); with an alpha channel or a
' transparent palette it is decoded and the alpha becomes a soft mask.
SUB pcPng (i AS LONG, d AS STRING, what AS STRING)
    DIM p AS LONG, ln AS LONG, tp AS STRING, w AS LONG, h AS LONG, bd AS LONG, ct AS LONG, il AS LONG
    DIM pal AS STRING, trns AS STRING, idat AS STRING, nc AS LONG, cs AS STRING, k AS LONG, raw AS STRING
    DIM px AS STRING, bpp AS LONG, cb AS LONG, ab AS LONG, n AS LONG, col AS STRING, alpha AS STRING, q AS LONG
    DIM idx AS LONG, x AS LONG, y AS LONG, stride AS LONG, mask AS STRING
    p = 9
    DO WHILE p + 8 <= LEN(d)
        ln = pcU32(d, p - 1): tp = MID$(d, p + 4, 4)
        SELECT CASE tp
            CASE "IHDR"
                w = pcU32(d, p + 7): h = pcU32(d, p + 11): bd = pcU8(d, p + 15): ct = pcU8(d, p + 16): il = pcU8(d, p + 19)
            CASE "PLTE": pal = MID$(d, p + 8, ln)
            CASE "tRNS": trns = MID$(d, p + 8, ln)
            CASE "IDAT": idat = idat + MID$(d, p + 8, ln)
            CASE "IEND": EXIT DO
        END SELECT
        p = p + 12 + ln
    LOOP
    IF w <= 0 OR h <= 0 OR LEN(idat) = 0 THEN pcFail "PdfImage: " + what + ": a broken PNG"
    SELECT CASE ct
        CASE 0: nc = 1: cs = "/DeviceGray"
        CASE 2: nc = 3: cs = "/DeviceRGB"
        CASE 3
            nc = 1
            IF LEN(pal) < 3 THEN pcFail "PdfImage: " + what + ": a PNG palette is missing"
            cs = "[/Indexed /DeviceRGB " + pcI(LEN(pal) \ 3 - 1) + " <"
            FOR k = 1 TO LEN(pal): cs = cs + RIGHT$("0" + HEX$(ASC(pal, k)), 2): NEXT
            cs = cs + ">]"
        CASE 4: nc = 2: cs = "/DeviceGray"
        CASE 6: nc = 4: cs = "/DeviceRGB"
        CASE ELSE: pcFail "PdfImage: " + what + ": not a PNG colour type pagecraft knows"
    END SELECT
    pcgImW(i) = w: pcgImH(i) = h
    mask = ""
    IF LEN(trns) AND (ct = 0 OR ct = 2) THEN
        mask = " /Mask ["
        FOR k = 0 TO LEN(trns) \ 2 - 1
            mask = mask + pcI(pcU16(trns, k * 2)) + " " + pcI(pcU16(trns, k * 2)) + " "
        NEXT
        mask = RTRIM$(mask) + "]"
    END IF
    IF il = 0 AND ct <> 4 AND ct <> 6 AND NOT (ct = 3 AND LEN(trns) > 0) THEN
        pcgImDict(i) = "/Type /XObject /Subtype /Image /Width " + pcI(w) + " /Height " + pcI(h) + " /ColorSpace " + cs + " /BitsPerComponent " + pcI(bd) + mask
        pcgImDict(i) = pcgImDict(i) + " /Filter /FlateDecode /DecodeParms << /Predictor 15 /Colors " + pcI(nc) + " /BitsPerComponent " + pcI(bd) + " /Columns " + pcI(w) + " >>"
        pcgImData(i) = idat
        EXIT SUB
    END IF
    raw = pcInflate(idat, -1)
    IF pcgIErr THEN pcFail "PdfImage: " + what + ": the PNG data is broken"
    bpp = nc * bd
    px = pcPngPixels(raw, w, h, bpp, il)
    stride = (w * bpp + 7) \ 8
    IF ct = 4 OR ct = 6 THEN
        cb = (nc - 1) * bd \ 8: ab = bd \ 8: n = w * h
        col = SPACE$(n * cb): alpha = SPACE$(n * ab)
        q = 1
        FOR k = 0 TO n - 1
            MID$(col, k * cb + 1, cb) = MID$(px, q, cb)
            MID$(alpha, k * ab + 1, ab) = MID$(px, q + cb, ab)
            q = q + cb + ab
        NEXT
        px = col
        pcgImMaskDict(i) = "/Type /XObject /Subtype /Image /Width " + pcI(w) + " /Height " + pcI(h) + " /ColorSpace /DeviceGray /BitsPerComponent " + pcI(bd)
        pcgImMask(i) = alpha
    ELSEIF ct = 3 AND LEN(trns) > 0 THEN
        alpha = STRING$(w * h, 255)
        FOR y = 0 TO h - 1
            FOR x = 0 TO w - 1
                idx = pcPackedAt(px, y * stride, x, bd)
                IF idx < LEN(trns) THEN ASC(alpha, y * w + x + 1) = ASC(trns, idx + 1)
            NEXT
        NEXT
        pcgImMaskDict(i) = "/Type /XObject /Subtype /Image /Width " + pcI(w) + " /Height " + pcI(h) + " /ColorSpace /DeviceGray /BitsPerComponent 8"
        pcgImMask(i) = alpha
    END IF
    pcgImDict(i) = "/Type /XObject /Subtype /Image /Width " + pcI(w) + " /Height " + pcI(h) + " /ColorSpace " + cs + " /BitsPerComponent " + pcI(bd) + mask
    pcgImData(i) = px
    pcgImDict(i) = pcgImDict(i) + " /Filter /FlateDecode": pcgImData(i) = pcDeflate(px)
    IF LEN(pcgImMask(i)) THEN
        pcgImMaskDict(i) = pcgImMaskDict(i) + " /Filter /FlateDecode": pcgImMask(i) = pcDeflate(pcgImMask(i))
    END IF
END SUB

' The value of pixel x of a packed row at byte off (0-based) with depth bd.
FUNCTION pcPackedAt& (s AS STRING, ofs AS LONG, x AS LONG, bd AS LONG)
    DIM bit AS LONG, b AS LONG
    IF bd = 8 THEN pcPackedAt& = ASC(s, ofs + x + 1): EXIT FUNCTION
    bit = x * bd
    b = ASC(s, ofs + bit \ 8 + 1)
    pcPackedAt& = _SHR(b, 8 - bd - (bit MOD 8)) AND (_SHL(1, bd) - 1)
END FUNCTION

' The rows of a PNG without their filters, interlaced pictures put together.
FUNCTION pcPngPixels$ (raw AS STRING, w AS LONG, h AS LONG, bpp AS LONG, il AS LONG)
    DIM stride AS LONG, ob AS STRING, rp AS LONG, pass AS LONG, x0 AS LONG, y0 AS LONG, dx AS LONG, dy AS LONG
    DIM pw AS LONG, ph AS LONG, sbt AS STRING, ps AS LONG, x AS LONG, y AS LONG, bpb AS LONG, k AS LONG, v AS LONG
    DIM ox AS LONG, oy AS LONG, bit AS LONG, sh AS LONG
    stride = (w * bpp + 7) \ 8
    rp = 1
    IF il = 0 THEN pcPngPixels$ = pcUnfilter(raw, rp, stride, h, bpp): EXIT FUNCTION
    ob = STRING$(stride * h, 0)
    bpb = bpp \ 8
    FOR pass = 1 TO 7
        SELECT CASE pass
            CASE 1: x0 = 0: y0 = 0: dx = 8: dy = 8
            CASE 2: x0 = 4: y0 = 0: dx = 8: dy = 8
            CASE 3: x0 = 0: y0 = 4: dx = 4: dy = 8
            CASE 4: x0 = 2: y0 = 0: dx = 4: dy = 4
            CASE 5: x0 = 0: y0 = 2: dx = 2: dy = 4
            CASE 6: x0 = 1: y0 = 0: dx = 2: dy = 2
            CASE 7: x0 = 0: y0 = 1: dx = 1: dy = 2
        END SELECT
        pw = (w - x0 + dx - 1) \ dx: ph = (h - y0 + dy - 1) \ dy
        IF pw > 0 AND ph > 0 THEN
            ps = (pw * bpp + 7) \ 8
            sbt = pcUnfilter(raw, rp, ps, ph, bpp)
            FOR y = 0 TO ph - 1
                oy = y0 + y * dy
                FOR x = 0 TO pw - 1
                    ox = x0 + x * dx
                    IF bpp >= 8 THEN
                        MID$(ob, oy * stride + ox * bpb + 1, bpb) = MID$(sbt, y * ps + x * bpb + 1, bpb)
                    ELSE
                        v = pcPackedAt(sbt, y * ps, x, bpp)
                        bit = ox * bpp: sh = 8 - bpp - (bit MOD 8)
                        k = oy * stride + bit \ 8 + 1
                        ASC(ob, k) = ASC(ob, k) OR _SHL(v, sh)
                    END IF
                NEXT
            NEXT
        END IF
    NEXT
    pcPngPixels$ = ob
END FUNCTION

' Undoes the PNG filters of h rows of stride bytes that start at byte pos of raw.
FUNCTION pcUnfilter$ (raw AS STRING, rp AS LONG, stride AS LONG, h AS LONG, bpp AS LONG)
    DIM ob AS STRING, y AS LONG, ft AS LONG, i AS LONG, bpb AS LONG, ro AS LONG, po AS LONG
    DIM a AS LONG, b AS LONG, c AS LONG, x AS LONG, v AS LONG, pa AS LONG, pb AS LONG, pc AS LONG, pp AS LONG
    ob = STRING$(stride * h, 0)
    bpb = (bpp + 7) \ 8
    FOR y = 0 TO h - 1
        IF rp > LEN(raw) THEN EXIT FOR
        ft = ASC(raw, rp): rp = rp + 1
        ro = y * stride: po = ro - stride
        IF rp + stride - 1 > LEN(raw) THEN EXIT FOR
        FOR i = 1 TO stride
            x = ASC(raw, rp + i - 1)
            IF i > bpb THEN a = ASC(ob, ro + i - bpb) ELSE a = 0
            IF y > 0 THEN b = ASC(ob, po + i) ELSE b = 0
            IF y > 0 AND i > bpb THEN c = ASC(ob, po + i - bpb) ELSE c = 0
            SELECT CASE ft
                CASE 0: v = x
                CASE 1: v = x + a
                CASE 2: v = x + b
                CASE 3: v = x + (a + b) \ 2
                CASE 4
                    pp = a + b - c: pa = ABS(pp - a): pb = ABS(pp - b): pc = ABS(pp - c)
                    IF pa <= pb AND pa <= pc THEN
                        v = x + a
                    ELSEIF pb <= pc THEN
                        v = x + b
                    ELSE
                        v = x + c
                    END IF
                CASE ELSE: v = x
            END SELECT
            ASC(ob, ro + i) = v AND 255
        NEXT
        rp = rp + stride
    NEXT
    pcUnfilter$ = ob
END FUNCTION

'-------------------------------------------------------------------------------
' Tables
'-------------------------------------------------------------------------------

' Starts a table at the cursor. widths: the widths of the columns, separated by
' commas, in the units of PdfUnit; "2*" is a share of the room left to the
' right margin ("30,2*,1*"). aligns: "left", "center", "right" or "justify"
' for each column, separated by commas ("" : all left).
SUB PdfTable (widths AS STRING, OPTIONAL aligns AS STRING = "")
    REDIM parts(0) AS STRING
    DIM n AS LONG, i AS LONG, fixed AS DOUBLE, wsum AS DOUBLE, avail AS DOUBLE, s AS STRING, na AS LONG
    pcNeedPage
    n = pcSplit(widths, ",", parts())
    IF n > 64 THEN pcFail "PdfTable: more than 64 columns"
    avail = pcgPW(pcgPage) - pcgMR - pcgX
    fixed = 0: wsum = 0
    FOR i = 1 TO n
        s = LTRIM$(RTRIM$(parts(i)))
        IF RIGHT$(s, 1) = "*" THEN
            IF LEN(s) > 1 THEN pcgTbW(i) = -VAL(LEFT$(s, LEN(s) - 1)) ELSE pcgTbW(i) = -1
            wsum = wsum - pcgTbW(i)
        ELSE
            pcgTbW(i) = VAL(s) * pcgK: fixed = fixed + pcgTbW(i)
        END IF
    NEXT
    FOR i = 1 TO n
        IF pcgTbW(i) < 0 THEN
            IF wsum > 0 AND avail > fixed THEN pcgTbW(i) = -pcgTbW(i) / wsum * (avail - fixed) ELSE pcgTbW(i) = 10 * pcgK
        END IF
    NEXT
    na = 0
    IF LEN(aligns) THEN na = pcSplit(aligns, ",", parts())
    FOR i = 1 TO n
        IF i <= na THEN pcgTbA(i) = pcAlignOf(parts(i)) ELSE pcgTbA(i) = 0
    NEXT
    pcgTbN = n: pcgTbX = pcgX: pcgTbHead = "": pcgTbRow = 0: pcgTbOn = -1
END SUB

' The header row: cells separated by "|". It is written now, and again at the
' top of every page the table goes on to, in the font, size and colour of this
' moment, on the header fill colour.
SUB PdfTableHeader (cells AS STRING)
    pcNeedPage
    IF NOT pcgTbOn THEN pcFail "PdfTableHeader: PdfTable first"
    pcgTbHead = cells: pcgTbHFont = pcgFont: pcgTbHSize = pcgSize: pcgTbHCol = pcgTextCol
    pcTableRow cells, -1
END SUB

' A row of the table: cells separated by "|". The text of a cell wraps in its
' column; the row is as high as its highest cell. A row that does not fit on
' the page goes to the next one, after the header row.
SUB PdfRow (cells AS STRING)
    pcNeedPage
    IF NOT pcgTbOn THEN pcFail "PdfRow: PdfTable first"
    pcTableRow cells, 0
END SUB

' Ends the table; the cursor is below it, at its left edge.
SUB PdfTableEnd
    pcgTbOn = 0
    pcgX = pcgTbX
END SUB

' The lines of tables: "all" (the default: around every cell), "horizontal"
' (between rows) or "none".
SUB PdfTableBorders (style AS STRING)
    pcNeed
    SELECT CASE LCASE$(LTRIM$(RTRIM$(style)))
        CASE "all", "": pcgTbBorder = 1
        CASE "horizontal", "rows": pcgTbBorder = 2
        CASE "none": pcgTbBorder = 0
        CASE ELSE: pcFail "PdfTableBorders: all, horizontal or none, not " + style
    END SELECT
END SUB

' The room between the lines of a cell and its text (1.5 mm by default).
SUB PdfTablePadding (p AS DOUBLE)
    pcNeed
    IF p >= 0 THEN pcgTbPad = p * pcgK
END SUB

' The fill colour of the header row (light grey by default); PdfTableHeaderFill
' -1, -1, -1 for none.
SUB PdfTableHeaderFill (r AS DOUBLE, g AS DOUBLE, b AS DOUBLE)
    pcNeed
    IF r < 0 THEN pcgTbHFill = "" ELSE pcgTbHFill = pcCol(r, g, b)
END SUB

' Fills every second row with this colour; -1, -1, -1 (the default) for none.
SUB PdfTableStripes (r AS DOUBLE, g AS DOUBLE, b AS DOUBLE)
    pcNeed
    IF r < 0 THEN pcgTbStripe = "" ELSE pcgTbStripe = pcCol(r, g, b)
END SUB

SUB pcTableRow (cells AS STRING, hdr AS LONG)
    DIM n AS LONG, c AS LONG, lines AS LONG, rowH AS DOUBLE, lh AS DOUBLE, pad AS DOUBLE, x AS DOUBLE, k AS LONG
    DIM kf AS LONG, ks AS DOUBLE, kc AS STRING, tw AS DOUBLE, fill AS STRING, y0 AS DOUBLE, al AS LONG
    kf = pcgFont: ks = pcgSize: kc = pcgTextCol
    IF hdr THEN pcgFont = pcgTbHFont: pcgSize = pcgTbHSize: pcgTextCol = pcgTbHCol
    n = pcSplit(cells, "|", pcgTbCell())
    IF n > pcgTbN THEN n = pcgTbN
    pad = pcgTbPad: lh = pcLineH
    lines = 1
    FOR c = 1 TO n
        pcWrap pcgTbCell(c), pcgTbW(c) - 2 * pad
        IF pcgLineN > lines THEN lines = pcgLineN
    NEXT
    rowH = lines * lh + 2 * pad
    IF pcgY + rowH > pcgPH(pcgPage) - pcgMB + 0.01 AND pcgY > pcgMT + 0.01 THEN
        pcBreakPage
        pcgX = pcgTbX
        IF NOT hdr AND LEN(pcgTbHead) THEN
            pcgFont = kf: pcgSize = ks: pcgTextCol = kc
            pcTableRow pcgTbHead, -1
            pcgFont = kf: pcgSize = ks: pcgTextCol = kc
            n = pcSplit(cells, "|", pcgTbCell())
            IF n > pcgTbN THEN n = pcgTbN
        END IF
    END IF
    tw = 0
    FOR c = 1 TO pcgTbN: tw = tw + pcgTbW(c): NEXT
    fill = ""
    IF hdr THEN
        fill = pcgTbHFill
    ELSEIF LEN(pcgTbStripe) AND (pcgTbRow MOD 2) = 1 THEN
        fill = pcgTbStripe
    END IF
    y0 = pcgY
    IF LEN(fill) THEN
        pcSetFill fill
        pcOp pcN(pcgTbX) + " " + pcN(pcPY(y0 + rowH)) + " " + pcN(tw) + " " + pcN(rowH) + " re f"
    END IF
    x = pcgTbX
    FOR c = 1 TO pcgTbN
        IF c <= n THEN
            pcWrap pcgTbCell(c), pcgTbW(c) - 2 * pad
            al = pcgTbA(c)
            FOR k = 1 TO pcgLineN
                pcDrawLine x + pad, y0 + pad + (k - 1) * lh, pcgTbW(c) - 2 * pad, pcgLine(k), al, pcgLineLast(k)
            NEXT
        END IF
        x = x + pcgTbW(c)
    NEXT
    IF pcgTbBorder = 1 THEN
        pcSetStroke
        x = pcgTbX
        FOR c = 1 TO pcgTbN
            pcOp pcN(x) + " " + pcN(pcPY(y0 + rowH)) + " " + pcN(pcgTbW(c)) + " " + pcN(rowH) + " re S"
            x = x + pcgTbW(c)
        NEXT
    ELSEIF pcgTbBorder = 2 THEN
        pcSetStroke
        pcOp pcN(pcgTbX) + " " + pcN(pcPY(y0)) + " m " + pcN(pcgTbX + tw) + " " + pcN(pcPY(y0)) + " l S"
        pcOp pcN(pcgTbX) + " " + pcN(pcPY(y0 + rowH)) + " m " + pcN(pcgTbX + tw) + " " + pcN(pcPY(y0 + rowH)) + " l S"
    END IF
    pcgY = y0 + rowH
    IF NOT hdr THEN pcgTbRow = pcgTbRow + 1
    pcgFont = kf: pcgSize = ks: pcgTextCol = kc
END SUB

'-------------------------------------------------------------------------------
' Writing the file
'-------------------------------------------------------------------------------

' Writes the document to a file (a file that is there is replaced).
SUB PdfSave (fpath AS STRING)
    DIM d AS STRING, f AS LONG
    d = PdfData
    f = FREEFILE
    OPEN fpath FOR OUTPUT AS #f: CLOSE #f
    OPEN fpath FOR BINARY AS #f
    PUT #f, , d
    CLOSE #f
END SUB

' The whole document as the bytes of a PDF file.
FUNCTION PdfData$
    DIM p AS LONG, i AS LONG, nx AS LONG, keep AS STRING, kp AS LONG, n AS LONG, s AS STRING, fo AS LONG
    DIM res AS STRING, dt AS STRING, x AS STRING
    REDIM fin(0) AS STRING, pageObj(0) AS LONG, fontObj(0) AS LONG, imObj(0) AS LONG, lkObj(0) AS LONG
    pcNeed
    IF pcgPages = 0 THEN PdfPage
    ' the final content of every page: what was written, then the header and footer
    kp = pcgPage
    REDIM fin(pcgPages) AS STRING
    FOR p = 1 TO pcgPages
        keep = pcgPC(p)
        pcgPC(p) = ""
        pcgPage = p: pcEmitReset
        IF pcgHFOn(1) OR pcgHFOn(2) THEN pcDrawHF p
        fin(p) = "q" + CHR$(10) + keep + "Q" + CHR$(10) + pcgPC(p)
        pcgPC(p) = keep
    NEXT
    pcgPage = kp: pcEmitReset
    ' object numbers
    REDIM pageObj(pcgPages) AS LONG, fontObj(pcgFN) AS LONG, imObj(pcgImN) AS LONG, lkObj(pcgLkN) AS LONG
    nx = 5
    FOR p = 1 TO pcgPages: pageObj(p) = nx: nx = nx + 2: NEXT
    FOR i = 1 TO pcgFN
        IF pcgFUsed(i) THEN
            fontObj(i) = nx
            IF pcgFType(i) = 2 THEN nx = nx + 5 ELSE nx = nx + 1
        END IF
    NEXT
    FOR i = 1 TO pcgImN
        imObj(i) = nx
        IF LEN(pcgImMask(i)) THEN nx = nx + 2 ELSE nx = nx + 1
    NEXT
    FOR i = 1 TO pcgLkN: lkObj(i) = nx: nx = nx + 1: NEXT
    n = nx - 1
    REDIM pcgObjOff(n) AS LONG
    pcgOut = "%PDF-1.7" + CHR$(10) + "%" + CHR$(226) + CHR$(227) + CHR$(207) + CHR$(211) + CHR$(10)
    pcObj 1, "<< /Type /Catalog /Pages 2 0 R >>"
    s = "<< /Type /Pages /Kids ["
    FOR p = 1 TO pcgPages: s = s + " " + pcI(pageObj(p)) + " 0 R": NEXT
    pcObj 2, s + " ] /Count " + pcI(pcgPages) + " >>"
    res = "<< /ProcSet [/PDF /Text /ImageB /ImageC /ImageI]"
    s = ""
    FOR i = 1 TO pcgFN
        IF pcgFUsed(i) THEN s = s + " /F" + pcI(i) + " " + pcI(fontObj(i)) + " 0 R"
    NEXT
    IF LEN(s) THEN res = res + " /Font <<" + s + " >>"
    s = ""
    FOR i = 1 TO pcgImN: s = s + " /Im" + pcI(i) + " " + pcI(imObj(i)) + " 0 R": NEXT
    IF LEN(s) THEN res = res + " /XObject <<" + s + " >>"
    pcObj 3, res + " >>"
    dt = pcgDate
    IF LEN(dt) = 0 THEN dt = MID$(DATE$, 7, 4) + LEFT$(DATE$, 2) + MID$(DATE$, 4, 2) + LEFT$(TIME$, 2) + MID$(TIME$, 4, 2) + MID$(TIME$, 7, 2)
    s = "<<"
    IF LEN(pcgInfo(1)) THEN s = s + " /Title " + pcTextString(pcgInfo(1))
    IF LEN(pcgInfo(2)) THEN s = s + " /Author " + pcTextString(pcgInfo(2))
    IF LEN(pcgInfo(3)) THEN s = s + " /Subject " + pcTextString(pcgInfo(3))
    IF LEN(pcgInfo(4)) THEN s = s + " /Keywords " + pcTextString(pcgInfo(4))
    IF LEN(pcgInfo(5)) THEN s = s + " /Creator " + pcTextString(pcgInfo(5))
    s = s + " /Producer (pagecraft 0.1.0) /CreationDate (D:" + dt + ") /ModDate (D:" + dt + ") >>"
    pcObj 4, s
    FOR p = 1 TO pcgPages
        s = "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 " + pcN(pcgPW(p)) + " " + pcN(pcgPH(p)) + "] /Resources 3 0 R /Contents " + pcI(pageObj(p) + 1) + " 0 R"
        x = ""
        FOR i = 1 TO pcgLkN
            IF pcgLkPage(i) = p THEN x = x + " " + pcI(lkObj(i)) + " 0 R"
        NEXT
        IF LEN(x) THEN s = s + " /Annots [" + x + " ]"
        pcObj pageObj(p), s + " >>"
        pcStreamObj pageObj(p) + 1, "", fin(p), pcgCompress
    NEXT
    FOR i = 1 TO pcgFN
        IF pcgFUsed(i) THEN
            fo = fontObj(i)
            IF pcgFType(i) = 1 THEN
                s = "<< /Type /Font /Subtype /Type1 /BaseFont /" + pcgFPs(i)
                IF i < 13 THEN s = s + " /Encoding /WinAnsiEncoding"
                pcObj fo, s + " >>"
            ELSE
                pcTrueTypeObjs i, fo
            END IF
        END IF
    NEXT
    FOR i = 1 TO pcgImN
        s = pcgImDict(i)
        IF LEN(pcgImMask(i)) THEN s = s + " /SMask " + pcI(imObj(i) + 1) + " 0 R"
        pcStreamObj imObj(i), s, pcgImData(i), 0
        IF LEN(pcgImMask(i)) THEN pcStreamObj imObj(i) + 1, pcgImMaskDict(i), pcgImMask(i), 0
    NEXT
    FOR i = 1 TO pcgLkN
        s = "<< /Type /Annot /Subtype /Link /Rect [" + pcgLkRect(i) + "] /Border [0 0 0]"
        x = pcgLkUrl(i)
        IF LEFT$(x, 1) = "#" THEN
            fo = VAL(MID$(x, 2))
            IF fo < 1 THEN fo = 1
            IF fo > pcgPages THEN fo = pcgPages
            s = s + " /Dest [" + pcI(pageObj(fo)) + " 0 R /XYZ null null null]"
        ELSE
            s = s + " /A << /S /URI /URI " + pcTextString(x) + " >>"
        END IF
        pcObj lkObj(i), s + " >>"
    NEXT
    ' the cross-reference table and the trailer
    fo = LEN(pcgOut)
    s = "xref" + CHR$(10) + "0 " + pcI(n + 1) + CHR$(10) + "0000000000 65535 f " + CHR$(10)
    FOR i = 1 TO n
        s = s + RIGHT$("000000000" + pcI(pcgObjOff(i)), 10) + " 00000 n " + CHR$(10)
    NEXT
    x = pcHashHex(pcgInfo(1) + dt + pcI(LEN(pcgOut)) + LEFT$(pcgOut, 4096) + RIGHT$(pcgOut, 4096))
    s = s + "trailer" + CHR$(10) + "<< /Size " + pcI(n + 1) + " /Root 1 0 R /Info 4 0 R /ID [<" + x + "> <" + x + ">] >>" + CHR$(10)
    s = s + "startxref" + CHR$(10) + pcI(fo) + CHR$(10) + "%%EOF" + CHR$(10)
    PdfData$ = pcgOut + s
    pcgOut = ""
END FUNCTION

' Writes object n.
SUB pcObj (n AS LONG, body AS STRING)
    pcgObjOff(n) = LEN(pcgOut)
    pcgOut = pcgOut + pcI(n) + " 0 obj" + CHR$(10) + body + CHR$(10) + "endobj" + CHR$(10)
END SUB

' Writes stream object n: the dictionary's entries, the data, compressed when zip is not 0.
SUB pcStreamObj (n AS LONG, dict AS STRING, dat AS STRING, zip AS LONG)
    DIM z AS STRING, s AS STRING
    s = dict
    IF zip THEN
        z = pcDeflate(dat)
        s = s + " /Filter /FlateDecode"
    ELSE
        z = dat
    END IF
    pcgObjOff(n) = LEN(pcgOut)
    pcgOut = pcgOut + pcI(n) + " 0 obj" + CHR$(10) + "<< " + LTRIM$(s + " /Length " + pcI(LEN(z))) + " >>" + CHR$(10) + "stream" + CHR$(10)
    pcgOut = pcgOut + z + CHR$(10) + "endstream" + CHR$(10) + "endobj" + CHR$(10)
END SUB

' The five objects of an embedded TrueType font, from number fo on: Type0
' font, CIDFontType2, font descriptor, font file, ToUnicode.
SUB pcTrueTypeObjs (f AS LONG, fo AS LONG)
    DIM nm AS STRING, s AS STRING, g AS LONG, w AS STRING, rn AS LONG, cp AS LONG, cnt AS LONG, sc AS DOUBLE
    DIM body AS STRING, prog AS STRING, tu AS STRING, flags AS LONG
    sc = 1000 / pcgFUpm(f)
    ' glyph 0 is always in the font
    IF CVL(MID$(pcgFMap(f), 1, 4)) = 0 THEN MID$(pcgFMap(f), 1, 4) = MKL$(-1)
    prog = pcFontProgram(f)
    nm = pcgFPs(f)
    IF NOT pcgFFull(f) THEN nm = pcSubsetTag(f) + "+" + nm
    pcObj fo, "<< /Type /Font /Subtype /Type0 /BaseFont /" + nm + " /Encoding /Identity-H /DescendantFonts [" + pcI(fo + 1) + " 0 R] /ToUnicode " + pcI(fo + 4) + " 0 R >>"
    ' widths of the glyphs used
    w = "": rn = -2
    FOR g = 0 TO pcgFNumG(f) - 1
        IF CVL(MID$(pcgFMap(f), g * 4 + 1, 4)) <> 0 THEN
            IF g <> rn + 1 THEN
                IF LEN(w) THEN w = w + "]"
                w = w + " " + pcI(g) + " ["
            ELSE
                w = w + " "
            END IF
            w = w + pcI(INT(pcAdv(f, g) * sc + 0.5))
            rn = g
        END IF
    NEXT
    IF LEN(w) THEN w = w + "]"
    pcObj fo + 1, "<< /Type /Font /Subtype /CIDFontType2 /BaseFont /" + nm + " /CIDSystemInfo << /Registry (Adobe) /Ordering (Identity) /Supplement 0 >> /FontDescriptor " + pcI(fo + 2) + " 0 R /DW 1000 /W [" + w + " ] /CIDToGIDMap /Identity >>"
    flags = 32
    IF pcgFFixed(f) THEN flags = flags + 1
    IF pcgFItalic(f) <> 0 THEN flags = flags + 64
    s = "<< /Type /FontDescriptor /FontName /" + nm + " /Flags " + pcI(flags) + " /FontBBox [" + pcgFBBox(f) + "] /ItalicAngle " + pcN(pcgFItalic(f))
    s = s + " /Ascent " + pcN(pcgFAsc(f) * 1000) + " /Descent " + pcN(pcgFDesc(f) * 1000) + " /CapHeight " + pcN(pcgFCap(f) * 1000) + " /StemV 80 /FontFile2 " + pcI(fo + 3) + " 0 R >>"
    pcObj fo + 2, s
    pcStreamObj fo + 3, "/Length1 " + pcI(LEN(prog)), prog, pcgCompress
    ' ToUnicode: every glyph used and the character it was used for
    tu = "/CIDInit /ProcSet findresource begin" + CHR$(10) + "12 dict begin" + CHR$(10) + "begincmap" + CHR$(10)
    tu = tu + "/CIDSystemInfo << /Registry (Adobe) /Ordering (UCS) /Supplement 0 >> def" + CHR$(10)
    tu = tu + "/CMapName /Adobe-Identity-UCS def" + CHR$(10) + "/CMapType 2 def" + CHR$(10)
    tu = tu + "1 begincodespacerange" + CHR$(10) + "<0000> <FFFF>" + CHR$(10) + "endcodespacerange" + CHR$(10)
    body = "": cnt = 0
    FOR g = 0 TO pcgFNumG(f) - 1
        cp = CVL(MID$(pcgFMap(f), g * 4 + 1, 4))
        IF cp > 0 THEN
            body = body + "<" + pcHex4(g) + "> <" + pcUtf16Hex(cp) + ">" + CHR$(10): cnt = cnt + 1
            IF cnt = 100 THEN tu = tu + "100 beginbfchar" + CHR$(10) + body + "endbfchar" + CHR$(10): body = "": cnt = 0
        END IF
    NEXT
    IF cnt THEN tu = tu + pcI(cnt) + " beginbfchar" + CHR$(10) + body + "endbfchar" + CHR$(10)
    tu = tu + "endcmap" + CHR$(10) + "CMapName currentdict /CMap defineresource pop" + CHR$(10) + "end" + CHR$(10) + "end"
    pcStreamObj fo + 4, "", tu, pcgCompress
END SUB

' Six capital letters that name the subset (the same glyphs give the same letters).
FUNCTION pcSubsetTag$ (f AS LONG)
    DIM h AS STRING, i AS LONG, r AS STRING
    h = pcHashHex(pcgFPs(f) + pcgFMap(f))
    r = ""
    FOR i = 1 TO 6
        r = r + CHR$(65 + VAL("&H" + MID$(h, i * 2 - 1, 2)) MOD 26)
    NEXT
    pcSubsetTag$ = r
END FUNCTION

' The sum of a table as the font file needs it.
FUNCTION pcCheckSum~& (s AS STRING)
    DIM t AS STRING, i AS LONG, sum AS _INTEGER64
    t = s + STRING$((4 - LEN(s) MOD 4) MOD 4, 0)
    sum = 0
    FOR i = 0 TO LEN(t) - 4 STEP 4
        sum = (sum + ASC(t, i + 1) * 16777216 + ASC(t, i + 2) * 65536 + ASC(t, i + 3) * 256 + ASC(t, i + 4)) AND &HFFFFFFFF&&
    NEXT
    pcCheckSum~& = sum
END FUNCTION

' The font file that goes into the PDF: the file itself ("full"), or a font
' with the outlines of the glyphs used only (the others empty, so the glyph
' numbers stay the same) and the tables a PDF reader needs.
FUNCTION pcFontProgram$ (f AS LONG)
    DIM d AS STRING, keepAll AS LONG, ng AS LONG, keep AS STRING, g AS LONG, o AS LONG, ln AS LONG, more AS LONG
    DIM p AS LONG, flags AS LONG, cg AS LONG, glyf AS STRING, loca AS STRING, tags AS STRING, nt AS LONG
    DIM tb(1 TO 12) AS STRING, tg(1 TO 12) AS STRING, i AS LONG, t AS LONG, hd AS STRING, ob AS STRING
    DIM ofs AS LONG, sr AS LONG, es AS LONG, sum AS _UNSIGNED LONG, adj AS _INTEGER64, headAt AS LONG, pad AS STRING
    d = pcgFData(f)
    IF pcgFFull(f) AND pcgFBase(f) = 0 THEN pcFontProgram$ = d: EXIT FUNCTION
    keepAll = pcgFFull(f)
    ng = pcgFNumG(f)
    keep = STRING$(ng, 0)
    FOR g = 0 TO ng - 1
        IF keepAll OR CVL(MID$(pcgFMap(f), g * 4 + 1, 4)) <> 0 THEN ASC(keep, g + 1) = 1
    NEXT
    ASC(keep, 1) = 1
    ' the parts of composite glyphs
    DO
        more = 0
        FOR g = 0 TO ng - 1
            IF ASC(keep, g + 1) = 1 THEN
                ASC(keep, g + 1) = 2
                o = pcGlyphAt(f, g, ln)
                IF ln > 10 THEN
                    IF pcS16(d, o) < 0 THEN
                        p = o + 10
                        DO
                            flags = pcU16(d, p): cg = pcU16(d, p + 2)
                            IF cg < ng THEN
                                IF ASC(keep, cg + 1) = 0 THEN ASC(keep, cg + 1) = 1: more = -1
                            END IF
                            p = p + 4
                            IF flags AND 1 THEN p = p + 4 ELSE p = p + 2
                            IF flags AND 8 THEN
                                p = p + 2
                            ELSEIF flags AND &H40 THEN
                                p = p + 4
                            ELSEIF flags AND &H80 THEN
                                p = p + 8
                            END IF
                            IF (flags AND &H20) = 0 OR p >= o + ln THEN EXIT DO
                        LOOP
                    END IF
                END IF
            END IF
        NEXT
    LOOP WHILE more
    glyf = "": loca = ""
    FOR g = 0 TO ng - 1
        loca = loca + pcBE32(LEN(glyf))
        IF ASC(keep, g + 1) THEN
            o = pcGlyphAt(f, g, ln)
            IF ln > 0 THEN
                glyf = glyf + MID$(d, o + 1, ln)
                IF LEN(glyf) MOD 4 THEN glyf = glyf + STRING$(4 - LEN(glyf) MOD 4, 0)
            END IF
        END IF
    NEXT
    loca = loca + pcBE32(LEN(glyf))
    ' the tables, in the order of their tags
    tags = "OS/2cvt fpgmglyfheadhheahmtxlocamaxppostprep"
    nt = 0
    FOR i = 1 TO 11
        tg(i) = MID$(tags, i * 4 - 3, 4)
        SELECT CASE tg(i)
            CASE "glyf": nt = nt + 1: tg(nt) = "glyf": tb(nt) = glyf
            CASE "loca": nt = nt + 1: tg(nt) = "loca": tb(nt) = loca
            CASE ELSE
                t = pcTab(f, MID$(tags, i * 4 - 3, 4), ln)
                IF t >= 0 THEN
                    nt = nt + 1: tg(nt) = MID$(tags, i * 4 - 3, 4): tb(nt) = MID$(d, t + 1, ln)
                    IF tg(nt) = "head" THEN
                        MID$(tb(nt), 9, 4) = STRING$(4, 0): MID$(tb(nt), 51, 2) = pcBE16(1)
                    ELSEIF tg(nt) = "post" THEN
                        tb(nt) = pcBE32(&H30000) + MID$(tb(nt), 5, 12) + STRING$(16, 0)
                    END IF
                END IF
        END SELECT
    NEXT
    sr = 1: es = 0
    DO WHILE sr * 2 <= nt: sr = sr * 2: es = es + 1: LOOP
    hd = pcBE32(&H10000) + pcBE16(nt) + pcBE16(sr * 16) + pcBE16(es) + pcBE16(nt * 16 - sr * 16)
    ofs = 12 + 16 * nt
    ob = ""
    FOR i = 1 TO nt
        hd = hd + tg(i) + pcBE32(pcCheckSum(tb(i))) + pcBE32(ofs) + pcBE32(LEN(tb(i)))
        IF tg(i) = "head" THEN headAt = ofs
        pad = STRING$((4 - LEN(tb(i)) MOD 4) MOD 4, 0)
        ob = ob + tb(i) + pad
        ofs = ofs + LEN(tb(i)) + LEN(pad)
    NEXT
    ob = hd + ob
    sum = pcCheckSum(ob)
    adj = (&HB1B0AFBA&& - sum) AND &HFFFFFFFF&&
    IF headAt THEN MID$(ob, headAt + 9, 4) = pcBE32(adj)
    pcFontProgram$ = ob
END FUNCTION
