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
' title and author.
'
'   long texts    PdfHeading, PdfContents (the table of contents), PdfBookmark,
'                 PdfAnchor, PdfList and PdfItem, PdfRich (bold, colours and links
'                 inside a line), PdfColumns, PdfKeep
'   tables        PdfCell and PdfRowEnd (cells over columns and rows, each with its
'                 own style), PdfTableFoot, PdfTableSubtotal
'   drawing       PdfMoveTo, PdfLineTo, PdfCurveTo, PdfArcTo and PdfDrawPath,
'                 PdfPolygon, PdfArc, PdfPie, PdfGradient, PdfAlpha, PdfPush and
'                 PdfPop with PdfRotate, PdfScale, PdfMove and PdfClip..., PdfPattern
'   every page    PdfTemplate, PdfPageTemplate, PdfPageColor, PdfWatermark,
'                 PdfPageRotate, PdfPageLabel
'   the file      PdfLanguage, PdfMetadata
'
' The package has more modules, for the programs that want them. Each imports this one:
'
'   pagecraft_charts    PdfChart, PdfChartSeries, PdfChartDraw
'   pagecraft_markdown  PdfMarkdown
'   pagecraft_forms     PdfFieldText and the other fields, PdfNote, PdfAttach
'   pagecraft_password  PdfPassword (random bytes from the webnest package)
'   pagecraft_codes     PdfQr, PdfBarcode (codemark package)
'   pagecraft_data      PdfFrame, PdfFrameChart (dataframe package)
'   pagecraft_thai      lines of Thai that end between words (siamtext package)
'
' Positions are measured from the top-left corner of the page, in millimetres
' unless PdfUnit says otherwise. y is the top of a line of text.
'
' Names that start with pc are the module's own and may change.
'===============================================================================

'$IMPORT:'hash'

' the version of the package, for the producer line of the files
CONST pcVersion = "1.0.0"

' the document
DIM SHARED pcgReady AS LONG, pcgK AS DOUBLE
DIM SHARED pcgDefW AS DOUBLE, pcgDefH AS DOUBLE, pcgDefNew AS LONG ' PdfPageSize since the last new page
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
REDIM SHARED pcgFGdef(0) AS LONG, pcgFMk(0) AS STRING, pcgFAt(0) AS LONG, pcgFPs(0) AS STRING
REDIM SHARED pcgFDir(0) AS STRING, pcgFMode(0) AS LONG, pcgFGs(0) AS STRING, pcgFGl(0) AS STRING, pcgFLu(0) AS LONG, pcgFMac(0) AS LONG
DIM SHARED pcgStdW(1 TO 8, 32 TO 255) AS LONG, pcgHex2 AS STRING
' the decimals of a number, ".001" to ".999" ("" for none)
DIM SHARED pcgFrac(0 TO 999) AS STRING
' where marks go, as found in GPOS: font, kind, mark, base -> result, dx, dy
DIM SHARED pcgAcK(0 TO 8191) AS _INTEGER64, pcgAcR(0 TO 8191) AS LONG, pcgAcX(0 TO 8191) AS DOUBLE
DIM SHARED pcgAcY(0 TO 8191) AS DOUBLE, pcgAcN AS LONG
' the glyphs of code points (with whether each is a mark) and the places in Coverage tables that
' were looked up in the fonts
DIM SHARED pcgGcK(0 TO 4095) AS _INTEGER64, pcgGcG(0 TO 4095) AS LONG, pcgGcM(0 TO 4095) AS LONG
DIM SHARED pcgVcK(0 TO 4095) AS _INTEGER64, pcgVcI(0 TO 4095) AS LONG
' every glyph of the TrueType fonts, those of font f from pcgFAt(f) on: its advance width; its
' class in GDEF (3 bits) and which substitutions can begin at it (a bit for each lookup); the
' character it was used for (0: it was not)
DIM SHARED pcgGlN AS LONG
REDIM SHARED pcgGlW(0) AS LONG, pcgGlC(0) AS LONG, pcgGlU(0) AS LONG
' the tables GDEF, GPOS and GSUB of the fonts, as numbers of 16 bits: a place in them (from 0,
' in bytes, as they count) is read with pcW
DIM SHARED pcgWdN AS LONG
REDIM SHARED pcgWd(0) AS _UNSIGNED INTEGER
' the lookups of GSUB that were read: their place, type and subtables; the glyphs a context matched
DIM SHARED pcgSeq(0 TO 31) AS LONG, pcgLuK(0 TO 63) AS LONG, pcgLuT(0 TO 63) AS LONG, pcgLuS(0 TO 63) AS STRING

' text shaped into glyphs: code point, its byte in the text, glyph, offset and advance (font units), mark
DIM SHARED pcgCN AS LONG
REDIM SHARED pcgCp(0) AS LONG, pcgCb(0) AS LONG, pcgGId(0) AS LONG, pcgGX(0) AS DOUBLE
REDIM SHARED pcgGY(0) AS DOUBLE, pcgGA(0) AS DOUBLE, pcgGM(0) AS LONG, pcgBrk(0) AS LONG
REDIM SHARED pcgWord(0) AS LONG ' with pagecraft_thai: -1 where a word begins

' text wrapped into lines
DIM SHARED pcgLineN AS LONG
REDIM SHARED pcgLine(0) AS STRING, pcgLineLast(0) AS LONG, pcgLineOff(0) AS LONG

' pictures
DIM SHARED pcgImN AS LONG
REDIM SHARED pcgImKey(0) AS STRING, pcgImW(0) AS LONG, pcgImH(0) AS LONG, pcgImDict(0) AS STRING
REDIM SHARED pcgImData(0) AS STRING, pcgImMask(0) AS STRING, pcgImMaskDict(0) AS STRING
REDIM SHARED pcgImUsed(0) AS LONG, pcgImTurn(0) AS LONG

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
' its header row: the height, and where the last one is: page, top and bottom, and its part of the content
DIM SHARED pcgTbHH AS DOUBLE, pcgTbHPage AS LONG, pcgTbHTop AS DOUBLE, pcgTbHBot AS DOUBLE, pcgTbHAt AS LONG, pcgTbHEnd AS LONG
REDIM SHARED pcgTbCell(0) AS STRING

' what PdfPush keeps: the state the content of the page had, and what the program asked for
DIM SHARED pcgGsN AS LONG, pcgCap AS STRING, pcgEmCap AS STRING, pcgCapUsed AS LONG
DIM SHARED pcgAlpha AS LONG, pcgEmAlpha AS LONG, pcgAlN AS LONG, pcgMx(1 TO 6) AS DOUBLE
REDIM SHARED pcgAlDict(0) AS STRING
DIM SHARED pcgSkS(1 TO 32, 1 TO 12) AS STRING, pcgSkD(1 TO 32, 1 TO 10) AS DOUBLE, pcgSkPage(1 TO 32) AS LONG

' the path being drawn, gradients, bold and slanted letters made from the plain ones
DIM SHARED pcgPath AS STRING, pcgPathX AS DOUBLE, pcgPathY AS DOUBLE
DIM SHARED pcgExThai AS DOUBLE, pcgGrad AS LONG, pcgGradAt AS LONG, pcgShN AS LONG, pcgSyn AS LONG
REDIM SHARED pcgShDict(0) AS STRING

' templates; page 0 holds the content of the one being drawn (and of the look of a form field)
DIM SHARED pcgTpN AS LONG, pcgTpOn AS LONG, pcgTpKeep AS LONG, pcgCapOn AS LONG, pcgTpKeepD(1 TO 8) AS DOUBLE, pcgTpEm(1 TO 5) AS STRING
REDIM SHARED pcgTpKey(0) AS STRING, pcgTpW(0) AS DOUBLE, pcgTpH(0) AS DOUBLE, pcgTpC(0) AS STRING

' more about pages: their turn, template and colour; labels; the watermark
REDIM SHARED pcgPR(0) AS LONG, pcgPT(0) AS LONG, pcgPB(0) AS STRING
DIM SHARED pcgDefT AS LONG, pcgDefB AS STRING, pcgLbN AS LONG
REDIM SHARED pcgLbPage(0) AS LONG, pcgLbStyle(0) AS STRING, pcgLbPre(0) AS STRING, pcgLbStart(0) AS LONG
REDIM SHARED pcgPos(0) AS LONG
DIM SHARED pcgWm AS STRING, pcgWmFont AS LONG, pcgWmSize AS DOUBLE, pcgWmCol AS STRING, pcgWmTurn AS DOUBLE, pcgWmAlpha AS LONG

' columns: how many, the one being written, their left edge, width, gap, top, and the lowest line
DIM SHARED pcgColN AS LONG, pcgColI AS LONG, pcgColX AS DOUBLE, pcgColW AS DOUBLE, pcgColGap AS DOUBLE
DIM SHARED pcgColTop AS DOUBLE, pcgColLow AS DOUBLE

' bookmarks, anchors, headings and the table of contents
DIM SHARED pcgBkN AS LONG, pcgAcnN AS LONG, pcgHdN AS LONG
REDIM SHARED pcgBkText(0) AS STRING, pcgBkLevel(0) AS LONG, pcgBkPage(0) AS LONG, pcgBkY(0) AS DOUBLE
REDIM SHARED pcgAnKey(0) AS STRING, pcgAnSum(0) AS LONG, pcgAnPage(0) AS LONG, pcgAnY(0) AS DOUBLE
REDIM SHARED pcgHdText(0) AS STRING, pcgHdLevel(0) AS LONG, pcgHdPage(0) AS LONG, pcgHdY(0) AS DOUBLE, pcgHdFont(0) AS LONG
DIM SHARED pcgHsFont(1 TO 6) AS LONG, pcgHsSize(1 TO 6) AS DOUBLE, pcgHsCol(1 TO 6) AS STRING, pcgHsSyn(1 TO 6) AS LONG
DIM SHARED pcgTocOn AS LONG, pcgTocAfter AS LONG, pcgTocTitle AS STRING, pcgTocLevels AS LONG, pcgTocFont AS LONG
DIM SHARED pcgTocSize AS DOUBLE, pcgTocCol AS STRING, pcgTocW AS DOUBLE, pcgTocH AS DOUBLE, pcgTocM(1 TO 5) AS DOUBLE

' text with marks in it: its letters without the marks, the runs they are in, and its lines
DIM SHARED pcgRxPlain AS STRING, pcgRxN AS LONG, pcgRnN AS LONG, pcgRlN AS LONG
REDIM SHARED pcgRnAt(0) AS LONG, pcgRnFont(0) AS LONG, pcgRnSize(0) AS DOUBLE, pcgRnCol(0) AS STRING, pcgRnSyn(0) AS LONG
REDIM SHARED pcgRnLink(0) AS STRING, pcgRnDeco(0) AS LONG, pcgRnRise(0) AS DOUBLE, pcgRnBack(0) AS STRING
REDIM SHARED pcgRxCp(0) AS LONG, pcgRxAt(0) AS LONG, pcgRxCum(0) AS DOUBLE, pcgRxRun(0) AS LONG, pcgRxBrk(0) AS LONG
REDIM SHARED pcgRlS(0) AS LONG, pcgRlE(0) AS LONG, pcgRlH(0) AS DOUBLE, pcgRlB(0) AS DOUBLE, pcgRlLast(0) AS LONG
' what stands beside and behind the lines: the mark of a list, bars of quotations, a colour
DIM SHARED pcgFlMark AS STRING, pcgFlBars AS STRING, pcgFlBack AS STRING

' lists
DIM SHARED pcgLiN AS LONG, pcgLiStyle(1 TO 9) AS STRING, pcgLiCount(1 TO 9) AS LONG, pcgLiX(1 TO 9) AS DOUBLE

' cells with a look of their own: 1 to pcgGHn are the rows of the header, then the rows being made
DIM SHARED pcgGHn AS LONG, pcgGHr AS LONG, pcgGN AS LONG, pcgGR AS LONG, pcgGCol AS LONG, pcgGKind AS LONG
DIM SHARED pcgGBusy(1 TO 64) AS LONG
REDIM SHARED pcgCTxt(0) AS STRING, pcgCRow(0) AS LONG, pcgCCol(0) AS LONG, pcgCCols(0) AS LONG, pcgCRows(0) AS LONG
REDIM SHARED pcgCFont(0) AS LONG, pcgCSize(0) AS DOUBLE, pcgCInk(0) AS STRING, pcgCFill(0) AS STRING, pcgCAl(0) AS LONG
REDIM SHARED pcgCVal(0) AS LONG, pcgCRich(0) AS LONG, pcgCSyn(0) AS LONG, pcgCEdge(0) AS LONG, pcgCDone(0) AS LONG
REDIM SHARED pcgGh(0) AS DOUBLE
' the foot of the table and the sums of its columns: 1 since the last subtotal, 2 on this page, 3 all
DIM SHARED pcgTbFoot AS STRING, pcgTbFStyle AS STRING, pcgTbFFont AS LONG, pcgTbFSize AS DOUBLE, pcgTbFCol AS STRING
DIM SHARED pcgTbSum(1 TO 64, 1 TO 3) AS DOUBLE, pcgTbDec(1 TO 64) AS LONG, pcgTbComma(1 TO 64) AS LONG, pcgTbHere AS LONG

' the language, metadata, and whether there is a password (pagecraft_password)
DIM SHARED pcgLang AS STRING, pcgXmp AS LONG
DIM SHARED pcgPwOn AS LONG, pcgSeal AS LONG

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
    pcgK = 72 / 25.4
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
    REDIM pcgImUsed(0) AS LONG, pcgImTurn(0) AS LONG
    pcgLkN = 0: REDIM pcgLkPage(0) AS LONG, pcgLkRect(0) AS STRING, pcgLkUrl(0) AS STRING
    FOR i = 1 TO 6: pcgHF(i) = "": NEXT
    pcgHFOn(1) = 0: pcgHFOn(2) = 0
    pcgTbOn = 0: pcgTbBorder = 1: pcgTbPad = 1.5 * pcgK: pcgTbHFill = "0.9 0.9 0.9": pcgTbStripe = ""
    pcNewMore
END SUB

' The size of the pages added from now on: "A4" (the default), "A3", "A5",
' "Letter", "Legal", or "W x H" in the units of PdfUnit, such as "100x150".
' Add " landscape" for the long side across: "A4 landscape".
SUB PdfPageSize (size AS STRING)
    pcNeed
    pcSizeOf size, pcgDefW, pcgDefH
    pcgDefNew = -1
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
END SUB

' The margins of the pages: text wraps between left and right, and a new page
' begins before the bottom one. 15 mm each by default.
SUB PdfMargins (leftM AS DOUBLE, topM AS DOUBLE, rightM AS DOUBLE, bottomM AS DOUBLE)
    pcNeed
    pcgML = leftM * pcgK: pcgMT = topM * pcgK: pcgMR = rightM * pcgK: pcgMB = bottomM * pcgK
END SUB

' Adds a page and goes to its top-left margin. size: as for PdfPageSize, for
' this page and those its text and tables go on to ("" or left out: the size of PdfPageSize).
SUB PdfPage (OPTIONAL size AS STRING = "")
    DIM w AS DOUBLE, h AS DOUBLE
    pcNoSheet "PdfPage"
    pcLeavePage
    IF LEN(LTRIM$(size)) THEN pcSizeOf size, w, h ELSE w = pcgDefW: h = pcgDefH
    pcgPages = pcgPages + 1
    pcPageSlots pcgPages
    pcgPW(pcgPages) = w: pcgPH(pcgPages) = h: pcgPC(pcgPages) = ""
    pcgPR(pcgPages) = 0: pcgPT(pcgPages) = pcgDefT: pcgPB(pcgPages) = pcgDefB
    pcgPage = pcgPages: pcgDefNew = 0
    pcEmitReset
    pcgX = pcgML: pcgY = pcgMT
    pcColStart
END SUB

' Goes back to page n (1 to PdfPageCount) to add to it; PdfPage still adds a page at the end.
SUB PdfSetPage (n AS LONG)
    pcNoSheet "PdfSetPage"
    IF n < 1 OR n > pcgPages THEN pcFail "PdfSetPage: there is no page" + STR$(n)
    pcLeavePage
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
    IF pcgPage > 0 OR pcgCapOn <> 0 THEN PdfPageWidth# = pcgPW(pcgPage) / pcgK ELSE PdfPageWidth# = pcgDefW / pcgK
END FUNCTION

' The height of the page being written (of the next page before the first one).
FUNCTION PdfPageHeight#
    pcNeed
    IF pcgPage > 0 OR pcgCapOn <> 0 THEN PdfPageHeight# = pcgPH(pcgPage) / pcgK ELSE PdfPageHeight# = pcgDefH / pcgK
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
    IF pcgPage = 0 AND pcgCapOn = 0 THEN PdfPage
END SUB

SUB pcFail (msg AS STRING)
    PRINT "pagecraft: " + msg
    SYSTEM 1
END SUB

' The size of a page in points: "A4", "letter landscape", "100x150".
SUB pcSizeOf (size AS STRING, w AS DOUBLE, h AS DOUBLE)
    DIM s AS STRING, land AS LONG, port AS LONG, p AS LONG, t AS DOUBLE, mm AS DOUBLE
    mm = 72 / 25.4
    s = LCASE$(LTRIM$(RTRIM$(size)))
    p = INSTR(s, "landscape")
    IF p THEN land = -1: s = RTRIM$(LEFT$(s, p - 1))
    p = INSTR(s, "portrait")
    IF p THEN port = -1: s = RTRIM$(LEFT$(s, p - 1))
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
    IF (land AND h > w) OR (port AND w > h) THEN t = w: w = h: h = t
END SUB

' A number as PDF writes it: at most 3 decimals, no exponent.
FUNCTION pcN$ (v AS DOUBLE)
    DIM r AS _INTEGER64
    IF v >= 0 THEN
        r = INT(v * 1000 + 0.5)
        pcN$ = LTRIM$(STR$(r \ 1000)) + pcgFrac(r MOD 1000)
    ELSE
        r = INT(-v * 1000 + 0.5)
        IF r THEN pcN$ = "-" + LTRIM$(STR$(r \ 1000)) + pcgFrac(r MOD 1000) ELSE pcN$ = "0"
    END IF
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

' (LEN of an element of a string array copies the whole string first)
FUNCTION pcLen& (s AS STRING)
    pcLen& = LEN(s)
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
    pcBE16$ = CHR$((v AND 65280) \ 256) + CHR$(v AND 255)
END FUNCTION

FUNCTION pcBE32$ (v AS _INTEGER64)
    ' (AND first: \ of a number below 0 would lose its upper bytes)
    pcBE32$ = CHR$((v AND 4278190080&&) \ 16777216) + CHR$((v AND 16711680) \ 65536) + CHR$((v AND 65280) \ 256) + CHR$(v AND 255)
END FUNCTION

' 4 hex digits.
FUNCTION pcHex4$ (v AS LONG)
    pcHex4$ = MID$(pcgHex2, ((v \ 256) AND 255) * 2 + 1, 2) + MID$(pcgHex2, (v AND 255) * 2 + 1, 2)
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

' A web address as PDF wants it, in ASCII: other bytes (Thai, spaces) as %XX.
FUNCTION pcUri$ (s AS STRING)
    DIM i AS LONG, c AS LONG, r AS STRING
    r = ""
    FOR i = 1 TO LEN(s)
        c = ASC(s, i)
        IF c <= 32 OR c >= 127 THEN r = r + "%" + RIGHT$("0" + HEX$(c), 2) ELSE r = r + CHR$(c)
    NEXT
    pcUri$ = r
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
' "thai" and "thai-bold" need no PdfLoadFont: a Thai font of this computer.
SUB PdfFont (fontName AS STRING, OPTIONAL size AS DOUBLE = 0)
    DIM f AS LONG
    pcNeed
    f = pcFindFont(fontName)
    IF f = 0 THEN f = pcThaiFont(fontName)
    IF f = 0 THEN pcFail "PdfFont: no font called " + fontName + " (PdfLoadFont loads a .ttf file)"
    pcgFont = f
    IF size > 0 THEN pcgSize = size
END SUB

' "thai" and "thai-bold" without a PdfLoadFont: a font with Thai letters of this computer
' (Tahoma on Windows, Loma or Garuda on Linux, Thonburi on macOS). 0 for other names.
FUNCTION pcThaiFont& (fontName AS STRING)
    DIM k AS STRING, p AS STRING, plain AS STRING
    pcThaiFont& = 0
    k = LCASE$(LTRIM$(RTRIM$(fontName)))
    IF k <> "thai" AND k <> "thai-bold" THEN EXIT FUNCTION
    plain = "tahoma.ttf;Loma.ttf;Garuda.ttf;NotoSansThai-Regular.ttf;Thonburi.ttc;Sarabun-Regular.ttf"
    IF k = "thai-bold" THEN p = PdfFindFont("tahomabd.ttf;Loma-Bold.ttf;Garuda-Bold.ttf;NotoSansThai-Bold.ttf;Sarabun-Bold.ttf")
    IF p = "" THEN p = PdfFindFont(plain)
    IF p = "" THEN pcFail "PdfFont: found no font with Thai letters on this computer (PdfLoadFont loads a .ttf file)"
    PdfLoadFont k, p
    pcThaiFont& = pcFindFont(k)
END FUNCTION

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
    REDIM _PRESERVE pcgFGdef(n) AS LONG, pcgFMk(n) AS STRING, pcgFAt(n) AS LONG, pcgFPs(n) AS STRING
    REDIM _PRESERVE pcgFDir(n) AS STRING, pcgFMode(n) AS LONG, pcgFGs(n) AS STRING, pcgFGl(n) AS STRING, pcgFLu(n) AS LONG, pcgFMac(n) AS LONG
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
    REDIM pcgFGdef(0) AS LONG, pcgFMk(0) AS STRING, pcgFAt(0) AS LONG, pcgFPs(0) AS STRING
    REDIM pcgFDir(0) AS STRING, pcgFMode(0) AS LONG, pcgFGs(0) AS STRING, pcgFGl(0) AS STRING, pcgFLu(0) AS LONG, pcgFMac(0) AS LONG
    pcgWdN = 0: REDIM pcgWd(0) AS _UNSIGNED INTEGER
    pcgGlN = 0: REDIM pcgGlW(0) AS LONG, pcgGlC(0) AS LONG, pcgGlU(0) AS LONG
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
    IF LEN(pcgHex2) = 0 THEN
        ' these stay the same for every document
        FOR k = 1 TO 8
            s = pcStdWidthData(k)
            FOR c = 32 TO 255
                pcgStdW(k, c) = VAL("&H" + MID$(s, (c - 32) * 3 + 1, 3))
            NEXT
        NEXT
        FOR c = 0 TO 255: pcgHex2 = pcgHex2 + RIGHT$("0" + HEX$(c), 2): NEXT
        FOR c = 1 TO 999
            s = "." + RIGHT$("00" + pcI(c), 3)
            DO WHILE RIGHT$(s, 1) = "0": s = LEFT$(s, LEN(s) - 1): LOOP
            pcgFrac(c) = s
        NEXT
    END IF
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
    IF cp < 32 OR cp = 127 OR cp = &HAD THEN pcWinAnsi& = -1: EXIT FUNCTION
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
    DIM upm AS LONG, ps AS STRING, cnt AS LONG, so AS LONG, nid AS LONG, sl AS LONG, sp AS LONG, j AS LONG, full AS LONG
    k = LCASE$(LTRIM$(RTRIM$(fontName)))
    IF LEN(k) = 0 THEN pcFail "PdfLoadFont: the font needs a name"
    f = pcFindFont(k)
    IF f > 0 AND f <= 14 THEN pcFail "PdfLoadFont: " + fontName + " is the name of a standard font"
    ofs = 0
    IF LEFT$(d, 4) = "ttcf" THEN ofs = pcU32(d, 12)
    IF MID$(d, ofs + 1, 4) = "OTTO" THEN pcFail what + ": an OpenType font with PostScript outlines (CFF); pagecraft embeds TrueType (.ttf) fonts"
    IF pcU32(d, ofs) <> &H10000 AND MID$(d, ofs + 1, 4) <> "true" THEN pcFail what + ": not a TrueType font"
    SELECT CASE LCASE$(LTRIM$(RTRIM$(embed)))
        CASE "full": full = -1
        CASE "subset": full = 0
        CASE ELSE: pcFail "PdfLoadFont: embed is " + CHR$(34) + "subset" + CHR$(34) + " or " + CHR$(34) + "full" + CHR$(34)
    END SELECT
    ' the same font again stays the one it is; another one under the name of a loaded font is
    ' a new font: what is written already keeps the font it was written in
    IF f THEN
        IF pcgFData(f) = d THEN pcgFFull(f) = full: EXIT SUB
        pcgFKey(f) = " "
    END IF
    pcgFN = pcgFN + 1: pcFontSlots pcgFN
    IF f > 0 AND f = pcgFont THEN pcgFont = pcgFN
    f = pcgFN
    pcgFKey(f) = k: pcgFType(f) = 2: pcgFData(f) = d: pcgFUsed(f) = 0
    pcgFFull(f) = full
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
    IF pcTab(f, "head", ln) + 54 > LEN(d) OR ln < 54 OR pcU16(d, maxp + 4) = 0 THEN pcFail what + ": a broken font"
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
    t = pcLayoutTab(f, d, "GDEF")
    IF t >= 0 THEN
        IF pcW(t + 4) THEN pcgFGdef(f) = t + pcW(t + 4)
        IF pcW(t + 10) THEN pcgFMac(f) = t + pcW(t + 10)
    END IF
    pcGlyphs f, d
    pcgFMk(f) = pcMarkLookups(pcLayoutTab(f, d, "GPOS"))
    t = pcLayoutTab(f, d, "GSUB"): pcgFLu(f) = 0
    IF t >= 0 THEN pcgFLu(f) = t + pcW(t + 8)
    pcgFGs(f) = pcSubstLookups(t, "thai")
    pcgFGl(f) = pcSubstLookups(t, "DFLT latn cyrl grek")
    pcLookupBits f, pcgFGs(f), 0
    pcLookupBits f, pcgFGl(f), pcLen(pcgFGs(f)) \ 4
    IF LEN(pcgFMk(f)) THEN
        pcgFMode(f) = 1
    ELSEIF pcGid(f, &HF701&) > 0 AND pcGid(f, &HF70A&) > 0 THEN
        pcgFMode(f) = 2
    ELSE
        pcgFMode(f) = 3
    END IF
    pcgFSpace(f) = pcAdv(f, pcGid(f, 32)) * 1000 / upm
END SUB

' Puts a table of OpenType layout of font f, whose file is d, with those that pcW reads; its place
' there (-1 when the font has none).
FUNCTION pcLayoutTab& (f AS LONG, d AS STRING, tag AS STRING)
    DIM t AS LONG, ln AS LONG, i AS LONG, at AS LONG
    pcLayoutTab& = -1
    t = pcTab(f, tag, ln)
    IF t < 0 OR t >= LEN(d) THEN EXIT FUNCTION
    IF ln > LEN(d) - t THEN ln = LEN(d) - t
    ' (place 0 stays free: there is no table when the place is 0)
    at = pcgWdN + 2: pcgWdN = at + ln \ 2
    REDIM _PRESERVE pcgWd(pcgWdN) AS _UNSIGNED INTEGER
    FOR i = 0 TO ln \ 2 - 1
        pcgWd(at + i) = ASC(d, t + 2 * i + 1) * 256& + ASC(d, t + 2 * i + 2)
    NEXT
    pcLayoutTab& = at * 2
END FUNCTION

' The number of 16 bits, of 16 bits with a sign, and of 32 bits at a place in these tables.
FUNCTION pcW& (at AS LONG)
    IF at >= 0 AND at < pcgWdN * 2 THEN pcW& = pcgWd(at \ 2) ELSE pcW& = 0
END FUNCTION

FUNCTION pcSW& (at AS LONG)
    IF pcW(at) >= 32768 THEN pcSW& = pcW(at) - 65536 ELSE pcSW& = pcW(at)
END FUNCTION

FUNCTION pcW32& (at AS LONG)
    IF pcW(at) >= 32768 THEN pcW32& = 2147483647 ELSE pcW32& = pcW(at) * 65536 + pcW(at + 2)
END FUNCTION

' The 4 letters there.
FUNCTION pcTagAt$ (at AS LONG)
    pcTagAt$ = pcBE32(pcW(at) * 65536&& + pcW(at + 2))
END FUNCTION

' Notes the widths and the classes of the glyphs of font f, whose file is d.
SUB pcGlyphs (f AS LONG, d AS STRING)
    DIM at AS LONG, n AS LONG, g AS LONG, i AS LONG, k AS LONG, t AS LONG, a AS LONG, b AS LONG, c AS LONG
    at = pcgGlN: n = pcgFNumG(f): pcgFAt(f) = at: pcgGlN = at + n
    REDIM _PRESERVE pcgGlW(at + n) AS LONG, pcgGlC(at + n) AS LONG, pcgGlU(at + n) AS LONG
    FOR g = 0 TO n - 1
        i = g
        IF i >= pcgFNumHM(f) THEN i = pcgFNumHM(f) - 1
        pcgGlW(at + g) = pcU16(d, pcgFHmtx(f) + 4 * i): pcgGlC(at + g) = 0: pcgGlU(at + g) = 0
    NEXT
    t = pcgFGdef(f)
    IF t = 0 THEN EXIT SUB
    IF pcW(t) = 1 THEN
        a = pcW(t + 2)
        FOR i = 0 TO pcW(t + 4) - 1
            IF a + i < n THEN pcgGlC(at + a + i) = pcW(t + 6 + 2 * i) AND 7
        NEXT
    ELSE
        FOR k = 0 TO pcW(t + 2) - 1
            a = pcW(t + 4 + 6 * k): b = pcW(t + 6 + 6 * k): c = pcW(t + 8 + 6 * k) AND 7
            IF b >= n THEN b = n - 1
            FOR g = a TO b: pcgGlC(at + g) = c: NEXT
        NEXT
    END IF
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
FUNCTION pcGid& (f AS LONG, cp AS LONG)
    DIM key AS _INTEGER64, h AS LONG
    key = f * 4294967296&& + cp + 1
    h = (cp XOR f * 977) AND 4095
    IF pcgGcK(h) <> key THEN
        pcgGcG(h) = pcGidFind(f, cp): pcgGcK(h) = key
        IF pcgFGdef(f) THEN pcgGcM(h) = (pcGClass(f, pcgGcG(h)) = 3) ELSE pcgGcM(h) = pcCpMark(cp)
        IF pcgGcM(h) = 0 AND pcCpMark(cp) AND pcAdv(f, pcgGcG(h)) = 0 THEN pcgGcM(h) = -1
    END IF
    pcGid& = pcgGcG(h)
END FUNCTION

FUNCTION pcGidFind& (f AS LONG, cpIn AS LONG)
    DIM t AS LONG, segX2 AS LONG, lo AS LONG, hi AS LONG, md AS LONG, e AS LONG, st AS LONG
    DIM delta AS LONG, ro AS LONG, g AS LONG, n AS LONG, gs AS LONG, ge AS LONG, cp AS LONG
    cp = cpIn
    t = pcgFCmap(f)
    IF pcgFCmapSym(f) AND cp < 256 THEN cp = cp + &HF000&
    IF pcgFCmapFmt(f) = 4 THEN
        IF cp > 65535 THEN pcGidFind& = 0: EXIT FUNCTION
        segX2 = pcU16(pcgFData(f), t + 6)
        lo = 0: hi = segX2 \ 2 - 1
        DO WHILE lo < hi
            md = (lo + hi) \ 2
            IF pcU16(pcgFData(f), t + 14 + md * 2) < cp THEN lo = md + 1 ELSE hi = md
        LOOP
        e = pcU16(pcgFData(f), t + 14 + lo * 2)
        st = pcU16(pcgFData(f), t + 16 + segX2 + lo * 2)
        IF cp > e OR cp < st THEN pcGidFind& = 0: EXIT FUNCTION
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
        ' a damaged font may say it has more groups than it has bytes
        lo = (pcLen(pcgFData(f)) - t) \ 12
        IF n > lo THEN n = lo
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
    pcGidFind& = g
END FUNCTION

' The advance width of glyph g (font units).
FUNCTION pcAdv& (f AS LONG, g AS LONG)
    IF g < 0 OR g >= pcgFNumG(f) THEN pcAdv& = 0 ELSE pcAdv& = pcgGlW(pcgFAt(f) + g)
END FUNCTION

' Where the outline of glyph g starts in the font file d and how long it is.
FUNCTION pcGlyphAt& (f AS LONG, d AS STRING, g AS LONG, ln AS LONG)
    DIM a AS LONG, b AS LONG
    IF g < 0 OR g >= pcgFNumG(f) THEN ln = 0: pcGlyphAt& = 0: EXIT FUNCTION
    IF pcgFLocaFmt(f) = 0 THEN
        a = pcU16(d, pcgFLoca(f) + 2 * g) * 2: b = pcU16(d, pcgFLoca(f) + 2 * g + 2) * 2
    ELSE
        a = pcU32(d, pcgFLoca(f) + 4 * g): b = pcU32(d, pcgFLoca(f) + 4 * g + 4)
    END IF
    IF b < a THEN b = a
    ln = b - a
    pcGlyphAt& = pcgFGlyf(f) + a
END FUNCTION

' The box of the outline of glyph g; 0 when the glyph is empty.
FUNCTION pcGlyphBox& (f AS LONG, g AS LONG, x0 AS DOUBLE, y0 AS DOUBLE, x1 AS DOUBLE, y1 AS DOUBLE)
    pcGlyphBox& = pcBoxIn(f, pcgFData(f), g, x0, y0, x1, y1)
END FUNCTION

FUNCTION pcBoxIn& (f AS LONG, d AS STRING, g AS LONG, x0 AS DOUBLE, y0 AS DOUBLE, x1 AS DOUBLE, y1 AS DOUBLE)
    DIM o AS LONG, ln AS LONG
    o = pcGlyphAt(f, d, g, ln)
    IF ln < 10 THEN x0 = 0: y0 = 0: x1 = 0: y1 = 0: pcBoxIn& = 0: EXIT FUNCTION
    x0 = pcS16(d, o + 2): y0 = pcS16(d, o + 4): x1 = pcS16(d, o + 6): y1 = pcS16(d, o + 8)
    pcBoxIn& = -1
END FUNCTION

' The class of glyph g in GDEF (1 base, 2 ligature, 3 mark, 4 component; 0 unknown).
FUNCTION pcGClass& (f AS LONG, g AS LONG)
    IF g < 0 OR g >= pcgFNumG(f) THEN pcGClass& = 0 ELSE pcGClass& = pcgGlC(pcgFAt(f) + g) AND 7
END FUNCTION

' The class of glyph g in the ClassDef table at t.
FUNCTION pcClassOf& (t AS LONG, g AS LONG)
    DIM st AS LONG, n AS LONG, lo AS LONG, hi AS LONG, md AS LONG
    pcClassOf& = 0
    IF pcW(t) = 1 THEN
        st = pcW(t + 2): n = pcW(t + 4)
        IF g >= st AND g < st + n THEN pcClassOf& = pcW(t + 6 + 2 * (g - st))
    ELSE
        n = pcW(t + 2): lo = 0: hi = n - 1
        DO WHILE lo <= hi
            md = (lo + hi) \ 2
            IF g < pcW(t + 4 + md * 6) THEN
                hi = md - 1
            ELSEIF g > pcW(t + 6 + md * 6) THEN
                lo = md + 1
            ELSE
                pcClassOf& = pcW(t + 8 + md * 6): EXIT FUNCTION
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
FUNCTION pcCov& (t AS LONG, g AS LONG)
    DIM key AS _INTEGER64, h AS LONG
    IF g < 0 THEN pcCov& = -1: EXIT FUNCTION
    key = t * 65536&& + g + 1
    h = (t * 31&& + g * 7&&) AND 4095
    IF pcgVcK(h) <> key THEN pcgVcI(h) = pcCovFind(t, g): pcgVcK(h) = key
    pcCov& = pcgVcI(h)
END FUNCTION

FUNCTION pcCovFind& (t AS LONG, g AS LONG)
    DIM n AS LONG, lo AS LONG, hi AS LONG, md AS LONG, v AS LONG
    n = pcW(t + 2): lo = 0: hi = n - 1
    pcCovFind& = -1
    IF pcW(t) = 1 THEN
        DO WHILE lo <= hi
            md = (lo + hi) \ 2: v = pcW(t + 4 + md * 2)
            IF g < v THEN
                hi = md - 1
            ELSEIF g > v THEN
                lo = md + 1
            ELSE
                pcCovFind& = md: EXIT FUNCTION
            END IF
        LOOP
    ELSE
        DO WHILE lo <= hi
            md = (lo + hi) \ 2
            IF g < pcW(t + 4 + md * 6) THEN
                hi = md - 1
            ELSEIF g > pcW(t + 6 + md * 6) THEN
                lo = md + 1
            ELSE
                pcCovFind& = pcW(t + 8 + md * 6) + g - pcW(t + 4 + md * 6): EXIT FUNCTION
            END IF
        LOOP
    END IF
END FUNCTION

' The subtables (type byte + offset) of the GPOS lookups of the features mark,
' mkmk, abvm and blwm that are MarkToBase (4) or MarkToMark (6).
FUNCTION pcMarkLookups$ (g AS LONG)
    DIM fl AS LONG, ll AS LONG, nf AS LONG, i AS LONG, rec AS LONG, tg AS STRING
    DIM fo AS LONG, cnt AS LONG, k AS LONG, li AS LONG, nl AS LONG, want AS STRING, r AS STRING
    DIM lo AS LONG, typ AS LONG, nsub AS LONG, s AS LONG, so AS LONG, t AS LONG
    pcMarkLookups$ = ""
    IF g < 0 THEN EXIT FUNCTION
    fl = g + pcW(g + 6): ll = g + pcW(g + 8)
    nf = pcW(fl): nl = pcW(ll)
    IF nl = 0 THEN EXIT FUNCTION
    want = STRING$(nl, 0)
    FOR i = 0 TO nf - 1
        rec = fl + 2 + 6 * i: tg = pcTagAt(rec)
        IF tg = "mark" OR tg = "mkmk" OR tg = "abvm" OR tg = "blwm" THEN
            fo = fl + pcW(rec + 4): cnt = pcW(fo + 2)
            FOR k = 0 TO cnt - 1
                li = pcW(fo + 4 + 2 * k)
                IF li < nl THEN ASC(want, li + 1) = 1
            NEXT
        END IF
    NEXT
    r = ""
    FOR li = 0 TO nl - 1
        IF ASC(want, li + 1) THEN
            lo = ll + pcW(ll + 2 + 2 * li)
            typ = pcW(lo): nsub = pcW(lo + 4)
            FOR s = 0 TO nsub - 1
                so = lo + pcW(lo + 6 + 2 * s): t = typ
                IF t = 9 THEN t = pcW(so + 2): so = so + pcW32(so + 4)
                IF (t = 4 OR t = 6) AND pcW(so) = 1 THEN r = r + CHR$(t) + pcBE32(so)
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
    FOR i = 0 TO 4095: pcgGcK(i) = 0: pcgVcK(i) = 0: NEXT
    FOR i = 0 TO 63: pcgLuK(i) = 0: NEXT
    pcgAcN = 0
END SUB

FUNCTION pcAttachFind& (f AS LONG, kind AS LONG, m AS LONG, b AS LONG, dx AS DOUBLE, dy AS DOUBLE)
    DIM i AS LONG, s AS LONG, mi AS LONG, bi AS LONG, ncls AS LONG, ma AS LONG, ba AS LONG
    DIM mcl AS LONG, mAnc AS LONG, o AS LONG, bAnc AS LONG, mk AS STRING
    mk = pcgFMk(f)
    FOR i = 1 TO LEN(mk) STEP 5
        IF ASC(mk, i) = kind THEN
            s = pcU32(mk, i)
            mi = pcCov(s + pcW(s + 2), m)
            IF mi >= 0 THEN
                bi = pcCov(s + pcW(s + 4), b)
                IF bi >= 0 THEN
                    ncls = pcW(s + 6)
                    ma = s + pcW(s + 8): ba = s + pcW(s + 10)
                    mcl = pcW(ma + 2 + mi * 4)
                    mAnc = ma + pcW(ma + 4 + mi * 4)
                    o = pcW(ba + 2 + (bi * ncls + mcl) * 2)
                    IF o > 0 AND mcl < ncls THEN
                        bAnc = ba + o
                        dx = pcSW(bAnc + 2) - pcSW(mAnc + 2)
                        dy = pcSW(bAnc + 4) - pcSW(mAnc + 4)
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
    DIM at AS LONG, nThai AS LONG
    f = pcgFont
    IF LEN(s) + 2 > UBOUND(pcgCp) THEN pcShapeSlots LEN(s) + 2
    raw = (f = 13 OR f = 14)
    n = 0: i = 1
    DO WHILE i <= LEN(s)
        n = n + 1
        cp = ASC(s, i): nx = i + 1
        IF cp >= 128 AND NOT raw THEN
            ' Thai, the most frequent text of 3 bytes, is read here
            j = 0
            IF cp = 224 AND i + 2 <= LEN(s) THEN j = ASC(s, i + 1): k = ASC(s, i + 2)
            IF (j = 184 OR j = 185) AND (k AND 192) = 128 THEN
                cp = (j AND 63) * 64 + (k AND 63): nx = i + 3
            ELSE
                cp = pcUtf8(s, i, nx)
            END IF
        END IF
        pcgCp(n) = cp: pcgCb(n) = i: i = nx
    LOOP
    pcgCb(n + 1) = LEN(s) + 1: pcgCp(n + 1) = 0: pcgCp(0) = 0
    pcgCN = n
    pn = 0
    IF pcgFType(f) = 1 THEN
        FOR i = 1 TO n
            j = pcgCp(i)
            IF j < 32 OR j > 126 THEN IF NOT raw THEN j = pcWinAnsi(j)
            k = 0
            IF j >= 32 AND j <= 255 THEN
                IF pcgFBase(f) THEN k = pcgStdW(pcgFBase(f), j) ELSE k = 600
            END IF
            IF k = 0 AND j >= 0 AND NOT raw THEN j = 63: k = pcStdWidth(f, j)
            pcgGId(i) = j: pcgGY(i) = 0: pcgGM(i) = 0: pcgGX(i) = pn: pcgGA(i) = k
            pn = pn + k
        NEXT
        pcShape# = pn: EXIT FUNCTION
    END IF
    mode = pcgFMode(f)
    FOR i = 1 TO n
        cp = pcgCp(i)
        SELECT CASE cp
            CASE 0 TO 8, 10 TO 31, &H200B TO &H200D, &HFEFF&, &HAD: pcgGId(i) = -1: pcgGM(i) = 0
            CASE 9: pcgGId(i) = pcGid(f, 32): pcgGM(i) = (pcGClass(f, pcgGId(i)) = 3)
            CASE ELSE
                ' most letters were looked up before: read what pcGid keeps
                j = (cp XOR f * 977) AND 4095
                IF pcgGcK(j) = f * 4294967296&& + cp + 1 THEN pcgGId(i) = pcgGcG(j) ELSE pcgGId(i) = pcGid(f, cp)
                pcgGM(i) = pcgGcM(j)
        END SELECT
    NEXT
    j = 0: k = 0
    FOR i = 1 TO n
        IF pcgCp(i) >= &HE00 AND pcgCp(i) <= &HE7F THEN j = -1 ELSE IF pcgCp(i) >= &H300 THEN k = -1
    NEXT
    at = pcgFAt(f)
    nThai = pcLen(pcgFGs(f)) \ 4: nk = pcLen(pcgFGl(f)) \ 4
    IF j AND nThai > 0 THEN pcSubstitute f, pcgFGs(f), 0
    IF k AND nk > 0 THEN pcSubstitute f, pcgFGl(f), nThai
    IF (j OR k) AND nThai + nk > 0 AND pcgFGdef(f) <> 0 THEN
        FOR i = 1 TO n
            IF pcgGId(i) >= 0 THEN
                IF (pcgGlC(at + pcgGId(i)) AND 7) = 3 THEN
                    pcgGM(i) = -1
                ELSEIF pcgGM(i) THEN
                    pcgGM(i) = pcCpMark(pcgCp(i))
                END IF
            END IF
        NEXT
    END IF
    IF mode = 2 THEN pcThaiPua f
    gap = pcgFUpm(f) * 0.04
    bs = 0: pm = 0
    FOR i = 1 TO n
        pcgGY(i) = 0: pcgGX(i) = pn: pcgGA(i) = 0
        IF pcgGId(i) < 0 THEN _CONTINUE
        IF NOT pcgGM(i) THEN
            pcgGA(i) = pcgGlW(at + pcgGId(i))
            pn = pn + pcgGA(i)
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
FUNCTION pcSubstLookups$ (g AS LONG, scripts AS STRING)
    DIM fl AS LONG, ll AS LONG, sl AS LONG, nf AS LONG, nl AS LONG, i AS LONG, rec AS LONG
    DIM fo AS LONG, cnt AS LONG, k AS LONG, li AS LONG, want AS STRING, r AS STRING, ns AS LONG, so AS LONG
    DIM ls AS LONG, fi AS LONG, tg AS STRING, sp AS LONG, found AS LONG
    pcSubstLookups$ = ""
    IF g < 0 THEN EXIT FUNCTION
    sl = g + pcW(g + 4): fl = g + pcW(g + 6): ll = g + pcW(g + 8)
    nf = pcW(fl): nl = pcW(ll): ns = pcW(sl)
    IF nl = 0 THEN EXIT FUNCTION
    want = STRING$(nl, 0)
    found = 0
    FOR sp = 1 TO LEN(scripts) STEP 5
        tg = LEFT$(MID$(scripts, sp, 4) + "    ", 4)
        FOR i = 0 TO ns - 1
            rec = sl + 2 + 6 * i
            IF pcTagAt(rec) = tg AND found = 0 THEN
                so = sl + pcW(rec + 4)
                IF pcW(so) THEN
                    found = -1
                    ls = so + pcW(so)
                    cnt = pcW(ls + 4)
                    FOR k = -1 TO cnt - 1
                        IF k < 0 THEN fi = pcW(ls + 2) ELSE fi = pcW(ls + 6 + 2 * k)
                        IF fi < nf THEN
                            rec = fl + 2 + 6 * fi
                            IF pcTagAt(rec) = "ccmp" THEN
                                fo = fl + pcW(rec + 4)
                                FOR li = 0 TO pcW(fo + 2) - 1
                                    IF pcW(fo + 4 + 2 * li) < nl THEN ASC(want, pcW(fo + 4 + 2 * li) + 1) = 1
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
        IF ASC(want, li + 1) THEN r = r + pcBE32(ll + pcW(ll + 2 + 2 * li))
    NEXT
    pcSubstLookups$ = r
END FUNCTION

' The type of a lookup and its subtables (offsets, through Extension lookups).
FUNCTION pcLookupType& (lo AS LONG, subs AS STRING)
    DIM typ AS LONG, n AS LONG, s AS LONG, so AS LONG, t AS LONG, h AS LONG
    h = (lo \ 2) AND 63
    IF pcgLuK(h) <> lo THEN
        typ = pcW(lo): n = pcW(lo + 4)
        subs = "": t = typ
        FOR s = 0 TO n - 1
            so = lo + pcW(lo + 6 + 2 * s)
            IF typ = 7 THEN t = pcW(so + 2): so = so + pcW32(so + 4)
            subs = subs + pcBE32(so)
        NEXT
        pcgLuK(h) = lo: pcgLuT(h) = t: pcgLuS(h) = subs
    END IF
    subs = pcgLuS(h): pcLookupType& = pcgLuT(h)
END FUNCTION

' -1 when a lookup with flag fl looks past glyph g.
FUNCTION pcSkip& (f AS LONG, fl AS LONG, g AS LONG)
    DIM c AS LONG, mt AS LONG
    pcSkip& = 0
    IF g < 0 THEN pcSkip& = -1: EXIT FUNCTION
    IF fl = 0 OR pcgFGdef(f) = 0 THEN EXIT FUNCTION
    c = pcGClass(f, g)
    IF (fl AND 2) <> 0 AND c = 1 THEN pcSkip& = -1
    IF (fl AND 4) <> 0 AND c = 2 THEN pcSkip& = -1
    IF (fl AND 8) <> 0 AND c = 3 THEN pcSkip& = -1
    mt = (fl \ 256) AND 255
    IF mt > 0 AND c = 3 AND pcgFMac(f) > 0 THEN
        IF pcClassOf(pcgFMac(f), g) <> mt THEN pcSkip& = -1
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

' The bit of lookup number k of a font in pcgGlC. With more than 28 lookups some share a bit, which
' only says that a lookup can begin at the glyph: its tables are read then.
FUNCTION pcLookupBit& (k AS LONG)
    pcLookupBit& = 8 * 2 ^ (k MOD 28)
END FUNCTION

' Notes at which glyphs each of the lookups can begin; first is the number of the first one.
SUB pcLookupBits (f AS LONG, lookups AS STRING, first AS LONG)
    DIM k AS LONG, typ AS LONG, subs AS STRING, s AS LONG, t AS LONG, fmt AS LONG, nb AS LONG, bit AS LONG
    FOR k = 1 TO LEN(lookups) STEP 4
        bit = pcLookupBit(first + k \ 4)
        typ = pcLookupType(pcU32(lookups, k - 1), subs)
        FOR s = 1 TO LEN(subs) STEP 4
            t = pcU32(subs, s - 1)
            fmt = pcW(t)
            IF typ = 1 OR (typ = 6 AND fmt < 3) THEN
                pcCovSet f, t + pcW(t + 2), bit
            ELSEIF typ = 6 AND fmt = 3 THEN
                nb = pcW(t + 2)
                IF pcW(t + 4 + 2 * nb) > 0 THEN pcCovSet f, t + pcW(t + 4 + 2 * nb + 2), bit
            END IF
        NEXT
    NEXT
END SUB

SUB pcCovSet (f AS LONG, t AS LONG, bit AS LONG)
    DIM n AS LONG, i AS LONG, g AS LONG, a AS LONG, b AS LONG, at AS LONG
    n = pcW(t + 2): at = pcgFAt(f)
    FOR i = 0 TO n - 1
        IF pcW(t) = 1 THEN
            a = pcW(t + 4 + 2 * i): b = a
        ELSE
            a = pcW(t + 4 + 6 * i): b = pcW(t + 6 + 6 * i)
        END IF
        IF b >= pcgFNumG(f) THEN b = pcgFNumG(f) - 1
        FOR g = a TO b: pcgGlC(at + g) = pcgGlC(at + g) OR bit: NEXT
    NEXT
END SUB

' Applies the ccmp lookups to the glyphs of the text; first is the number of the first one.
SUB pcSubstitute (f AS LONG, lookups AS STRING, first AS LONG)
    DIM k AS LONG, lo AS LONG, fl AS LONG, typ AS LONG, subs AS STRING, i AS LONG, s AS LONG, ng AS LONG
    DIM at AS LONG, seen AS LONG, bit AS LONG
    ' the lookups that can begin at one of the glyphs
    at = pcgFAt(f)
    FOR i = 1 TO pcgCN
        IF pcgGId(i) >= 0 THEN seen = seen OR pcgGlC(at + pcgGId(i))
    NEXT
    IF seen < 8 THEN EXIT SUB
    FOR k = 1 TO LEN(lookups) STEP 4
        bit = pcLookupBit(first + k \ 4)
        IF (seen AND bit) = 0 THEN _CONTINUE
        lo = pcU32(lookups, k - 1)
        fl = pcW(lo + 2)
        typ = pcLookupType(lo, subs)
        IF typ = 1 OR typ = 6 THEN
            FOR i = 1 TO pcgCN
                IF pcgGId(i) < 0 THEN _CONTINUE
                IF (pcgGlC(at + pcgGId(i)) AND bit) = 0 THEN _CONTINUE
                IF NOT pcSkip(f, fl, pcgGId(i)) THEN
                    FOR s = 1 TO LEN(subs) STEP 4
                        ' (a new glyph may be one that a later lookup begins at)
                        IF typ = 1 THEN
                            IF pcSingle(f, pcU32(subs, s - 1), pcgGId(i), ng) THEN pcgGId(i) = ng: seen = -1: EXIT FOR
                        ELSE
                            IF pcChain(f, pcU32(subs, s - 1), fl, i) THEN seen = -1: EXIT FOR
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
    ci = pcCov(t + pcW(t + 2), g)
    IF ci < 0 THEN EXIT FUNCTION
    IF pcW(t) = 1 THEN
        ng = (g + pcW(t + 4)) AND 65535
    ELSE
        IF ci >= pcW(t + 4) THEN EXIT FUNCTION
        ng = pcW(t + 6 + 2 * ci)
    END IF
    IF ng >= pcgFNumG(f) THEN EXIT FUNCTION
    pcSingle& = -1
END FUNCTION

' Applies lookup number li (of the GSUB lookup list) at glyph i: its single substitutions.
SUB pcApplyAt (f AS LONG, li AS LONG, i AS LONG)
    DIM ll AS LONG, lo AS LONG, subs AS STRING, s AS LONG, ng AS LONG
    IF i < 1 OR i > pcgCN THEN EXIT SUB
    IF pcgGId(i) < 0 THEN EXIT SUB
    ll = pcgFLu(f)
    IF li >= pcW(ll) THEN EXIT SUB
    lo = ll + pcW(ll + 2 + 2 * li)
    IF pcLookupType(lo, subs) <> 1 THEN EXIT SUB
    FOR s = 1 TO LEN(subs) STEP 4
        IF pcSingle(f, pcU32(subs, s - 1), pcgGId(i), ng) THEN pcgGId(i) = ng: EXIT SUB
    NEXT
END SUB

' A chained context substitution (formats 2 and 3) at glyph i; -1 when it applied.
FUNCTION pcChain& (f AS LONG, t AS LONG, fl AS LONG, i AS LONG)
    DIM fmt AS LONG, nb AS LONG, ni AS LONG, na AS LONG, ns AS LONG, p AS LONG, k AS LONG, j AS LONG
    DIM ok AS LONG, cbt AS LONG, cin AS LONG, cla AS LONG, setOff AS LONG
    DIM nr AS LONG, r AS LONG, ro AS LONG, cl AS LONG, sq AS LONG
    fmt = pcW(t)
    pcChain& = 0
    IF fmt = 3 THEN
        nb = pcW(t + 2): p = t + 4 + 2 * nb
        ni = pcW(p): p = p + 2 + 2 * ni
        na = pcW(p): p = p + 2 + 2 * na
        ns = pcW(p)
        IF ni = 0 OR ni > 31 THEN EXIT FUNCTION
        ' input
        j = i
        FOR k = 0 TO ni - 1
            IF k > 0 THEN j = pcNextG(f, fl, j, 1)
            IF j = 0 THEN EXIT FUNCTION
            IF pcCov(t + pcW(t + 4 + 2 * nb + 2 + 2 * k), pcgGId(j)) < 0 THEN EXIT FUNCTION
            pcgSeq(k) = j
        NEXT
        ' backtrack, the nearest first
        j = i
        FOR k = 0 TO nb - 1
            j = pcNextG(f, fl, j, -1)
            IF j = 0 THEN EXIT FUNCTION
            IF pcCov(t + pcW(t + 4 + 2 * k), pcgGId(j)) < 0 THEN EXIT FUNCTION
        NEXT
        ' lookahead
        j = pcgSeq(ni - 1)
        FOR k = 0 TO na - 1
            j = pcNextG(f, fl, j, 1)
            IF j = 0 THEN EXIT FUNCTION
            IF pcCov(t + pcW(t + 4 + 2 * nb + 2 + 2 * ni + 2 + 2 * k), pcgGId(j)) < 0 THEN EXIT FUNCTION
        NEXT
        p = t + 4 + 2 * nb + 2 + 2 * ni + 2 + 2 * na + 2
        FOR k = 0 TO ns - 1
            r = pcW(p + 4 * k)
            IF r < ni THEN pcApplyAt f, pcW(p + 4 * k + 2), pcgSeq(r)
        NEXT
        pcChain& = -1
    ELSEIF fmt = 2 THEN
        IF pcCov(t + pcW(t + 2), pcgGId(i)) < 0 THEN EXIT FUNCTION
        cbt = t + pcW(t + 4): cin = t + pcW(t + 6): cla = t + pcW(t + 8)
        cl = pcClassOf(cin, pcgGId(i))
        IF cl >= pcW(t + 10) THEN EXIT FUNCTION
        setOff = pcW(t + 12 + 2 * cl)
        IF setOff = 0 THEN EXIT FUNCTION
        setOff = t + setOff
        nr = pcW(setOff)
        FOR r = 0 TO nr - 1
            ro = setOff + pcW(setOff + 2 + 2 * r)
            ok = -1
            nb = pcW(ro): p = ro + 2
            j = i
            FOR k = 0 TO nb - 1
                j = pcNextG(f, fl, j, -1)
                IF j = 0 THEN ok = 0: EXIT FOR
                IF pcClassOf(cbt, pcgGId(j)) <> pcW(p + 2 * k) THEN ok = 0: EXIT FOR
            NEXT
            p = p + 2 * nb
            ni = pcW(p): p = p + 2
            IF ni > 31 THEN ok = 0
            pcgSeq(0) = i: j = i
            IF ok THEN
                FOR k = 1 TO ni - 1
                    j = pcNextG(f, fl, j, 1)
                    IF j = 0 THEN ok = 0: EXIT FOR
                    IF pcClassOf(cin, pcgGId(j)) <> pcW(p + 2 * (k - 1)) THEN ok = 0: EXIT FOR
                    pcgSeq(k) = j
                NEXT
            END IF
            p = p + 2 * (ni - 1)
            na = pcW(p): p = p + 2
            IF ok THEN
                FOR k = 0 TO na - 1
                    j = pcNextG(f, fl, j, 1)
                    IF j = 0 THEN ok = 0: EXIT FOR
                    IF pcClassOf(cla, pcgGId(j)) <> pcW(p + 2 * k) THEN ok = 0: EXIT FOR
                NEXT
            END IF
            p = p + 2 * na
            IF ok THEN
                ns = pcW(p): p = p + 2
                FOR k = 0 TO ns - 1
                    sq = pcW(p + 4 * k)
                    IF sq < ni THEN pcApplyAt f, pcW(p + 4 * k + 2), pcgSeq(sq)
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

' What the content of the page has set so far: nothing at its start. On a page that
' has content already it is not known, so the next text or shape sets it again.
SUB pcEmitReset
    IF pcLen(pcgPC(pcgPage)) THEN
        pcgEmFill = "?": pcgEmStroke = "?": pcgEmLW = "?": pcgEmDash = "?"
        pcgEmCap = "?": pcgEmAlpha = -1
    ELSE
        pcgEmFill = "0 0 0": pcgEmStroke = "0 0 0": pcgEmLW = "1": pcgEmDash = ""
        pcgEmCap = "0 J 0 j": pcgEmAlpha = 0
    END IF
END SUB

SUB pcSetFill (c AS STRING)
    pcSetAlpha
    IF c <> pcgEmFill THEN pcOp c + " rg": pcgEmFill = c
END SUB

SUB pcSetStroke
    DIM w AS STRING
    pcSetAlpha
    IF pcgLineCol <> pcgEmStroke THEN pcOp pcgLineCol + " RG": pcgEmStroke = pcgLineCol
    w = pcN(pcgLW)
    IF w <> pcgEmLW THEN pcOp w + " w": pcgEmLW = w
    IF pcgDash <> pcgEmDash THEN
        IF LEN(pcgDash) THEN pcOp "[" + pcgDash + "] 0 d" ELSE pcOp "[] 0 d"
        pcgEmDash = pcgDash
    END IF
    IF pcgCapUsed <> 0 AND pcgCap <> pcgEmCap THEN pcOp pcgCap: pcgEmCap = pcgCap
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
    DIM one AS DOUBLE, tol AS DOUBLE, cp AS LONG, was AS LONG, at AS LONG, std AS LONG, moved AS LONG
    f = pcgFont
    IF pcgCN = 0 THEN EXIT SUB
    pcgFUsed(f) = -1
    sc = 1000 / pcgFUpm(f)
    pcSetFill pcgTextCol
    std = (pcgFType(f) = 1): at = pcgFAt(f)
    lim = pcgFSpace(f) * 0.4
    IF lim < 20 THEN lim = 80
    ' the widths in the PDF are whole thousandths of the size, those of a TrueType font seldom
    ' are: what that adds up to is put right when it can be seen, not after every letter
    IF std THEN tol = 0.0005 ELSE tol = 2
    ob = "BT /F" + pcI(f) + " " + pcN(pcgSize) + " Tf " + pcN(x) + " " + pcN(yb) + " Td ["
    IF pcgSyn THEN
        ' letters made bold with an outline, and slanted by 12 degrees
        IF pcgSyn AND 2 THEN ob = "BT /F" + pcI(f) + " " + pcN(pcgSize) + " Tf 1 0 0.213 1 " + pcN(x) + " " + pcN(yb) + " Tm ["
        IF pcgSyn AND 1 THEN ob = "q " + pcgTextCol + " RG " + pcN(pcgSize * 0.03) + " w [] 0 d 1 j 2 Tr " + ob
    END IF
    hx = "": pn = 0: ex = 0: rise = 0
    ' (the letters of a standard font stand where the ones before them end, but after a wider space)
    FOR i = 1 TO pcgCN
        g = pcgGId(i)
        IF g >= 0 THEN
            IF moved OR NOT std THEN
                target = pcgGX(i) * sc + ex
                adj = target - pn
                IF ABS(adj) > tol THEN
                    IF LEN(hx) THEN ob = ob + "<" + hx + ">": hx = ""
                    adj = -adj
                    DO WHILE ABS(adj) > lim
                        IF adj > 0 THEN one = lim ELSE one = -lim
                        ob = ob + " " + pcN(one) + " ": adj = adj - one
                    LOOP
                    ob = ob + " " + pcN(adj) + " "
                    pn = target
                END IF
                IF pcgGY(i) = 0 THEN dy = 0 ELSE dy = pcgGY(i) * pcgSize / pcgFUpm(f)
                IF ABS(dy - rise) > 0.0005 THEN
                    IF LEN(hx) THEN ob = ob + "<" + hx + ">": hx = ""
                    ob = ob + "] TJ " + pcN(dy) + " Ts [": rise = dy
                END IF
                moved = 0
            END IF
            IF std THEN
                hx = hx + MID$(pcgHex2, g * 2 + 1, 2)
                w = pcgGA(i)
            ELSE
                hx = hx + MID$(pcgHex2, (g \ 256) * 2 + 1, 2) + MID$(pcgHex2, (g AND 255) * 2 + 1, 2)
                w = INT(pcgGlW(at + g) * sc + 0.5)
                ' glyph 0 is the box for every letter the font has not: it stands for none of them
                IF g > 0 THEN
                    cp = pcgCp(i): was = pcgGlU(at + g)
                    IF cp = 9 THEN cp = 32
                    IF cp <> was THEN IF was = 0 OR pcPlainer(cp, was) THEN pcgGlU(at + g) = cp
                END IF
            END IF
            pn = pn + w
        END IF
        IF pcgCp(i) = 32 AND extra <> 0 THEN ex = ex + extra * 1000 / pcgSize: moved = -1
        IF pcgExThai <> 0 AND i < pcgCN THEN IF pcThaiGap(pcgCp(i), pcgCp(i + 1), pcBreakAt(i + 1)) THEN ex = ex + pcgExThai * 1000 / pcgSize: moved = -1
    NEXT
    IF LEN(hx) THEN ob = ob + "<" + hx + ">"
    ob = ob + "] TJ"
    IF rise <> 0 THEN ob = ob + " 0 Ts"
    ob = ob + " ET"
    IF pcgSyn AND 1 THEN ob = ob + " Q"
    pcOp ob
END SUB

' Is character a plainer than b, which has the same glyph in the font (a space and a no-break
' space)? The glyph is copied from the PDF as the plainer one.
FUNCTION pcPlainer& (a AS LONG, b AS LONG)
    SELECT CASE b
        CASE IS < 128: pcPlainer& = 0
        ' ohm, angstrom, increment and bullet operator; compatibility and presentation forms
        CASE &H2126, &H212B, &H2206, &H2219, IS >= &HF900&: pcPlainer& = (a < b)
        CASE &H2E80 TO &H2FDF: pcPlainer& = (a > &H2FDF AND a < &HF900&) ' Chinese radicals
        CASE ELSE: pcPlainer& = (a < 128)
    END SELECT
END FUNCTION

' The width of text in the current font, in points.
FUNCTION pcWidthPt# (s AS STRING)
    pcWidthPt# = pcShape(s) * pcgSize / pcgFUpm(pcgFont)
END FUNCTION

' Draws one line of text: its top at yTop, between x and x + w, aligned (0 left,
' 1 center, 2 right, 3 justify, 4 between Thai words too; last: the last line of a paragraph is not justified).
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
        CASE 4
            IF NOT last AND w > lw THEN pcWords: pcSpread w - lw, al, extra, pcgExThai
    END SELECT
    pcDrawGlyphs xs, pcPY(yTop + pcBaseOff), extra
    pcgExThai = 0
END SUB

'-------------------------------------------------------------------------------
' Lines of text
'-------------------------------------------------------------------------------

' Fills pcgBrk(1 TO pcgCN) with what pcBreakAt says of each place.
SUB pcBreaks
    DIM i AS LONG, a AS LONG, b AS LONG
    pcWords
    a = pcgCp(1): pcgBrk(1) = 0
    FOR i = 2 TO pcgCN
        b = pcgCp(i)
        ' (the places in plain English text are found here, without asking pcBreakAt)
        IF b = 32 OR b = 9 THEN
            pcgBrk(i) = 0
        ELSEIF a = 32 OR a = 9 THEN
            pcgBrk(i) = 1
        ELSEIF a >= 128 OR b >= 128 OR a = 45 OR a = 47 THEN
            pcgBrk(i) = pcBreakAt(i)
        ELSE
            SELECT CASE b
                CASE 33, 41, 44, 46, 58, 59, 63, 93, 125: pcgBrk(i) = 0
                CASE ELSE: pcgBrk(i) = 3
            END SELECT
        END IF
        a = b
    NEXT
END SUB

' Where a line may be broken before code point i of the last pcShape:
' 0 never, 1 between words, 2 between Thai letters, 3 anywhere (a long word).
FUNCTION pcBreakAt& (i AS LONG)
    DIM a AS LONG, b AS LONG, ta AS LONG, tb AS LONG
    a = pcgCp(i - 1): b = pcgCp(i)
    pcBreakAt& = 0
    IF b = 32 OR b = 9 THEN EXIT FUNCTION
    IF a = 32 OR a = 9 OR a = &H200B OR b = &H200B THEN pcBreakAt& = 1: EXIT FUNCTION
    IF b >= &H300 THEN IF pcCpMark(b) OR (b >= &HE30 AND b <= &HE3A) OR b = &HE45 OR b = &HE46 OR b = &HE2F THEN EXIT FUNCTION
    IF a >= &HE40 AND a <= &HE44 THEN EXIT FUNCTION
    IF b = 44 OR b = 46 OR b = 41 OR b = 33 OR b = 63 OR b = 58 OR b = 59 OR b = 93 OR b = 125 THEN EXIT FUNCTION
    IF a = 45 OR a = 47 THEN pcBreakAt& = 1: EXIT FUNCTION
    ta = (a >= &HE00 AND a <= &HE7F): tb = (b >= &HE00 AND b <= &HE7F)
    IF a >= &H2E80 OR b >= &H2E80 THEN pcBreakAt& = 1: EXIT FUNCTION
    $IF PAGECRAFT_WORDS = DEFINED THEN
        IF ta OR tb THEN
            ' a word that is wider than the line is cut between syllables, if it has to be
            pcBreakAt& = 3
            IF pcgWord(i) THEN pcBreakAt& = 1 ELSE IF ta AND tb THEN IF pcThaiBreak(i) = 1 THEN pcBreakAt& = 2
            EXIT FUNCTION
        END IF
    $END IF
    IF ta AND tb THEN pcBreakAt& = pcThaiBreak(i): EXIT FUNCTION
    IF ta OR tb THEN pcBreakAt& = 1: EXIT FUNCTION
    pcBreakAt& = 3
END FUNCTION

' The same between two Thai letters, i - 1 and i of pcgCp(1 TO pcgCN): 1 where a word or a
' syllable is likely to begin, 2 elsewhere. Programs with pagecraft_thai have the words
' (pcWords) and come here only for a word that is wider than the line.
FUNCTION pcThaiBreak& (i AS LONG)
    DIM a AS LONG, b AS LONG, c AS LONG
    a = pcgCp(i - 1): b = pcgCp(i)
    IF i < pcgCN THEN c = pcgCp(i + 1) ELSE c = 0
    IF b >= &HE40 AND b <= &HE44 THEN pcThaiBreak& = 1: EXIT FUNCTION
    IF a = &HE30 OR a = &HE33 OR a = &HE46 OR a = &HE2F THEN pcThaiBreak& = 1: EXIT FUNCTION
    IF b >= &HE01 AND b <= &HE2E THEN
        IF (pcThaiUpper(c) AND c <> &HE4C) OR (c >= &HE38 AND c <= &HE3A) OR c = &HE32 OR c = &HE30 OR c = &HE33 THEN
            ' a consonant with its vowel starts a syllable, unless it is the second of a cluster
            IF a = &HE2B OR (a = &HE2D AND b = &HE22) THEN pcThaiBreak& = 2: EXIT FUNCTION
            IF (b = &HE23 OR b = &HE25 OR b = &HE27) AND INSTR(CHR$(1) + CHR$(2) + CHR$(4) + CHR$(21) + CHR$(27) + CHR$(30) + CHR$(28) + CHR$(31), CHR$(a - &HE00)) > 0 THEN pcThaiBreak& = 2: EXIT FUNCTION
            pcThaiBreak& = 1: EXIT FUNCTION
        END IF
    END IF
    pcThaiBreak& = 2
END FUNCTION

' Finds the words of the letters in pcgCp(1 TO pcgCN) for pcBreakAt, when the program has
' pagecraft_thai: siamtext knows them.
SUB pcWords
    $IF PAGECRAFT_WORDS = DEFINED THEN
        DIM i AS LONG, k AS LONG, n AS LONG, at AS LONG, thai AS LONG, s AS STRING
        REDIM pcgWord(0 TO pcgCN + 1) AS LONG
        FOR i = 1 TO pcgCN
            IF pcgCp(i) >= &HE00 AND pcgCp(i) <= &HE7F THEN thai = -1
        NEXT
        IF thai = 0 THEN EXIT SUB
        FOR i = 1 TO pcgCN: s = s + pcUtf8Of(pcgCp(i)): NEXT
        REDIM places(1 TO 1) AS LONG
        n = ThaiBreaks(s, places())
        k = 1
        FOR i = 1 TO pcgCN - 1
            at = at + LEN(pcUtf8Of(pcgCp(i)))
            IF k <= n THEN IF places(k) = at THEN pcgWord(i + 1) = -1: k = k + 1
        NEXT
    $END IF
END SUB

' The same for the letters first to last of the rich text, whose words are known.
SUB pcRichWords (first AS LONG, last AS LONG)
    DIM i AS LONG
    REDIM pcgWord(0 TO last - first + 2) AS LONG
    FOR i = first TO last: pcgWord(i - first + 1) = (pcgRxBrk(i) = 1): NEXT
END SUB

' Wraps text (UTF-8, CHR$(10) between paragraphs) to lines of at most maxW
' points in the current font: pcgLine(1 TO pcgLineN), pcgLineLast (the last
' line of a paragraph), pcgLineOff (the byte of text where the line starts).
SUB pcWrap (s AS STRING, maxW AS DOUBLE)
    pcWrapFirst s, maxW, 0
END SUB

' The same for the first lines only: the first most lines are right, there may be
' more after them (0: all lines).
SUB pcWrapFirst (s AS STRING, maxW AS DOUBLE, most AS LONG)
    DIM p AS LONG, q AS LONG, para AS STRING, before AS LONG, part AS LONG
    pcgLineN = 0
    p = 1
    DO
        q = INSTR(p, s, CHR$(10))
        IF q THEN para = MID$(s, p, q - p) ELSE para = MID$(s, p)
        IF RIGHT$(para, 1) = CHR$(13) THEN para = LEFT$(para, LEN(para) - 1)
        IF LEN(para) = 0 THEN
            pcAddLine "", -1, p
        ELSE
            before = pcgLineN: part = LEN(para)
            IF most > 0 AND part > 4096 THEN part = 4096
            DO
                ' the start of a long paragraph is enough when two more lines follow the wanted ones
                DO WHILE part < LEN(para)
                    IF (ASC(para, part + 1) AND &HC0) <> &H80 THEN EXIT DO
                    part = part + 1
                LOOP
                pcgLineN = before
                pcWrapPara LEFT$(para, part), maxW, p, most
                IF part >= LEN(para) OR pcgLineN >= most + 2 THEN EXIT DO
                part = part * 4
            LOOP
        END IF
        IF q = 0 OR (most > 0 AND pcgLineN > most) THEN EXIT DO
        p = q + 1
    LOOP
END SUB

' Adds the lines of one paragraph that starts at byte poff of the text.
SUB pcWrapPara (para AS STRING, maxW AS DOUBLE, poff AS LONG, most AS LONG)
    DIM n AS LONG, i AS LONG, st AS LONG, sc AS DOUBLE, w AS DOUBLE
    DIM b1 AS LONG, b2 AS LONG, b3 AS LONG, k AS LONG, cut AS LONG, e AS LONG, over AS LONG
    REDIM pn(0) AS DOUBLE
    w = pcShape(para)
    sc = pcgSize / pcgFUpm(pcgFont)
    n = pcgCN
    REDIM pn(0 TO n) AS DOUBLE
    pn(0) = 0
    pcBreaks
    FOR i = 1 TO n
        pn(i) = pn(i - 1)
        IF pcgGId(i) >= 0 THEN
            IF NOT (pcgGM(i) AND pcgGA(i) = 0) THEN pn(i) = pcgGX(i) + pcgGA(i)
        END IF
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
        IF most > 0 AND pcgLineN >= most + 2 THEN EXIT SUB
        st = cut
        DO WHILE st <= n AND pcgCp(st) = 32
            st = st + 1
        LOOP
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
' the last line of a paragraph stays on the left). "thai" is justify for Thai: a line
' is widened between its words too, not only where it has a space.
SUB PdfAlign (how AS STRING)
    pcNeed: pcgAlign = pcAlignOf(how)
END SUB

FUNCTION pcAlignOf& (how AS STRING)
    SELECT CASE LCASE$(LTRIM$(RTRIM$(how)))
        CASE "left", "l", "": pcAlignOf& = 0
        CASE "center", "centre", "c": pcAlignOf& = 1
        CASE "right", "r": pcAlignOf& = 2
        CASE "justify", "j", "justified": pcAlignOf& = 3
        CASE "thai", "thai-justify": pcAlignOf& = 4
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
    IF al >= 3 THEN al = 0
    SELECT CASE al
        CASE 0: pcDrawLine x * pcgK, y * pcgK, 0, s, 0, -1
        CASE 1: pcDrawLine x * pcgK, y * pcgK, 0, s, 1, -1
        CASE 2: pcDrawLine x * pcgK, y * pcgK, 0, s, 2, -1
    END SELECT
END SUB

' Writes text from the cursor to the right margin, wrapped, aligned by how or
' PdfAlign, and goes to the line after it. A new page of the same size begins when
' the bottom margin is reached. CHR$(10) starts a new paragraph; "" is an empty line.
SUB PdfPrint (s AS STRING, OPTIONAL how AS STRING = "")
    DIM i AS LONG, lh AS DOUBLE, w AS DOUBLE, ofs AS LONG, al AS LONG
    pcNeedPage
    IF LEN(how) THEN al = pcAlignOf(how) ELSE al = pcgAlign
    w = pcPrintW
    pcWrap s, w
    lh = pcLineH
    i = 1
    DO WHILE i <= pcgLineN
        DO WHILE pcgY + lh > pcgPH(pcgPage) - pcgMB + 0.01 AND pcgY > pcgMT + 0.01
            pcBreakPage
            IF ABS(pcPrintW - w) > 0.001 THEN
                ' the next page was there already and has another width: the rest is wrapped again
                w = pcPrintW: ofs = ofs + pcgLineOff(i) - 1
                pcWrap MID$(s, ofs + 1), w
                i = 1
            END IF
        LOOP
        pcDrawLine pcgX, pcgY, w, pcgLine(i), al, pcgLineLast(i)
        pcgY = pcgY + lh
        i = i + 1
    LOOP
END SUB

' The width of the lines of PdfPrint: from the cursor to the right margin.
FUNCTION pcPrintW#
    DIM w AS DOUBLE
    w = pcRight - pcgX
    IF w < pcgSize THEN w = pcgSize
    pcPrintW# = w
END FUNCTION

' Where lines end: at the right margin, or at the right edge of the column.
FUNCTION pcRight#
    IF pcgColN THEN pcRight# = pcgColX + (pcgColI - 1) * (pcgColW + pcgColGap) + pcgColW ELSE pcRight# = pcgPW(pcgPage) - pcgMR
END FUNCTION

' Moves the cursor, the lists and the table that are being written by dx points.
SUB pcShiftX (dx AS DOUBLE)
    DIM i AS LONG
    pcgX = pcgX + dx
    IF pcgTbOn THEN pcgTbX = pcgTbX + dx
    FOR i = 1 TO pcgLiN: pcgLiX(i) = pcgLiX(i) + dx: NEXT
END SUB

' The first column of a new page.
SUB pcColStart
    IF pcgColN = 0 THEN EXIT SUB
    pcgColI = 1: pcgColX = pcgML: pcgColTop = pcgMT: pcgColLow = pcgMT
    pcgColW = (pcgPW(pcgPage) - pcgMR - pcgML - (pcgColN - 1) * pcgColGap) / pcgColN
    IF pcgColW < pcgSize THEN pcgColW = pcgSize
END SUB

' The next column or page for text and tables that go on, at the same x. A page added here has the
' size of the page before it, which the lines and columns were made for, unless PdfPageSize
' was used since then.
SUB pcBreakPage
    DIM x AS DOUBLE, n AS LONG, defNew AS LONG
    IF pcgColN THEN
        IF pcgY > pcgColLow THEN pcgColLow = pcgY
        IF pcgColI < pcgColN THEN
            pcgColI = pcgColI + 1: pcShiftX pcgColW + pcgColGap: pcgY = pcgColTop
            EXIT SUB
        END IF
        pcShiftX -(pcgColN - 1) * (pcgColW + pcgColGap)
    END IF
    x = pcgX: n = pcgPage: defNew = pcgDefNew
    IF pcgPage < pcgPages THEN
        pcLeavePage
        pcgPage = pcgPage + 1: pcEmitReset: pcgY = pcgMT
    ELSE
        PdfPage
        IF defNew = 0 THEN pcgPW(pcgPage) = pcgPW(n): pcgPH(pcgPage) = pcgPH(n)
    END IF
    pcColStart
    pcgX = x
END SUB

' Writes text wrapped in a box: left x, top y, width w, height h. Lines that do
' not fit in h are not written; PdfOverflow gives that text back (for the next
' box). h = 0: as many lines as the text has. The cursor does not move.
SUB PdfTextBox (x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, s AS STRING)
    DIM i AS LONG, lh AS DOUBLE, n AS LONG, top AS DOUBLE, used AS DOUBLE, fit AS _INTEGER64
    pcNeedPage
    lh = pcLineH
    IF h > 0 THEN
        ' the lines the box has room for and the one after them, where the overflow starts
        fit = INT((h * pcgK + 0.01) / lh)
        IF fit > 1000000000 THEN fit = 1000000000
        pcWrapFirst s, w * pcgK, fit + 1
    ELSE
        pcWrap s, w * pcgK
        fit = pcgLineN
    END IF
    n = pcgLineN
    IF n > fit THEN n = fit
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
    pcNeed: pcgFillCol = pcCol(r, g, b): pcgGrad = 0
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
        CASE "fill", "f"
            IF pcgGrad THEN pcSetAlpha: pcgGradAt = pcLen(pcgPC(pcgPage)) ELSE pcSetFill pcgFillCol
            pcPaint$ = "f"
        CASE "both", "fd", "df", "b"
            pcSetStroke
            IF pcgGrad THEN pcgGradAt = pcLen(pcgPC(pcgPage)) ELSE pcSetFill pcgFillCol
            pcPaint$ = "B"
        CASE ELSE: pcFail "not a style: " + style + " (line, fill or both)"
    END SELECT
END FUNCTION

' A rectangle: top-left corner (x, y), width w, height h.
SUB PdfRect (x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, OPTIONAL style AS STRING = "")
    DIM op AS STRING
    pcNeedPage
    op = pcPaint(style)
    pcPathEnd pcN(x * pcgK) + " " + pcN(pcPY((y + h) * pcgK)) + " " + pcN(w * pcgK) + " " + pcN(h * pcgK) + " re ", op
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
    pcPathEnd "h ", op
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
    pcPathEnd "h ", op
END SUB

' A circle with its centre at (x, y) and radius r.
SUB PdfCircle (x AS DOUBLE, y AS DOUBLE, r AS DOUBLE, OPTIONAL style AS STRING = "")
    PdfEllipse x, y, r, r, style
END SUB

'-------------------------------------------------------------------------------
' Links
'-------------------------------------------------------------------------------

' Makes the area with its top-left corner at (x, y), width w and height h a
' link: to a web address ("https://...", "mailto:..."), to a page of the
' document ("#3") or to a place that PdfAnchor names ("#name").
SUB PdfLink (x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, target AS STRING)
    pcNoSheet "PdfLink"
    pcNeedPage
    pcAddLink pcRectOf(x * pcgK, pcPY((y + h) * pcgK), (x + w) * pcgK, pcPY(y * pcgK)), target
END SUB

' Adds a link on this page. A target of "#", CHR$(0), a page (LONG) and a place on it (DOUBLE,
' points from the bottom) is one that the module makes itself.
SUB pcAddLink (rect AS STRING, target AS STRING)
    pcgLkN = pcgLkN + 1
    REDIM _PRESERVE pcgLkPage(pcgLkN) AS LONG, pcgLkRect(pcgLkN) AS STRING, pcgLkUrl(pcgLkN) AS STRING
    pcgLkPage(pcgLkN) = pcgPage
    pcgLkRect(pcgLkN) = rect
    pcgLkUrl(pcgLkN) = target
END SUB

'-------------------------------------------------------------------------------
' Headers and footers
'-------------------------------------------------------------------------------

' Text at the top of every page, in the top margin: on the left, in the
' middle and on the right. {page} is the number of the page and {pages} how
' many pages there are ({label}: see PdfPageLabel): PdfHeader "", "", "Page {page} of {pages}". The font,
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
    DIM kf AS LONG, ks AS DOUBLE, kc AS STRING, kl AS DOUBLE, ka AS LONG, ky AS LONG, kt AS LONG
    kf = pcgFont: ks = pcgSize: kc = pcgTextCol: kl = pcgLS: ka = pcgAlign: ky = pcgSyn: kt = pcgAlpha
    pcgPage = p: pcgLS = 1.2: pcgSyn = 0: pcgAlpha = 0
    x0 = pcgML: x1 = pcgPW(p) - pcgMR
    FOR k = 1 TO 2
        IF pcgHFOn(k) THEN
            pcgFont = pcgHFFont(k): pcgSize = pcgHFSize(k): pcgTextCol = pcgHFCol(k)
            IF k = 1 THEN top = (pcgMT - pcLineH) / 2 ELSE top = pcgPH(p) - (pcgMB + pcLineH) / 2
            FOR j = 1 TO 3
                s = pcgHF(k * 3 - 3 + j)
                IF LEN(s) THEN
                    s = pcReplace(s, "{page}", pcI(pcPlaceOf(p)))
                    IF pcgLbN THEN s = pcReplace(s, "{label}", pcLabelOf(pcPlaceOf(p)))
                    s = pcReplace(s, "{pages}", pcI(pcgPages))
                    pcDrawLine x0, top, x1 - x0, s, j - 1, -1
                END IF
            NEXT
        END IF
    NEXT
    pcgFont = kf: pcgSize = ks: pcgTextCol = kc: pcgLS = kl: pcgAlign = ka: pcgSyn = ky: pcgAlpha = kt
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
    pcNeedPage
    pcImageAt pcImage(fpath), x, y, w, h
END SUB

' The same for a picture that is in a string and not in a file: the bytes of a PNG or a JPEG.
SUB PdfImageData (dat AS STRING, x AS DOUBLE, y AS DOUBLE, OPTIONAL w AS DOUBLE = 0, OPTIONAL h AS DOUBLE = 0)
    DIM k AS STRING, i AS LONG
    pcNeedPage
    IF LEN(dat) = 0 THEN pcFail "PdfImageData: there is no picture in the string"
    k = CHR$(0) + Hash_Sha256(dat)
    FOR i = 1 TO pcgImN
        IF pcgImKey(i) = k THEN EXIT FOR
    NEXT
    IF i > pcgImN THEN i = pcImageNew(k, dat, "the string of PdfImageData")
    pcImageAt i, x, y, w, h
END SUB

SUB pcImageAt (i AS LONG, x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE)
    DIM wp AS DOUBLE, hp AS DOUBLE, pw AS DOUBLE, ph AS DOUBLE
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
    pcgImUsed(i) = -1
    pcSetAlpha
    pcOp "q " + pcPlace(pcgImTurn(i), x * pcgK, pcPY(y * pcgK) - hp, wp, hp) + " cm /Im" + pcI(i) + " Do Q"
END SUB

' The matrix that puts a picture in the box with its bottom-left corner at (x, y) (PDF
' points): turn is how the camera was held, as Exif numbers it (1: upright, 6: on its side...).
FUNCTION pcPlace$ (turn AS LONG, x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE)
    DIM m AS STRING, ox AS DOUBLE, oy AS DOUBLE
    ox = x: oy = y
    IF turn = 2 OR turn = 3 OR turn = 5 OR turn = 8 THEN ox = x + w
    IF turn >= 3 AND turn <= 6 THEN oy = y + h
    SELECT CASE turn
        CASE 2: m = pcN(-w) + " 0 0 " + pcN(h)
        CASE 3: m = pcN(-w) + " 0 0 " + pcN(-h)
        CASE 4: m = pcN(w) + " 0 0 " + pcN(-h)
        CASE 5: m = "0 " + pcN(-h) + " " + pcN(-w) + " 0"
        CASE 6: m = "0 " + pcN(-h) + " " + pcN(w) + " 0"
        CASE 7: m = "0 " + pcN(h) + " " + pcN(w) + " 0"
        CASE 8: m = "0 " + pcN(h) + " " + pcN(-w) + " 0"
        CASE ELSE: m = pcN(w) + " 0 0 " + pcN(h)
    END SELECT
    pcPlace$ = m + " " + pcN(ox) + " " + pcN(oy)
END FUNCTION

' The width and height of a picture in pixels, as it is drawn.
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
    pcImage& = pcImageNew(fpath, d, fpath)
END FUNCTION

' Reads the picture in d, which is found again by key; what names it in errors.
FUNCTION pcImageNew& (keyIn AS STRING, d AS STRING, what AS STRING)
    DIM i AS LONG
    pcgImN = pcgImN + 1: i = pcgImN
    REDIM _PRESERVE pcgImKey(i) AS STRING, pcgImW(i) AS LONG, pcgImH(i) AS LONG, pcgImDict(i) AS STRING
    REDIM _PRESERVE pcgImData(i) AS STRING, pcgImMask(i) AS STRING, pcgImMaskDict(i) AS STRING
    REDIM _PRESERVE pcgImUsed(i) AS LONG, pcgImTurn(i) AS LONG
    pcgImKey(i) = keyIn: pcgImMask(i) = "": pcgImMaskDict(i) = "": pcgImUsed(i) = 0: pcgImTurn(i) = 1
    IF LEFT$(d, 8) = CHR$(137) + "PNG" + CHR$(13) + CHR$(10) + CHR$(26) + CHR$(10) THEN
        pcPng i, d, what
    ELSEIF LEFT$(d, 2) = CHR$(255) + CHR$(216) THEN
        pcJpeg i, d, what
    ELSE
        pcFail "PdfImage: " + what + " is not a PNG or JPEG picture"
    END IF
    pcImageNew& = i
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
            IF m = &HE1 AND MID$(d, p + 5, 4) = "Exif" THEN pcgImTurn(i) = pcExifTurn(MID$(d, p + 11, ln - 8))
            p = p + 2 + ln
        END IF
    LOOP
    IF w = 0 OR h = 0 THEN pcFail "PdfImage: " + what + ": no picture size in the JPEG"
    SELECT CASE nc
        CASE 1: cs = "/DeviceGray"
        CASE 3: cs = "/DeviceRGB"
        CASE 4: cs = "/DeviceCMYK"
        CASE ELSE: pcFail "PdfImage: " + what + ": a JPEG with" + STR$(nc) + " colour channels"
    END SELECT
    ' a picture on its side is as wide as its rows are many
    IF pcgImTurn(i) >= 5 THEN pcgImW(i) = h: pcgImH(i) = w ELSE pcgImW(i) = w: pcgImH(i) = h
    pcgImDict(i) = "/Type /XObject /Subtype /Image /Width " + pcI(w) + " /Height " + pcI(h) + " /ColorSpace " + cs + " /BitsPerComponent " + pcI(bpc) + " /Filter /DCTDecode"
    IF nc = 4 AND adobe THEN pcgImDict(i) = pcgImDict(i) + " /Decode [1 0 1 0 1 0 1 0]"
    pcgImData(i) = d
END SUB

' The orientation (1 to 8) in the Exif data t of a JPEG, a small TIFF file; 1 when it has none.
FUNCTION pcExifTurn& (t AS STRING)
    DIM le AS LONG, p AS LONG, n AS LONG, i AS LONG, v AS LONG
    pcExifTurn& = 1
    le = (LEFT$(t, 2) = "II")
    p = pcExif16(t, 4, le) + 65536 * pcExif16(t, 6, le)
    IF NOT le THEN p = pcU32(t, 4)
    IF p < 8 OR p > LEN(t) THEN EXIT FUNCTION
    n = pcExif16(t, p, le)
    FOR i = 0 TO n - 1
        IF pcExif16(t, p + 2 + 12 * i, le) = &H112 THEN
            v = pcExif16(t, p + 10 + 12 * i, le)
            IF v >= 1 AND v <= 8 THEN pcExifTurn& = v
            EXIT FUNCTION
        END IF
    NEXT
END FUNCTION

' A 16-bit number of Exif data, in the byte order the file has.
FUNCTION pcExif16& (t AS STRING, ofs AS LONG, le AS LONG)
    IF le THEN pcExif16& = pcU8(t, ofs) + 256 * pcU8(t, ofs + 1) ELSE pcExif16& = pcU16(t, ofs)
END FUNCTION

' A PNG: without transparency its compressed data goes into the PDF as it is
' (the PNG predictors are a /FlateDecode option); with an alpha channel or a
' transparent palette it is decoded and the alpha becomes a soft mask.
SUB pcPng (i AS LONG, d AS STRING, what AS STRING)
    DIM p AS LONG, ln AS LONG, tp AS STRING, w AS LONG, h AS LONG, bd AS LONG, ct AS LONG, il AS LONG
    DIM pal AS STRING, trns AS STRING, idat AS STRING, nc AS LONG, cs AS STRING, k AS LONG, raw AS STRING
    DIM px AS STRING, bpp AS LONG, cb AS LONG, ab AS LONG, col AS STRING, alpha AS STRING, q AS LONG
    DIM mc AS _MEM, ma AS _MEM, rc AS STRING, ra AS STRING
    DIM idx AS LONG, x AS LONG, y AS LONG, stride AS LONG, mask AS STRING, ok AS LONG, size AS _INTEGER64
    p = 9
    DO WHILE p + 8 <= LEN(d)
        ln = pcU32(d, p - 1): tp = MID$(d, p + 4, 4)
        IF ln < 0 OR ln > LEN(d) - p - 7 THEN pcFail "PdfImage: " + what + ": a broken PNG"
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
    ok = (bd = 8) OR (bd = 16 AND ct <> 3) OR ((bd = 1 OR bd = 2 OR bd = 4) AND (ct = 0 OR ct = 3))
    IF NOT ok OR il > 1 THEN pcFail "PdfImage: " + what + ": a broken PNG"
    pcgImW(i) = w: pcgImH(i) = h
    mask = ""
    IF LEN(trns) AND (ct = 0 OR ct = 2) THEN
        mask = " /Mask ["
        FOR k = 0 TO LEN(trns) \ 2 - 1
            mask = mask + pcI(pcU16(trns, k * 2)) + " " + pcI(pcU16(trns, k * 2)) + " "
        NEXT
        mask = RTRIM$(mask) + "]"
    END IF
    bpp = nc * bd
    ' _INFLATE$ does not say when the data is broken or cut short, but its size is known.
    ' Deflate makes data at most 1032 times smaller, so a wrong size is seen before it takes memory.
    size = pcPngSize(w, h, bpp, il)
    IF size > LEN(idat) * 1032&& THEN pcFail "PdfImage: " + what + ": the PNG data is broken"
    IF il = 0 AND ct <> 4 AND ct <> 6 AND NOT (ct = 3 AND LEN(trns) > 0) THEN
        ' only looked at, to find a broken picture (more than 512 MB of pixels go in as they are)
        IF size <= 536870912 THEN
            IF LEN(_INFLATE$(idat, size)) < size THEN pcFail "PdfImage: " + what + ": the PNG data is broken"
        END IF
        pcgImDict(i) = "/Type /XObject /Subtype /Image /Width " + pcI(w) + " /Height " + pcI(h) + " /ColorSpace " + cs + " /BitsPerComponent " + pcI(bd) + mask
        pcgImDict(i) = pcgImDict(i) + " /Filter /FlateDecode /DecodeParms << /Predictor 15 /Colors " + pcI(nc) + " /BitsPerComponent " + pcI(bd) + " /Columns " + pcI(w) + " >>"
        pcgImData(i) = idat
        EXIT SUB
    END IF
    IF size > 536870912 OR CDBL(w) * h > 536870912 THEN pcFail "PdfImage: " + what + ": the picture is too large"
    raw = _INFLATE$(idat, size)
    IF LEN(raw) < size THEN pcFail "PdfImage: " + what + ": the PNG data is broken"
    idat = ""
    px = pcPngPixels(raw, w, h, bpp, il)
    raw = ""
    stride = (w * bpp + 7) \ 8
    IF ct = 4 OR ct = 6 THEN
        cb = (nc - 1) * bd \ 8: ab = bd \ 8
        col = SPACE$(w * h * cb): alpha = SPACE$(w * h * ab)
        ' (a row at a time in arrays: setting parts of a long string takes longer)
        REDIM vc(0 TO w * cb) AS _UNSIGNED _BYTE, va(0 TO w * ab) AS _UNSIGNED _BYTE
        mc = _MEM(vc()): ma = _MEM(va()): rc = SPACE$(w * cb): ra = SPACE$(w * ab)
        q = 1
        FOR y = 0 TO h - 1
            FOR x = 0 TO w - 1
                FOR k = x * cb TO x * cb + cb - 1: vc(k) = ASC(px, q): q = q + 1: NEXT
                FOR k = x * ab TO x * ab + ab - 1: va(k) = ASC(px, q): q = q + 1: NEXT
            NEXT
            _MEMGET mc, mc.OFFSET, rc: MID$(col, y * w * cb + 1, w * cb) = rc
            _MEMGET ma, ma.OFFSET, ra: MID$(alpha, y * w * ab + 1, w * ab) = ra
        NEXT
        _MEMFREE mc: _MEMFREE ma
        px = col: col = ""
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
    pcgImDict(i) = pcgImDict(i) + " /Filter /FlateDecode": pcgImData(i) = _DEFLATE$(px)
    IF LEN(pcgImMask(i)) THEN
        pcgImMaskDict(i) = pcgImMaskDict(i) + " /Filter /FlateDecode": pcgImMask(i) = _DEFLATE$(pcgImMask(i))
    END IF
END SUB

' The value of pixel x of a packed row at byte off (0-based) with depth bd.
FUNCTION pcPackedAt& (s AS STRING, ofs AS LONG, x AS LONG, bd AS LONG)
    DIM bit AS LONG, b AS LONG
    IF bd = 8 THEN pcPackedAt& = ASC(s, ofs + x + 1): EXIT FUNCTION
    bit = x * bd
    b = ASC(s, ofs + bit \ 8 + 1)
    pcPackedAt& = (b \ 2 ^ (8 - bd - (bit MOD 8))) AND (2 ^ bd - 1)
END FUNCTION

' Pass n (1 to 7) of an interlaced PNG: its first column and row, and the steps between them.
SUB pcPngPass (n AS LONG, x0 AS LONG, y0 AS LONG, dx AS LONG, dy AS LONG)
    SELECT CASE n
        CASE 1: x0 = 0: y0 = 0: dx = 8: dy = 8
        CASE 2: x0 = 4: y0 = 0: dx = 8: dy = 8
        CASE 3: x0 = 0: y0 = 4: dx = 4: dy = 8
        CASE 4: x0 = 2: y0 = 0: dx = 4: dy = 4
        CASE 5: x0 = 0: y0 = 2: dx = 2: dy = 4
        CASE 6: x0 = 1: y0 = 0: dx = 2: dy = 2
        CASE 7: x0 = 0: y0 = 1: dx = 1: dy = 2
    END SELECT
END SUB

' How many bytes the rows of a PNG are, each with its filter byte.
FUNCTION pcPngSize&& (w AS LONG, h AS LONG, bpp AS LONG, il AS LONG)
    DIM n AS LONG, x0 AS LONG, y0 AS LONG, dx AS LONG, dy AS LONG, pw AS _INTEGER64, ph AS _INTEGER64, r AS _INTEGER64
    pw = w
    IF il = 0 THEN pcPngSize&& = ((pw * bpp + 7) \ 8 + 1) * h: EXIT FUNCTION
    FOR n = 1 TO 7
        pcPngPass n, x0, y0, dx, dy
        pw = w: pw = (pw - x0 + dx - 1) \ dx
        ph = h: ph = (ph - y0 + dy - 1) \ dy
        IF pw > 0 AND ph > 0 THEN r = r + ((pw * bpp + 7) \ 8 + 1) * ph
    NEXT
    pcPngSize&& = r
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
        pcPngPass pass, x0, y0, dx, dy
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
    DIM ob AS STRING, y AS LONG, ft AS LONG, i AS LONG, bpb AS LONG, r AS LONG, u AS LONG, row AS STRING
    DIM a AS LONG, b AS LONG, c AS LONG, pa AS LONG, pb AS LONG, pc AS LONG, m AS _MEM
    ob = STRING$(stride * h, 0): row = SPACE$(stride)
    bpb = (bpp + 7) \ 8
    ' a row starts at v(r) and the one above it at v(u), each after a pixel of zeros
    REDIM v(0 TO 2 * (bpb + stride)) AS _UNSIGNED _BYTE
    m = _MEM(v())
    r = bpb: u = bpb + stride + bpb
    FOR y = 0 TO h - 1
        IF rp > LEN(raw) THEN EXIT FOR
        ft = ASC(raw, rp): rp = rp + 1
        IF rp + stride - 1 > LEN(raw) THEN EXIT FOR
        SELECT CASE ft
            CASE 1
                FOR i = 0 TO stride - 1: v(r + i) = (ASC(raw, rp + i) + v(r + i - bpb)) AND 255: NEXT
            CASE 2
                FOR i = 0 TO stride - 1: v(r + i) = (ASC(raw, rp + i) + v(u + i)) AND 255: NEXT
            CASE 3
                FOR i = 0 TO stride - 1: v(r + i) = (ASC(raw, rp + i) + (v(r + i - bpb) + v(u + i)) \ 2) AND 255: NEXT
            CASE 4
                FOR i = 0 TO stride - 1
                    a = v(r + i - bpb): b = v(u + i): c = v(u + i - bpb)
                    pa = ABS(b - c): pb = ABS(a - c): pc = ABS(a + b - c - c)
                    IF pa > pb OR pa > pc THEN
                        IF pb <= pc THEN a = b ELSE a = c
                    END IF
                    v(r + i) = (ASC(raw, rp + i) + a) AND 255
                NEXT
            CASE ELSE
                FOR i = 0 TO stride - 1: v(r + i) = ASC(raw, rp + i): NEXT
        END SELECT
        _MEMGET m, m.OFFSET + r, row
        MID$(ob, y * stride + 1, stride) = row
        SWAP r, u
        rp = rp + stride
    NEXT
    _MEMFREE m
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
    avail = pcRight - pcgX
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
    pcgTbHH = 0: pcgTbHPage = 0
    pcTableMore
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
' the page goes to the next one, after the header row; one that is higher than
' a page goes on over as many pages as it needs.
SUB PdfRow (cells AS STRING)
    pcNeedPage
    REDIM parts(0) AS STRING
    DIM n AS LONG, i AS LONG, c AS LONG
    IF NOT pcgTbOn THEN pcFail "PdfRow: PdfTable first"
    IF pcgGR = 0 AND pcgGCol = 0 THEN pcTableRow cells, 0: EXIT SUB
    ' the row goes on after cells of PdfCell, or beside one of the row above
    n = pcSplit(cells, "|", parts())
    FOR i = 1 TO n
        c = pcgGCol + 1
        DO WHILE c <= pcgTbN
            IF pcgGBusy(c) = 0 THEN EXIT DO
            c = c + 1
        LOOP
        IF c <= pcgTbN THEN pcCellAdd parts(i), 1, 1, "", "PdfRow"
    NEXT
    pcRowClose 0
END SUB

' Ends the table; the cursor is below it, at its left edge.
SUB PdfTableEnd
    IF pcgTbOn THEN
        ' a row that PdfRowEnd did not end, and rows that a cell reaches into
        DO WHILE pcgGCol > 0 OR pcgGR > 0: pcRowClose 0: LOOP
        IF LEN(pcgTbFoot) THEN
            IF pcgTbHere = 0 AND pcgY + pcFootH > pcBottom(1) AND pcgY > pcgMT + pcgTbHH + 0.01 THEN pcTableBreak 0
            pcFootDraw
        END IF
    END IF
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
    DIM kf AS LONG, ks AS DOUBLE, kc AS STRING, tw AS DOUBLE, fill AS STRING, y0 AS DOUBLE
    DIM start(1 TO 65) AS LONG, t AS LONG, done AS LONG, take AS LONG, room AS DOUBLE, top AS DOUBLE
    REDIM ln(1 TO 32) AS STRING, lnLast(1 TO 32) AS LONG
    kf = pcgFont: ks = pcgSize: kc = pcgTextCol
    IF hdr THEN pcgFont = pcgTbHFont: pcgSize = pcgTbHSize: pcgTextCol = pcgTbHCol
    n = pcSplit(cells, "|", pcgTbCell())
    IF n > pcgTbN THEN n = pcgTbN
    pad = pcgTbPad: lh = pcLineH
    ' the lines of cell c are ln(start(c) + 1 TO start(c + 1))
    lines = 1
    FOR c = 1 TO n
        pcWrap pcgTbCell(c), pcgTbW(c) - 2 * pad
        IF pcgLineN > lines THEN lines = pcgLineN
        start(c) = t
        IF t + pcgLineN > UBOUND(ln) THEN REDIM _PRESERVE ln(1 TO t + pcgLineN + 32) AS STRING, lnLast(1 TO t + pcgLineN + 32) AS LONG
        FOR k = 1 TO pcgLineN
            t = t + 1: ln(t) = pcgLine(k): lnLast(t) = pcgLineLast(k)
        NEXT
    NEXT
    start(n + 1) = t
    tw = 0
    FOR c = 1 TO pcgTbN: tw = tw + pcgTbW(c): NEXT
    fill = ""
    IF hdr THEN
        fill = pcgTbHFill
    ELSEIF LEN(pcgTbStripe) AND (pcgTbRow MOD 2) = 1 THEN
        fill = pcgTbStripe
    END IF
    ' the row in one piece, or in as many as there are pages it goes over
    DO
        take = lines - done
        rowH = take * lh + 2 * pad
        room = pcBottom(hdr) - pcgY
        IF rowH > room THEN
            top = pcgMT
            IF NOT hdr THEN
                top = top + pcgTbHH
                ' a row that has room on a page of its own is not divided
                IF done > 0 OR rowH > pcBottom(0) - 0.01 - top THEN take = INT((room - 2 * pad) / lh) ELSE take = 0
            END IF
            IF pcgY > top + 0.01 AND (hdr OR take < 1) THEN
                IF hdr THEN pcBreakPage: pcgX = pcgTbX ELSE pcTableBreak done
                _CONTINUE
            END IF
            IF take < 1 THEN take = 1
            rowH = take * lh + 2 * pad
        END IF
        y0 = pcgY
        IF hdr THEN
            IF pcgGHn THEN pcHeaderAt ELSE pcgTbHPage = pcgPage: pcgTbHTop = y0: pcgTbHAt = pcLen(pcgPC(pcgPage)): pcgTbHH = 0
        END IF
        IF LEN(fill) THEN
            pcSetFill fill
            pcOp pcN(pcgTbX) + " " + pcN(pcPY(y0 + rowH)) + " " + pcN(tw) + " " + pcN(rowH) + " re f"
        END IF
        x = pcgTbX
        FOR c = 1 TO n
            FOR k = 1 TO take
                t = start(c) + done + k
                IF t > start(c + 1) THEN EXIT FOR
                pcDrawLine x + pad, y0 + pad + (k - 1) * lh, pcgTbW(c) - 2 * pad, ln(t), pcgTbA(c), lnLast(t)
            NEXT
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
        done = done + take
    LOOP UNTIL done >= lines
    IF hdr THEN
        pcgTbHH = pcgTbHH + rowH: pcgTbHBot = pcgY: pcgTbHEnd = pcLen(pcgPC(pcgPage))
    ELSE
        pcgTbRow = pcgTbRow + 1: pcgTbHere = pcgTbHere + 1
        ' (a header row written on the way had cells of its own)
        n = pcSplit(cells, "|", pcgTbCell())
        FOR c = 1 TO n
            IF c <= pcgTbN THEN pcSumAdd c, pcgTbCell(c)
        NEXT
    END IF
    pcgFont = kf: pcgSize = ks: pcgTextCol = kc
END SUB

' Takes back a header row with nothing after it: the first row goes to the next page,
' which has the header row too.
SUB pcTakeHeader
    IF pcgTbHPage <> pcgPage OR pcgTbHTop <= pcgMT + 0.01 THEN EXIT SUB
    IF pcgY <> pcgTbHBot OR pcLen(pcgPC(pcgPage)) <> pcgTbHEnd THEN EXIT SUB
    pcgPC(pcgPage) = LEFT$(pcgPC(pcgPage), pcgTbHAt)
    pcgY = pcgTbHTop
    pcEmitReset
END SUB

' What the statements below begin with in a new document.
SUB pcNewMore
    DIM i AS LONG
    pcgGsN = 0: pcgCap = "0 J 0 j": pcgCapUsed = 0: pcgAlpha = 0: pcgAlN = 0: REDIM pcgAlDict(0) AS STRING
    pcMatrixReset
    pcgPath = "": pcgGrad = 0: pcgGradAt = -1: pcgShN = 0: pcgSyn = 0
    REDIM pcgShDict(0) AS STRING
    pcgTpN = 0: pcgTpOn = 0: pcgCapOn = 0
    REDIM pcgTpKey(0) AS STRING, pcgTpW(0) AS DOUBLE, pcgTpH(0) AS DOUBLE, pcgTpC(0) AS STRING
    REDIM pcgPR(0) AS LONG, pcgPT(0) AS LONG, pcgPB(0) AS STRING, pcgPos(0) AS LONG
    pcgDefT = 0: pcgDefB = "": pcgLbN = 0: pcgWm = ""
    REDIM pcgLbPage(0) AS LONG, pcgLbStyle(0) AS STRING, pcgLbPre(0) AS STRING, pcgLbStart(0) AS LONG
    pcgColN = 0
    pcgBkN = 0: REDIM pcgBkText(0) AS STRING, pcgBkLevel(0) AS LONG, pcgBkPage(0) AS LONG, pcgBkY(0) AS DOUBLE
    pcgAcnN = 0: REDIM pcgAnKey(0) AS STRING, pcgAnSum(0) AS LONG, pcgAnPage(0) AS LONG, pcgAnY(0) AS DOUBLE
    pcgHdN = 0: REDIM pcgHdText(0) AS STRING, pcgHdLevel(0) AS LONG, pcgHdPage(0) AS LONG, pcgHdY(0) AS DOUBLE, pcgHdFont(0) AS LONG
    FOR i = 1 TO 6: pcgHsFont(i) = 0: pcgHsSize(i) = 0: pcgHsCol(i) = "": pcgHsSyn(i) = 0: NEXT
    pcgTocOn = 0
    pcgFlMark = "": pcgFlBars = "": pcgFlBack = "": pcgLiN = 0
    pcTableMore
    pcgLang = "": pcgXmp = 0: pcgPwOn = 0
    $IF PAGECRAFT_CHARTS = DEFINED THEN
        pcChartNew
    $END IF
    $IF PAGECRAFT_FORMS = DEFINED THEN
        pcFormsNew
    $END IF
END SUB

'-------------------------------------------------------------------------------
' Paths, clipping, transparency, gradients, turning and scaling
'-------------------------------------------------------------------------------

' A number with 6 decimals, for the matrices of turned and scaled drawings.
FUNCTION pcF$ (v AS DOUBLE)
    DIM a AS DOUBLE, ip AS _INTEGER64, s AS STRING
    a = INT(ABS(v) * 1000000 + 0.5)
    IF a = 0 THEN pcF$ = "0": EXIT FUNCTION
    ip = INT(a / 1000000)
    s = RIGHT$("00000" + pcI(a - ip * 1000000), 6)
    DO WHILE RIGHT$(s, 1) = "0": s = LEFT$(s, LEN(s) - 1): LOOP
    IF LEN(s) THEN s = pcI(ip) + "." + s ELSE s = pcI(ip)
    IF v < 0 THEN s = "-" + s
    pcF$ = s
END FUNCTION

' A point of the page (in the units of PdfUnit) as "x y" in the page's content.
FUNCTION pcXY$ (x AS DOUBLE, y AS DOUBLE)
    pcXY$ = pcN(x * pcgK) + " " + pcN(pcPY(y * pcgK))
END FUNCTION

' Starts a path at (x, y). PdfLineTo, PdfCurveTo, PdfArcTo and PdfClosePath go on with
' it, and PdfDrawPath draws it.
SUB PdfMoveTo (x AS DOUBLE, y AS DOUBLE)
    pcNeedPage
    pcgPath = pcgPath + pcXY(x, y) + " m" + CHR$(10)
    pcgPathX = x: pcgPathY = y
END SUB

SUB pcNeedPath (who AS STRING)
    pcNeedPage
    IF LEN(pcgPath) = 0 THEN pcFail who + ": PdfMoveTo first"
END SUB

' A straight line of the path to (x, y).
SUB PdfLineTo (x AS DOUBLE, y AS DOUBLE)
    pcNeedPath "PdfLineTo"
    pcgPath = pcgPath + pcXY(x, y) + " l" + CHR$(10)
    pcgPathX = x: pcgPathY = y
END SUB

' A Bezier curve of the path to (x, y), pulled towards (x1, y1) and then (x2, y2).
SUB PdfCurveTo (x1 AS DOUBLE, y1 AS DOUBLE, x2 AS DOUBLE, y2 AS DOUBLE, x AS DOUBLE, y AS DOUBLE)
    pcNeedPath "PdfCurveTo"
    pcgPath = pcgPath + pcXY(x1, y1) + " " + pcXY(x2, y2) + " " + pcXY(x, y) + " c" + CHR$(10)
    pcgPathX = x: pcgPathY = y
END SUB

' An arc of the path around the centre (x, y) with radius r, from the angle a1 to a2: degrees,
' 0 to the right and 90 up (a2 less than a1 goes clockwise). A line joins it to the path before it.
SUB PdfArcTo (x AS DOUBLE, y AS DOUBLE, r AS DOUBLE, a1 AS DOUBLE, a2 AS DOUBLE)
    pcNeedPage
    pcArc x, y, r, a1, a2
END SUB

SUB pcArc (x AS DOUBLE, y AS DOUBLE, r AS DOUBLE, a1 AS DOUBLE, a2 AS DOUBLE)
    DIM n AS LONG, i AS LONG, st AS DOUBLE, a AS DOUBLE, b AS DOUBLE, k AS DOUBLE, turn AS DOUBLE
    turn = a2 - a1
    IF turn > 360 THEN turn = 360
    IF turn < -360 THEN turn = -360
    n = INT(ABS(turn) / 90 + 0.999999)
    IF n < 1 THEN n = 1
    st = turn / n * 3.14159265358979 / 180
    a = a1 * 3.14159265358979 / 180
    k = 4 / 3 * TAN(st / 4) * r
    IF LEN(pcgPath) THEN
        PdfLineTo x + r * COS(a), y - r * SIN(a)
    ELSE
        PdfMoveTo x + r * COS(a), y - r * SIN(a)
    END IF
    FOR i = 1 TO n
        b = a + st
        PdfCurveTo x + r * COS(a) - k * SIN(a), y - r * SIN(a) - k * COS(a), x + r * COS(b) + k * SIN(b), y - r * SIN(b) + k * COS(b), x + r * COS(b), y - r * SIN(b)
        a = b
    NEXT
END SUB

' Closes the path with a line to where it started.
SUB PdfClosePath
    pcNeedPath "PdfClosePath"
    pcgPath = pcgPath + "h" + CHR$(10)
END SUB

' Draws the path, which is then forgotten. style: "" or "line", "fill" or "both"; evenOdd -1
' leaves holes where the path goes around a place twice.
SUB PdfDrawPath (OPTIONAL style AS STRING = "", OPTIONAL evenOdd AS LONG = 0)
    DIM op AS STRING, p AS STRING
    pcNeedPath "PdfDrawPath"
    p = pcgPath: pcgPath = ""
    op = pcPaint(style)
    IF evenOdd <> 0 AND op <> "S" THEN op = op + "*"
    pcPathEnd p, op
END SUB

' A polygon with n corners (x(1), y(1)) to (x(n), y(n)).
SUB PdfPolygon (x() AS DOUBLE, y() AS DOUBLE, n AS LONG, OPTIONAL style AS STRING = "")
    DIM i AS LONG, p AS STRING, op AS STRING
    pcNeedPage
    IF n < 2 OR LBOUND(x) > 1 OR LBOUND(y) > 1 OR UBOUND(x) < n OR UBOUND(y) < n THEN pcFail "PdfPolygon: it needs the corners 1 to" + STR$(n) + " (2 or more) in both arrays"
    op = pcPaint(style)
    FOR i = 1 TO n
        p = p + pcXY(x(i), y(i))
        IF i = 1 THEN p = p + " m " ELSE p = p + " l "
    NEXT
    pcPathEnd p + "h ", op
END SUB

' An arc: a part of the circle with its centre at (x, y) and radius r, from the angle a1 to a2
' (degrees, 0 to the right and 90 up).
SUB PdfArc (x AS DOUBLE, y AS DOUBLE, r AS DOUBLE, a1 AS DOUBLE, a2 AS DOUBLE, OPTIONAL style AS STRING = "")
    DIM keep AS STRING
    pcNeedPage
    keep = pcgPath: pcgPath = ""
    pcArc x, y, r, a1, a2
    PdfDrawPath style
    pcgPath = keep
END SUB

' A slice of a pie, as PdfArc, with the lines to its centre.
SUB PdfPie (x AS DOUBLE, y AS DOUBLE, r AS DOUBLE, a1 AS DOUBLE, a2 AS DOUBLE, OPTIONAL style AS STRING = "")
    DIM keep AS STRING
    pcNeedPage
    keep = pcgPath: pcgPath = ""
    PdfMoveTo x, y
    pcArc x, y, r, a1, a2
    PdfClosePath
    PdfDrawPath style
    pcgPath = keep
END SUB

' The ends of lines ("butt", the default, "round" or "square") and their corners ("miter",
' "round" or "bevel") from now on.
SUB PdfLineEnds (ends AS STRING, OPTIONAL corners AS STRING = "miter")
    DIM a AS LONG, b AS LONG
    pcNeed
    SELECT CASE LCASE$(LTRIM$(RTRIM$(ends)))
        CASE "butt", "": a = 0
        CASE "round": a = 1
        CASE "square": a = 2
        CASE ELSE: pcFail "PdfLineEnds: butt, round or square, not " + ends
    END SELECT
    SELECT CASE LCASE$(LTRIM$(RTRIM$(corners)))
        CASE "miter", "": b = 0
        CASE "round": b = 1
        CASE "bevel": b = 2
        CASE ELSE: pcFail "PdfLineEnds: miter, round or bevel, not " + corners
    END SELECT
    pcgCap = pcI(a) + " J " + pcI(b) + " j": pcgCapUsed = -1
END SUB

' How solid everything drawn from now on is: 1 (solid, the default) to 0 (not to be seen).
' blend: how its colours mix with those under it: "normal", "multiply", "screen",
' "overlay", "darken" or "lighten".
SUB PdfAlpha (alpha AS DOUBLE, OPTIONAL blend AS STRING = "normal")
    DIM b AS STRING
    pcNeed
    IF alpha < 0 OR alpha > 1 THEN pcFail "PdfAlpha: from 0 to 1, not" + STR$(alpha)
    SELECT CASE LCASE$(LTRIM$(RTRIM$(blend)))
        CASE "normal", "": b = "Normal"
        CASE "multiply": b = "Multiply"
        CASE "screen": b = "Screen"
        CASE "overlay": b = "Overlay"
        CASE "darken": b = "Darken"
        CASE "lighten": b = "Lighten"
        CASE ELSE: pcFail "PdfAlpha: no such blend: " + blend
    END SELECT
    pcgAlpha = pcAlphaOf(alpha, b)
END SUB

' The number of a transparency among those of the document (0: solid, before any was used).
FUNCTION pcAlphaOf& (a AS DOUBLE, blend AS STRING)
    DIM s AS STRING, i AS LONG
    IF pcgAlN = 0 AND a = 1 AND blend = "Normal" THEN pcAlphaOf& = 0: EXIT FUNCTION
    s = "/ca " + pcN(a) + " /CA " + pcN(a) + " /BM /" + blend
    FOR i = 1 TO pcgAlN
        IF pcgAlDict(i) = s THEN pcAlphaOf& = i: EXIT FUNCTION
    NEXT
    IF pcgAlN = 0 THEN
        ' the first one: solid, to go back to
        pcgAlN = 1: REDIM _PRESERVE pcgAlDict(1) AS STRING: pcgAlDict(1) = "/ca 1 /CA 1 /BM /Normal"
    END IF
    pcgAlN = pcgAlN + 1: REDIM _PRESERVE pcgAlDict(pcgAlN) AS STRING
    pcgAlDict(pcgAlN) = s: pcAlphaOf& = pcgAlN
END FUNCTION

' Sets the transparency of what is drawn next, when it is not set already.
SUB pcSetAlpha
    IF pcgAlN = 0 OR pcgAlpha = pcgEmAlpha THEN EXIT SUB
    IF pcgAlpha <= 1 AND pcgEmAlpha >= 0 AND pcgEmAlpha <= 1 THEN EXIT SUB
    IF pcgAlpha THEN pcOp "/G" + pcI(pcgAlpha) + " gs" ELSE pcOp "/G1 gs"
    pcgEmAlpha = pcgAlpha
END SUB

' Fills the shapes drawn from now on with two colours that run into each other: how "right",
' "down", "diagonal" or "radial" (from the middle out). PdfFillColor goes back to one colour.
SUB PdfGradient (how AS STRING, r1 AS DOUBLE, g1 AS DOUBLE, b1 AS DOUBLE, r2 AS DOUBLE, g2 AS DOUBLE, b2 AS DOUBLE)
    DIM s AS STRING, i AS LONG
    pcNeed
    SELECT CASE LCASE$(LTRIM$(RTRIM$(how)))
        CASE "right", "": s = "/ShadingType 2 /Coords [0 0 1 0]"
        CASE "down": s = "/ShadingType 2 /Coords [0 1 0 0]"
        CASE "diagonal": s = "/ShadingType 2 /Coords [0 1 1 0]"
        CASE "radial": s = "/ShadingType 3 /Coords [0.5 0.5 0 0.5 0.5 0.7072]"
        CASE ELSE: pcFail "PdfGradient: right, down, diagonal or radial, not " + how
    END SELECT
    s = "<< " + s + " /ColorSpace /DeviceRGB /Extend [true true] /Function << /FunctionType 2 /Domain [0 1] /N 1 /C0 [" + pcCol(r1, g1, b1) + "] /C1 [" + pcCol(r2, g2, b2) + "] >> >>"
    pcgGrad = 0
    FOR i = 1 TO pcgShN
        IF pcgShDict(i) = s THEN pcgGrad = i
    NEXT
    IF pcgGrad = 0 THEN
        pcgShN = pcgShN + 1: REDIM _PRESERVE pcgShDict(pcgShN) AS STRING
        pcgShDict(pcgShN) = s: pcgGrad = pcgShN
    END IF
END SUB

' Ends a shape whose last line of content is pre: paints it with op, or with the gradient.
SUB pcPathEnd (pre AS STRING, op AS STRING)
    DIM p AS STRING, i AS LONG, c AS LONG, st AS LONG, x0 AS DOUBLE, y0 AS DOUBLE, x1 AS DOUBLE, y1 AS DOUBLE
    DIM v(0 TO 7) AS DOUBLE, n AS LONG, k AS LONG, w AS STRING
    IF pcgGradAt < 0 THEN pcOp pre + op: EXIT SUB
    p = MID$(pcgPC(pcgPage), pcgGradAt + 1) + pre
    pcgPC(pcgPage) = LEFT$(pcgPC(pcgPage), pcgGradAt)
    pcgGradAt = -1
    ' the box around the path, from its numbers
    x0 = 1E+30: y0 = 1E+30: x1 = -1E+30: y1 = -1E+30
    FOR i = 1 TO LEN(p) + 1
        IF i <= LEN(p) THEN c = ASC(p, i) ELSE c = 32
        IF c = 32 OR c = 10 THEN
            IF st THEN
                w = MID$(p, st, i - st): st = 0
                IF w = "re" AND n = 4 THEN v(2) = v(0) + v(2): v(3) = v(1) + v(3)
                IF ASC(w, 1) >= 97 THEN
                    FOR k = 0 TO n - 2 STEP 2
                        IF v(k) < x0 THEN x0 = v(k)
                        IF v(k) > x1 THEN x1 = v(k)
                        IF v(k + 1) < y0 THEN y0 = v(k + 1)
                        IF v(k + 1) > y1 THEN y1 = v(k + 1)
                    NEXT
                    n = 0
                ELSEIF n < 8 THEN
                    v(n) = VAL(w): n = n + 1
                END IF
            END IF
        ELSEIF st = 0 THEN
            st = i
        END IF
    NEXT
    IF RIGHT$(op, 1) = "*" THEN w = "W* n " ELSE w = "W n "
    IF x1 > x0 AND y1 > y0 THEN pcOp "q " + p + w + pcF(x1 - x0) + " 0 0 " + pcF(y1 - y0) + " " + pcF(x0) + " " + pcF(y0) + " cm /Sh" + pcI(pcgGrad) + " sh Q"
    IF LEFT$(op, 1) = "B" THEN pcOp p + "S"
END SUB

SUB pcMatrixReset
    DIM i AS LONG
    FOR i = 1 TO 6: pcgMx(i) = 0: NEXT
    pcgMx(1) = 1: pcgMx(4) = 1
END SUB

' Keeps the colours, the font, the lines and the transparency of this moment. What PdfRotate,
' PdfScale, PdfMove and the PdfClip statements do after it ends at PdfPop, which brings back
' what was kept.
SUB PdfPush
    DIM i AS LONG, n AS LONG
    pcNeedPage
    IF pcgGsN = 32 THEN pcFail "PdfPush: 32 are open already (PdfPop ends one)"
    pcgGsN = pcgGsN + 1: n = pcgGsN
    pcgSkS(n, 1) = pcgEmFill: pcgSkS(n, 2) = pcgEmStroke: pcgSkS(n, 3) = pcgEmLW: pcgSkS(n, 4) = pcgEmDash: pcgSkS(n, 5) = pcgEmCap
    pcgSkS(n, 6) = pcgTextCol: pcgSkS(n, 7) = pcgFillCol: pcgSkS(n, 8) = pcgLineCol: pcgSkS(n, 9) = pcgDash: pcgSkS(n, 10) = pcgCap
    pcgSkD(n, 1) = pcgEmAlpha: pcgSkD(n, 2) = pcgAlpha: pcgSkD(n, 3) = pcgLW: pcgSkD(n, 4) = pcgSize
    FOR i = 1 TO 6: pcgSkD(n, 4 + i) = pcgMx(i): NEXT
    pcgSkS(n, 11) = pcI(pcgFont): pcgSkS(n, 12) = pcI(pcgGrad)
    pcgSkPage(n) = -1
    pcOp "q"
END SUB

' Ends what the last PdfPush began.
SUB PdfPop
    DIM i AS LONG, n AS LONG
    pcNeedPage
    n = pcgGsN
    IF n = 0 THEN pcFail "PdfPop: PdfPush first"
    IF pcgSkPage(n) THEN
        pcOp "Q"
        pcgEmFill = pcgSkS(n, 1): pcgEmStroke = pcgSkS(n, 2): pcgEmLW = pcgSkS(n, 3): pcgEmDash = pcgSkS(n, 4): pcgEmCap = pcgSkS(n, 5)
        pcgEmAlpha = pcgSkD(n, 1)
        FOR i = 1 TO 6: pcgMx(i) = pcgSkD(n, 4 + i): NEXT
    END IF
    pcgTextCol = pcgSkS(n, 6): pcgFillCol = pcgSkS(n, 7): pcgLineCol = pcgSkS(n, 8): pcgDash = pcgSkS(n, 9): pcgCap = pcgSkS(n, 10)
    pcgAlpha = pcgSkD(n, 2): pcgLW = pcgSkD(n, 3): pcgSize = pcgSkD(n, 4)
    pcgFont = VAL(pcgSkS(n, 11)): pcgGrad = VAL(pcgSkS(n, 12))
    pcgGsN = n - 1
END SUB

' The content that ends what is still open on the page ("" when nothing is).
FUNCTION pcOpenEnds$
    DIM i AS LONG, s AS STRING
    s = ""
    FOR i = 1 TO pcgGsN
        IF pcgSkPage(i) THEN s = s + "Q" + CHR$(10)
    NEXT
    pcOpenEnds$ = s
END FUNCTION

' Leaves the page being written: a turn, a scale or a clip does not go on to another page.
SUB pcLeavePage
    DIM i AS LONG
    pcgPath = ""
    IF pcgGsN = 0 THEN EXIT SUB
    pcgPC(pcgPage) = pcgPC(pcgPage) + pcOpenEnds
    FOR i = 1 TO pcgGsN: pcgSkPage(i) = 0: NEXT
    pcMatrixReset
END SUB

SUB pcNeedPush (who AS STRING)
    pcNeedPage
    IF pcgGsN THEN IF pcgSkPage(pcgGsN) THEN EXIT SUB
    pcFail who + ": PdfPush first (PdfPop ends it)"
END SUB

' Puts the matrix (a b c d e f, in the page's points from the bottom-left) before the one there is.
SUB pcMatrix (a AS DOUBLE, b AS DOUBLE, c AS DOUBLE, d AS DOUBLE, e AS DOUBLE, f AS DOUBLE)
    DIM m(1 TO 6) AS DOUBLE, i AS LONG
    pcOp pcF(a) + " " + pcF(b) + " " + pcF(c) + " " + pcF(d) + " " + pcF(e) + " " + pcF(f) + " cm"
    m(1) = a * pcgMx(1) + b * pcgMx(3): m(2) = a * pcgMx(2) + b * pcgMx(4)
    m(3) = c * pcgMx(1) + d * pcgMx(3): m(4) = c * pcgMx(2) + d * pcgMx(4)
    m(5) = e * pcgMx(1) + f * pcgMx(3) + pcgMx(5): m(6) = e * pcgMx(2) + f * pcgMx(4) + pcgMx(6)
    FOR i = 1 TO 6: pcgMx(i) = m(i): NEXT
END SUB

' Turns what is drawn until PdfPop by angle degrees around (x, y); more than 0 is to the
' left, against the clock.
SUB PdfRotate (angle AS DOUBLE, x AS DOUBLE, y AS DOUBLE)
    DIM c AS DOUBLE, s AS DOUBLE, px AS DOUBLE, py AS DOUBLE
    pcNeedPush "PdfRotate"
    c = COS(angle * 3.14159265358979 / 180): s = SIN(angle * 3.14159265358979 / 180)
    px = x * pcgK: py = pcPY(y * pcgK)
    pcMatrix c, s, -s, c, px - c * px + s * py, py - s * px - c * py
END SUB

' Makes what is drawn until PdfPop sx times as wide and sy times as high; (x, y) stays where
' it is. Less than 0 mirrors.
SUB PdfScale (sx AS DOUBLE, sy AS DOUBLE, OPTIONAL x AS DOUBLE = 0, OPTIONAL y AS DOUBLE = 0)
    pcNeedPush "PdfScale"
    IF sx = 0 OR sy = 0 THEN pcFail "PdfScale: 0 is not a scale"
    pcMatrix sx, 0, 0, sy, x * pcgK * (1 - sx), pcPY(y * pcgK) * (1 - sy)
END SUB

' Moves what is drawn until PdfPop by dx to the right and dy down.
SUB PdfMove (dx AS DOUBLE, dy AS DOUBLE)
    pcNeedPush "PdfMove"
    pcMatrix 1, 0, 0, 1, dx * pcgK, -dy * pcgK
END SUB

' Only what is inside this rectangle is drawn, until PdfPop.
SUB PdfClipRect (x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE)
    pcNeedPush "PdfClipRect"
    pcOp pcXY(x, y + h) + " " + pcN(w * pcgK) + " " + pcN(h * pcgK) + " re W n"
END SUB

' Only what is inside this circle is drawn, until PdfPop.
SUB PdfClipCircle (x AS DOUBLE, y AS DOUBLE, r AS DOUBLE)
    DIM keep AS STRING
    pcNeedPush "PdfClipCircle"
    keep = pcgPath: pcgPath = ""
    pcArc x, y, r, 0, 360
    pcOp pcgPath + "h W n"
    pcgPath = keep
END SUB

' Only what is inside the path (PdfMoveTo ...) is drawn, until PdfPop. The path is then forgotten.
SUB PdfClipPath (OPTIONAL evenOdd AS LONG = 0)
    pcNeedPush "PdfClipPath"
    pcNeedPath "PdfClipPath"
    IF evenOdd THEN pcOp pcgPath + "W* n" ELSE pcOp pcgPath + "W n"
    pcgPath = ""
END SUB

' The rectangle on the page (points from the bottom-left) around a box that is drawn turned or moved.
FUNCTION pcRectOf$ (x0 AS DOUBLE, y0 AS DOUBLE, x1 AS DOUBLE, y1 AS DOUBLE)
    DIM i AS LONG, x AS DOUBLE, y AS DOUBLE, px AS DOUBLE, py AS DOUBLE
    DIM a AS DOUBLE, b AS DOUBLE, c AS DOUBLE, d AS DOUBLE
    IF pcgGsN = 0 THEN pcRectOf$ = pcN(x0) + " " + pcN(y0) + " " + pcN(x1) + " " + pcN(y1): EXIT FUNCTION
    a = 1E+30: b = 1E+30: c = -1E+30: d = -1E+30
    FOR i = 0 TO 3
        IF i AND 1 THEN x = x1 ELSE x = x0
        IF i AND 2 THEN y = y1 ELSE y = y0
        px = x * pcgMx(1) + y * pcgMx(3) + pcgMx(5): py = x * pcgMx(2) + y * pcgMx(4) + pcgMx(6)
        IF px < a THEN a = px
        IF px > c THEN c = px
        IF py < b THEN b = py
        IF py > d THEN d = py
    NEXT
    pcRectOf$ = pcN(a) + " " + pcN(b) + " " + pcN(c) + " " + pcN(d)
END FUNCTION

' Draws a QR code, a bar code or any pattern of squares in the box at (x, y), w wide and h
' high. rows: the rows of the pattern, with CHR$(10) between them; "1", "#" and "X" are dark
' (in the fill colour), "0", "." and a space are left as they are. One row makes bars.
SUB PdfPattern (rows AS STRING, x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE)
    REDIM ln(0) AS STRING
    DIM n AS LONG, m AS LONG, i AS LONG, j AS LONG, st AS LONG, s AS STRING, p AS STRING, dark AS LONG
    DIM cw AS DOUBLE, ch AS DOUBLE
    pcNeedPage
    s = pcReplace(rows, CHR$(13), "")
    DO WHILE RIGHT$(s, 1) = CHR$(10): s = LEFT$(s, LEN(s) - 1): LOOP
    n = pcSplit(s, CHR$(10), ln())
    FOR i = 1 TO n
        IF pcLen(ln(i)) > m THEN m = pcLen(ln(i))
    NEXT
    IF m = 0 OR w <= 0 OR h <= 0 THEN pcFail "PdfPattern: there is nothing to draw"
    cw = w * pcgK / m: ch = h * pcgK / n
    FOR i = 1 TO n
        s = ln(i) + "0": st = 0
        FOR j = 1 TO LEN(s)
            SELECT CASE ASC(s, j)
                CASE 49, 35, 88, 120: dark = -1
                CASE 48, 46, 32: dark = 0
                CASE ELSE: pcFail "PdfPattern: the pattern has " + CHR$(34) + MID$(s, j, 1) + CHR$(34) + ", not 1, #, X, 0, . or a space"
            END SELECT
            IF dark THEN
                IF st = 0 THEN st = j
            ELSEIF st THEN
                p = p + pcN(x * pcgK + (st - 1) * cw) + " " + pcN(pcPY(y * pcgK + i * ch)) + " " + pcN((j - st) * cw) + " " + pcN(ch) + " re" + CHR$(10)
                st = 0
            END IF
        NEXT
    NEXT
    pcSetFill pcgFillCol
    IF LEN(p) THEN pcOp p + "f"
END SUB

'-------------------------------------------------------------------------------
' Templates, and more about pages
'-------------------------------------------------------------------------------

' Draws on page 0 from here: a sheet of w x h points that is not a page.
SUB pcSheetOn (w AS DOUBLE, h AS DOUBLE)
    pcgTpKeep = pcgPage
    pcgTpKeepD(1) = pcgX: pcgTpKeepD(2) = pcgY: pcgTpKeepD(3) = pcgML: pcgTpKeepD(4) = pcgMT
    pcgTpKeepD(5) = pcgMR: pcgTpKeepD(6) = pcgMB: pcgTpKeepD(7) = pcgColN: pcgTpKeepD(8) = pcgEmAlpha
    pcgTpEm(1) = pcgEmFill: pcgTpEm(2) = pcgEmStroke: pcgTpEm(3) = pcgEmLW: pcgTpEm(4) = pcgEmDash: pcgTpEm(5) = pcgEmCap
    pcgPage = 0: pcgCapOn = -1
    pcgPW(0) = w: pcgPH(0) = h: pcgPC(0) = ""
    pcgX = 0: pcgY = 0: pcgML = 0: pcgMT = 0: pcgMR = 0: pcgMB = -1E+9: pcgColN = 0
    pcEmitReset
END SUB

' Goes back to the page; what was drawn on the sheet.
FUNCTION pcSheetOff$
    pcSheetOff$ = pcgPC(0)
    pcgPC(0) = "": pcgPage = pcgTpKeep: pcgCapOn = 0
    pcgX = pcgTpKeepD(1): pcgY = pcgTpKeepD(2): pcgML = pcgTpKeepD(3): pcgMT = pcgTpKeepD(4)
    pcgMR = pcgTpKeepD(5): pcgMB = pcgTpKeepD(6): pcgColN = pcgTpKeepD(7): pcgEmAlpha = pcgTpKeepD(8)
    pcgEmFill = pcgTpEm(1): pcgEmStroke = pcgTpEm(2): pcgEmLW = pcgTpEm(3): pcgEmDash = pcgTpEm(4): pcgEmCap = pcgTpEm(5)
END FUNCTION

' What is not for templates (links, notes, fields, new pages).
SUB pcNoSheet (who AS STRING)
    pcNeed
    IF pcgCapOn THEN pcFail who + ": not in a template (PdfTemplateEnd first)"
END SUB

' Starts a template: what is drawn up to PdfTemplateEnd goes into it and not on the page. Its
' top-left corner is 0, 0; w and h are its size (the size of the page when left out).
SUB PdfTemplate (tplName AS STRING, OPTIONAL w AS DOUBLE = 0, OPTIONAL h AS DOUBLE = 0)
    DIM k AS STRING, wp AS DOUBLE, hp AS DOUBLE
    pcNoSheet "PdfTemplate"
    k = LCASE$(LTRIM$(RTRIM$(tplName)))
    IF LEN(k) = 0 THEN pcFail "PdfTemplate: the template needs a name"
    IF pcFindTemplate(k) THEN pcFail "PdfTemplate: there is a template called " + tplName + " already"
    IF pcgTbOn THEN pcFail "PdfTemplate: PdfTableEnd first"
    IF pcgGsN THEN pcFail "PdfTemplate: PdfPop first"
    wp = w * pcgK: hp = h * pcgK
    IF wp <= 0 THEN wp = PdfPageWidth * pcgK
    IF hp <= 0 THEN hp = PdfPageHeight * pcgK
    pcgTpN = pcgTpN + 1
    REDIM _PRESERVE pcgTpKey(pcgTpN) AS STRING, pcgTpW(pcgTpN) AS DOUBLE, pcgTpH(pcgTpN) AS DOUBLE, pcgTpC(pcgTpN) AS STRING
    pcgTpKey(pcgTpN) = k: pcgTpW(pcgTpN) = wp: pcgTpH(pcgTpN) = hp
    pcSheetOn wp, hp
    pcgTpOn = -1
END SUB

' Ends the template and goes back to the page, where it was.
SUB PdfTemplateEnd
    pcNeed
    IF pcgTpOn = 0 THEN pcFail "PdfTemplateEnd: PdfTemplate first"
    IF pcgTbOn THEN pcFail "PdfTemplateEnd: PdfTableEnd first"
    pcLeavePage
    pcgGsN = 0
    pcgTpC(pcgTpN) = pcSheetOff
    pcgTpOn = 0
END SUB

FUNCTION pcFindTemplate& (tplName AS STRING)
    DIM i AS LONG, k AS STRING
    k = LCASE$(LTRIM$(RTRIM$(tplName)))
    FOR i = 1 TO pcgTpN
        IF pcgTpKey(i) = k THEN pcFindTemplate& = i: EXIT FUNCTION
    NEXT
    pcFindTemplate& = 0
END FUNCTION

' Draws a template with its top-left corner at (x, y). w and h: its size there; one of them
' keeps the proportions, neither the size it was made with. It is in the file once.
SUB PdfDrawTemplate (tplName AS STRING, x AS DOUBLE, y AS DOUBLE, OPTIONAL w AS DOUBLE = 0, OPTIONAL h AS DOUBLE = 0)
    DIM i AS LONG, sx AS DOUBLE, sy AS DOUBLE
    pcNeedPage
    i = pcFindTemplate(tplName)
    IF i = 0 OR (pcgTpOn <> 0 AND i = pcgTpN) THEN pcFail "PdfDrawTemplate: there is no template called " + tplName
    sx = w * pcgK / pcgTpW(i): sy = h * pcgK / pcgTpH(i)
    IF sx <= 0 AND sy <= 0 THEN
        sx = 1: sy = 1
    ELSEIF sx <= 0 THEN
        sx = sy
    ELSEIF sy <= 0 THEN
        sy = sx
    END IF
    pcSetAlpha
    pcOp "q " + pcF(sx) + " 0 0 " + pcF(sy) + " " + pcF(x * pcgK) + " " + pcF(pcPY(y * pcgK) - pcgTpH(i) * sy) + " cm /T" + pcI(i) + " Do Q"
END SUB

' The template behind the pages from now on, this one too, stretched over each ("" for none).
SUB PdfPageTemplate (tplName AS STRING)
    pcNoSheet "PdfPageTemplate"
    pcgDefT = 0
    IF LEN(LTRIM$(tplName)) THEN
        pcgDefT = pcFindTemplate(tplName)
        IF pcgDefT = 0 THEN pcFail "PdfPageTemplate: there is no template called " + tplName
    END IF
    IF pcgPage THEN pcgPT(pcgPage) = pcgDefT
END SUB

' The colour of the pages from now on, this one too; -1, -1, -1 for none.
SUB PdfPageColor (r AS DOUBLE, g AS DOUBLE, b AS DOUBLE)
    pcNoSheet "PdfPageColor"
    IF r < 0 THEN pcgDefB = "" ELSE pcgDefB = pcCol(r, g, b)
    IF pcgPage THEN pcgPB(pcgPage) = pcgDefB
END SUB

' Shows and prints this page turned by 90, 180 or 270 degrees with the clock (0: as it is).
' It is still drawn on as if it were not.
SUB PdfPageRotate (degrees AS LONG)
    DIM d AS LONG
    pcNoSheet "PdfPageRotate"
    pcNeedPage
    d = degrees MOD 360
    IF d < 0 THEN d = d + 360
    IF d MOD 90 THEN pcFail "PdfPageRotate: 0, 90, 180 or 270, not" + STR$(degrees)
    pcgPR(pcgPage) = d
END SUB

' How readers number the pages from this one on: style "1", "i", "I", "a", "A" or "" (no
' number), prefix before it, start for this page. {label} in PdfHeader and PdfFooter is it.
SUB PdfPageLabel (style AS STRING, OPTIONAL prefix AS STRING = "", OPTIONAL start AS LONG = 1)
    DIM i AS LONG
    pcNoSheet "PdfPageLabel"
    pcNeedPage
    IF INSTR("|1|i|I|a|A||", "|" + style + "|") = 0 THEN pcFail "PdfPageLabel: 1, i, I, a, A or nothing, not " + style
    IF start < 1 THEN pcFail "PdfPageLabel: the first number is 1 or more"
    FOR i = 1 TO pcgLbN
        IF pcgLbPage(i) = pcgPage THEN EXIT FOR
    NEXT
    IF i > pcgLbN THEN
        pcgLbN = i
        REDIM _PRESERVE pcgLbPage(i) AS LONG, pcgLbStyle(i) AS STRING, pcgLbPre(i) AS STRING, pcgLbStart(i) AS LONG
    END IF
    pcgLbPage(i) = pcgPage: pcgLbStyle(i) = style: pcgLbPre(i) = prefix: pcgLbStart(i) = start
END SUB

' The label of the page at place p of the file.
FUNCTION pcLabelOf$ (p AS LONG)
    DIM i AS LONG, best AS LONG, at AS LONG, n AS LONG
    FOR i = 1 TO pcgLbN
        n = pcPlaceOf(pcgLbPage(i))
        IF n <= p AND n > at THEN at = n: best = i
    NEXT
    IF best = 0 THEN pcLabelOf$ = pcI(p): EXIT FUNCTION
    pcLabelOf$ = pcgLbPre(best) + pcCount(p - at + pcgLbStart(best), pcgLbStyle(best))
END FUNCTION

' The place of a page in the file: its number, moved on by a table of contents before it.
FUNCTION pcPlaceOf& (p AS LONG)
    IF p <= UBOUND(pcgPos) AND p > 0 THEN pcPlaceOf& = pcgPos(p) ELSE pcPlaceOf& = p
END FUNCTION

' The number n written as style says: "1", "i", "I", "a", "A", U+0E01 (Thai letters), U+0E51 (Thai digits).
FUNCTION pcCount$ (n AS LONG, style AS STRING)
    DIM r AS STRING, i AS LONG, v AS LONG, cp AS LONG
    SELECT CASE style
        CASE "i", "I"
            IF n > 9999 THEN pcCount$ = pcI(n): EXIT FUNCTION
            v = n
            DO WHILE v >= 1000: r = r + "m": v = v - 1000: LOOP
            r = r + pcRoman(v \ 100, "c", "d", "m") + pcRoman((v \ 10) MOD 10, "x", "l", "c") + pcRoman(v MOD 10, "i", "v", "x")
            IF style = "I" THEN r = UCASE$(r)
        CASE "a": r = STRING$((n - 1) \ 26 + 1, CHR$(97 + (n - 1) MOD 26))
        CASE "A": r = STRING$((n - 1) \ 26 + 1, CHR$(65 + (n - 1) MOD 26))
        CASE CHR$(224) + CHR$(184) + CHR$(129)
            ' the consonants without the two that are not used any more
            v = (n - 1) MOD 42: cp = &HE01 + v
            IF cp >= &HE03 THEN cp = cp + 1
            IF cp >= &HE05 THEN cp = cp + 1
            FOR i = 0 TO (n - 1) \ 42: r = r + pcUtf8Of(cp): NEXT
        CASE CHR$(224) + CHR$(185) + CHR$(145)
            FOR i = 1 TO LEN(pcI(n)): r = r + pcUtf8Of(&HE50 + VAL(MID$(pcI(n), i, 1))): NEXT
        CASE "": r = ""
        CASE ELSE: r = pcI(n)
    END SELECT
    pcCount$ = r
END FUNCTION

FUNCTION pcRoman$ (d AS LONG, one AS STRING, five AS STRING, ten AS STRING)
    SELECT CASE d
        CASE 1 TO 3: pcRoman$ = STRING$(d, one)
        CASE 4: pcRoman$ = one + five
        CASE 5 TO 8: pcRoman$ = five + STRING$(d - 5, one)
        CASE 9: pcRoman$ = one + ten
        CASE ELSE: pcRoman$ = ""
    END SELECT
END FUNCTION

' A code point as UTF-8.
FUNCTION pcUtf8Of$ (cp AS LONG)
    IF cp < 128 THEN
        pcUtf8Of$ = CHR$(cp)
    ELSEIF cp < 2048 THEN
        pcUtf8Of$ = CHR$(192 + cp \ 64) + CHR$(128 + cp MOD 64)
    ELSEIF cp < 65536 THEN
        pcUtf8Of$ = CHR$(224 + cp \ 4096) + CHR$(128 + (cp \ 64) MOD 64) + CHR$(128 + cp MOD 64)
    ELSE
        pcUtf8Of$ = CHR$(240 + cp \ 262144) + CHR$(128 + (cp \ 4096) MOD 64) + CHR$(128 + (cp \ 64) MOD 64) + CHR$(128 + cp MOD 64)
    END IF
END FUNCTION

' Writes text across every page, over what is on it: in the font and colour of this moment,
' turned by angle degrees, size points high (0: as large as fits), alpha how solid (0 to 1).
' "" for none.
SUB PdfWatermark (s AS STRING, OPTIONAL angle AS DOUBLE = 45, OPTIONAL size AS DOUBLE = 0, OPTIONAL alpha AS DOUBLE = 0.15)
    pcNeed
    IF alpha < 0 OR alpha > 1 THEN pcFail "PdfWatermark: how solid it is goes from 0 to 1, not" + STR$(alpha)
    pcgWm = s: pcgWmFont = pcgFont: pcgWmSize = size: pcgWmCol = pcgTextCol: pcgWmTurn = angle
    pcgWmAlpha = 0
    IF LEN(s) THEN pcgWmAlpha = pcAlphaOf(alpha, "Normal")
END SUB

' Writes the watermark on page p, whose content is being made.
SUB pcDrawWatermark (p AS LONG)
    DIM kf AS LONG, ks AS DOUBLE, kc AS STRING, ka AS LONG, w AS DOUBLE, c AS DOUBLE, s AS DOUBLE, a AS DOUBLE, t AS DOUBLE
    kf = pcgFont: ks = pcgSize: kc = pcgTextCol: ka = pcgAlpha
    pcgPage = p: pcgFont = pcgWmFont: pcgTextCol = pcgWmCol: pcgAlpha = pcgWmAlpha
    c = COS(pcgWmTurn * 3.14159265358979 / 180): s = SIN(pcgWmTurn * 3.14159265358979 / 180)
    pcgSize = pcgWmSize
    IF pcgSize <= 0 THEN
        ' the largest that stays on the page with a tenth of it free
        pcgSize = 100: w = pcWidthPt(pcgWm)
        IF w <= 0 THEN w = 1
        a = 0.9 * pcgPW(p) / (ABS(c) * w + ABS(s) * 100): t = 0.9 * pcgPH(p) / (ABS(s) * w + ABS(c) * 100)
        IF t < a THEN a = t
        pcgSize = 100 * a
    END IF
    w = pcWidthPt(pcgWm)
    t = pcgFCap(pcgFont)
    IF t <= 0 THEN t = 0.72
    pcOp "q " + pcF(c) + " " + pcF(s) + " " + pcF(-s) + " " + pcF(c) + " " + pcF(pcgPW(p) / 2) + " " + pcF(pcgPH(p) / 2) + " cm"
    pcSetAlpha
    pcDrawGlyphs -w / 2, -t * pcgSize / 2, 0
    pcOp "Q"
    pcgFont = kf: pcgSize = ks: pcgTextCol = kc: pcgAlpha = ka
    pcgEmFill = "?": pcgEmAlpha = -1
END SUB

' Text and tables flow in n columns with a gap between them, from the cursor down: a full
' column goes on in the next one, the last on a new page. PdfColumns 1 ends them; the cursor
' is then under the longest.
SUB PdfColumns (n AS LONG, OPTIONAL gap AS DOUBLE = 0)
    DIM g AS DOUBLE, w AS DOUBLE
    pcNoSheet "PdfColumns"
    pcNeedPage
    IF pcgTbOn THEN pcFail "PdfColumns: PdfTableEnd first"
    IF pcgColN THEN
        IF pcgColLow > pcgY THEN pcgY = pcgColLow
        pcgX = pcgColX: pcgColN = 0
    END IF
    IF n < 2 THEN EXIT SUB
    g = gap * pcgK
    IF g <= 0 THEN g = 6 * 72 / 25.4
    w = (pcgPW(pcgPage) - pcgMR - pcgML - (n - 1) * g) / n
    IF w < pcgSize THEN pcFail "PdfColumns: there is no room for" + STR$(n) + " columns"
    pcgColN = n: pcgColI = 1: pcgColX = pcgML: pcgColW = w: pcgColGap = g
    pcgX = pcgML: pcgColTop = pcgY: pcgColLow = pcgY
END SUB

' Goes on at the top of the next column, or of the next page.
SUB PdfColumnBreak
    pcNoSheet "PdfColumnBreak"
    pcNeedPage
    IF pcgTbOn THEN pcFail "PdfColumnBreak: PdfTableEnd first"
    pcBreakPage
END SUB

' Goes to the next column or page when there are less than h left on this one, so that what
' comes next stays in one piece.
SUB PdfKeep (h AS DOUBLE)
    pcNeedPage
    pcRoom h * pcgK
END SUB

' How much is left above the bottom margin.
FUNCTION PdfRoom#
    pcNeedPage
    IF pcgCapOn THEN PdfRoom# = (pcgPH(0) - pcgY) / pcgK ELSE PdfRoom# = (pcgPH(pcgPage) - pcgMB - pcgY) / pcgK
END FUNCTION

' Room for h points: on this page, or at the top of the next column or page.
SUB pcRoom (h AS DOUBLE)
    DO WHILE pcgY + h > pcgPH(pcgPage) - pcgMB + 0.01 AND pcgY > pcgMT + 0.01
        pcBreakPage
    LOOP
END SUB

'-------------------------------------------------------------------------------
' Bookmarks, anchors, headings and the table of contents
'-------------------------------------------------------------------------------

' Adds a bookmark to the outline that readers show beside the pages: to the cursor's place, or to
' y on this page. level 1 is the outermost.
SUB PdfBookmark (title AS STRING, OPTIONAL level AS LONG = 1, OPTIONAL y AS DOUBLE = -1)
    pcNoSheet "PdfBookmark"
    pcNeedPage
    IF level < 1 THEN pcFail "PdfBookmark: the level is 1 or more"
    IF LEN(title) = 0 THEN pcFail "PdfBookmark: the bookmark needs a title"
    IF y >= 0 THEN pcAddBookmark title, level, y * pcgK ELSE pcAddBookmark title, level, pcgY
END SUB

SUB pcAddBookmark (title AS STRING, level AS LONG, y AS DOUBLE)
    DIM n AS LONG
    n = pcgBkN + 1: pcgBkN = n
    REDIM _PRESERVE pcgBkText(n) AS STRING, pcgBkLevel(n) AS LONG, pcgBkPage(n) AS LONG, pcgBkY(n) AS DOUBLE
    pcgBkText(n) = title: pcgBkPage(n) = pcgPage: pcgBkY(n) = pcgPH(pcgPage) - y
    ' a level only goes one deeper than the bookmark before it
    pcgBkLevel(n) = level
    IF n = 1 THEN pcgBkLevel(n) = 1 ELSE IF level > pcgBkLevel(n - 1) + 1 THEN pcgBkLevel(n) = pcgBkLevel(n - 1) + 1
END SUB

' Gives this place (the cursor's, or y on this page) a name that links go to: "#name". Links
' may come before it.
SUB PdfAnchor (anchorName AS STRING, OPTIONAL y AS DOUBLE = -1)
    DIM n AS LONG, k AS STRING
    pcNoSheet "PdfAnchor"
    pcNeedPage
    k = LCASE$(LTRIM$(RTRIM$(anchorName)))
    IF LEN(k) = 0 THEN pcFail "PdfAnchor: the place needs a name"
    IF pcFindAnchor(k) THEN pcFail "PdfAnchor: there is a place called " + anchorName + " already"
    n = pcNewAnchor(k): pcgAnPage(n) = pcgPage
    IF y >= 0 THEN pcgAnY(n) = pcgPH(pcgPage) - y * pcgK ELSE pcgAnY(n) = pcgPH(pcgPage) - pcgY
END SUB

FUNCTION pcFindAnchor& (k AS STRING)
    DIM i AS LONG, sum AS LONG
    sum = pcSumOf(k): pcFindAnchor& = 0
    FOR i = 1 TO pcgAcnN
        IF pcgAnSum(i) = sum THEN IF pcgAnKey(i) = k THEN pcFindAnchor& = i: EXIT FUNCTION
    NEXT
END FUNCTION

' A new place with this name; its number.
FUNCTION pcNewAnchor& (k AS STRING)
    DIM n AS LONG
    n = pcgAcnN + 1: pcgAcnN = n
    REDIM _PRESERVE pcgAnKey(n) AS STRING, pcgAnSum(n) AS LONG, pcgAnPage(n) AS LONG, pcgAnY(n) AS DOUBLE
    pcgAnKey(n) = k: pcgAnSum(n) = pcSumOf(k)
    pcNewAnchor& = n
END FUNCTION

' A number made of a text: texts are the same only when theirs are, and numbers are compared faster.
FUNCTION pcSumOf& (s AS STRING)
    DIM i AS LONG, h AS _INTEGER64
    FOR i = 1 TO LEN(s): h = (h * 31 + ASC(s, i)) AND 1073741823: NEXT
    pcSumOf& = h
END FUNCTION

' How the headings of a level (1 to 6) look: font ("" for the bold one of the text's font),
' size in points (0 for one that goes with the text), and colour (-1: that of the text).
SUB PdfHeadingStyle (level AS LONG, fontName AS STRING, OPTIONAL size AS DOUBLE = 0, OPTIONAL r AS DOUBLE = -1, OPTIONAL g AS DOUBLE = 0, OPTIONAL b AS DOUBLE = 0)
    pcNeed
    IF level < 1 OR level > 6 THEN pcFail "PdfHeadingStyle: the level is 1 to 6, not" + STR$(level)
    pcgHsFont(level) = 0
    IF LEN(LTRIM$(fontName)) THEN pcgHsFont(level) = pcFontOf(fontName, "PdfHeadingStyle")
    pcgHsSize(level) = size
    IF r < 0 THEN pcgHsCol(level) = "" ELSE pcgHsCol(level) = pcCol(r, g, b)
END SUB

' The font of a name, "thai" among them; the program ends when there is none.
FUNCTION pcFontOf& (fontName AS STRING, who AS STRING)
    DIM f AS LONG
    f = pcFindFont(fontName)
    IF f = 0 THEN f = pcThaiFont(fontName)
    IF f = 0 THEN pcFail who + ": no font called " + fontName + " (PdfLoadFont loads a .ttf file)"
    pcFontOf& = f
END FUNCTION

' Writes a heading of level 1 to 6, adds it to the bookmarks and to the table of contents
' (PdfContents), and stays on the page of the text after it.
SUB PdfHeading (s AS STRING, OPTIONAL level AS LONG = 1)
    pcHeading s, level, 0
END SUB

SUB pcHeading (s AS STRING, level AS LONG, marks AS LONG)
    DIM kf AS LONG, ks AS DOUBLE, kc AS STRING, ky AS LONG, f AS LONG, syn AS LONG, n AS LONG, lh AS DOUBLE
    pcNoSheet "PdfHeading"
    pcNeedPage
    IF level < 1 OR level > 6 THEN pcFail "PdfHeading: the level is 1 to 6, not" + STR$(level)
    kf = pcgFont: ks = pcgSize: kc = pcgTextCol: ky = pcgSyn: lh = pcLineH
    IF pcgHsFont(level) THEN f = pcgHsFont(level): syn = 0 ELSE f = pcFaceOf(pcgFont, 1, syn)
    pcgFont = f: pcgSyn = syn
    IF pcgHsSize(level) > 0 THEN
        pcgSize = pcgHsSize(level)
    ELSE
        pcgSize = ks * VAL(MID$("1.8 1.451.2 1.1 1.0 1.0 ", level * 4 - 3, 4))
    END IF
    IF LEN(pcgHsCol(level)) THEN pcgTextCol = pcgHsCol(level)
    IF pcgY > pcgMT + 0.01 THEN IF pcgColN = 0 OR pcgY > pcgColTop + 0.01 THEN pcgY = pcgY + pcgSize * 0.6
    pcRichRead s, marks
    pcRichBreak 1, pcPrintW
    ' its lines and two of the text after it
    pcRoom pcRichH(1, pcgRlN) + 2 * lh
    IF LEN(pcgRxPlain) THEN
        n = pcgHdN + 1: pcgHdN = n
        REDIM _PRESERVE pcgHdText(n) AS STRING, pcgHdLevel(n) AS LONG, pcgHdPage(n) AS LONG, pcgHdY(n) AS DOUBLE, pcgHdFont(n) AS LONG
        pcgHdText(n) = pcReplace(pcgRxPlain, CHR$(10), " "): pcgHdLevel(n) = level: pcgHdPage(n) = pcgPage: pcgHdY(n) = pcgPH(pcgPage) - pcgY: pcgHdFont(n) = kf
        pcAddBookmark pcgHdText(n), level, pcgY
    END IF
    pcFlow s, marks, 0
    pcgY = pcgY + pcgSize * 0.25
    pcgFont = kf: pcgSize = ks: pcgTextCol = kc: pcgSyn = ky
END SUB

' The bold (1), slanted (2) or bold and slanted (3) font that goes with font f. When there is
' none it is f itself, and syn says what has to be made from its letters.
FUNCTION pcFaceOf& (f AS LONG, face AS LONG, syn AS LONG)
    DIM k AS STRING, g AS LONG, want AS LONG, tail AS STRING
    syn = 0
    IF face = 0 OR f = 13 OR f = 14 THEN pcFaceOf& = f: EXIT FUNCTION
    IF f <= 12 THEN
        want = ((f - 1) MOD 4) OR face
        pcFaceOf& = ((f - 1) \ 4) * 4 + 1 + want: EXIT FUNCTION
    END IF
    k = pcgFKey(f)
    IF face = 1 THEN tail = "-bold" ELSE IF face = 2 THEN tail = "-italic" ELSE tail = "-bolditalic"
    g = pcFindFont(k + tail)
    IF g = 0 AND k = "thai" AND face = 1 THEN g = pcThaiFont("thai-bold")
    IF g THEN pcFaceOf& = g: EXIT FUNCTION
    IF face = 3 THEN
        g = pcFindFont(k + "-bold")
        IF g = 0 AND k = "thai" THEN g = pcThaiFont("thai-bold")
        IF g THEN syn = 2: pcFaceOf& = g: EXIT FUNCTION
    END IF
    syn = face
    IF RIGHT$(k, 5) = "-bold" THEN syn = face AND 2
    pcFaceOf& = f
END FUNCTION

' Puts a table of contents after the page being written (before the first page: at the start),
' on pages of its own, made of the headings (PdfHeading) of levels 1 to levels when the file
' is written. title is above it. Font and colour are those of this moment. There is one; the last PdfContents counts.
SUB PdfContents (OPTIONAL title AS STRING = "Contents", OPTIONAL levels AS LONG = 3)
    pcNoSheet "PdfContents"
    IF levels < 1 OR levels > 6 THEN pcFail "PdfContents: 1 to 6 levels, not" + STR$(levels)
    pcgTocOn = -1: pcgTocAfter = pcgPage: pcgTocTitle = title: pcgTocLevels = levels
    pcgTocFont = pcgFont: pcgTocSize = pcgSize: pcgTocCol = pcgTextCol
    IF pcgPage THEN pcgTocW = pcgPW(pcgPage): pcgTocH = pcgPH(pcgPage) ELSE pcgTocW = pcgDefW: pcgTocH = pcgDefH
    pcgTocM(1) = pcgML: pcgTocM(2) = pcgMT: pcgTocM(3) = pcgMR: pcgTocM(4) = pcgMB: pcgTocM(5) = pcgLS
END SUB

' Makes the pages of the table of contents, after the last page of the document, and gives every
' page its place in the file. The program's pages stay as they are.
SUB pcMakeContents
    DIM kf AS LONG, ks AS DOUBLE, kc AS STRING, kp AS LONG, kx AS DOUBLE, ky AS DOUBLE, kl AS DOUBLE, ka AS LONG, kcol AS LONG
    DIM m(1 TO 4) AS DOUBLE, pass AS LONG, n AS LONG, p AS LONG, i AS LONG, k AS LONG, lh AS DOUBLE, x AS DOUBLE, w AS DOUBLE
    DIM nw AS DOUBLE, num AS STRING, tw AS DOUBLE, dw AS DOUBLE, c AS LONG, syn AS LONG, kb AS LONG, y0 AS DOUBLE, first AS LONG
    DIM kal AS LONG
    IF pcgTocOn = 0 THEN EXIT SUB
    kf = pcgFont: ks = pcgSize: kc = pcgTextCol: kp = pcgPage: kx = pcgX: ky = pcgY: kl = pcgLS: ka = pcgAlpha: kcol = pcgColN
    kb = pcgSyn: kal = pcgAlign
    m(1) = pcgML: m(2) = pcgMT: m(3) = pcgMR: m(4) = pcgMB
    pcgML = pcgTocM(1): pcgMT = pcgTocM(2): pcgMR = pcgTocM(3): pcgMB = pcgTocM(4): pcgLS = pcgTocM(5)
    pcgTextCol = pcgTocCol: pcgAlpha = 0: pcgColN = 0: pcgAlign = 0
    first = pcgPages + 1
    ' the first pass counts the pages, the second writes them
    FOR pass = 1 TO 2
        n = 1: pcgY = pcgMT
        IF pass = 2 THEN pcgPage = first: pcEmitReset
        IF LEN(pcgTocTitle) THEN
            pcgFont = pcFaceOf(pcgTocFont, 1, syn): pcgSyn = syn: pcgSize = pcgTocSize * 1.8
            IF pass = 2 THEN pcDrawLine pcgML, pcgY, 0, pcgTocTitle, 0, -1
            pcgY = pcgY + pcLineH + pcgTocSize * 0.6
        END IF
        FOR i = 1 TO pcgHdN
            IF pcgHdLevel(i) > pcgTocLevels THEN _CONTINUE
            pcgSize = pcgTocSize
            ' a heading with letters that a standard font has not is in the font of its text
            c = pcgTocFont
            IF c <= 14 THEN IF pcWestern(pcgHdText(i)) = 0 THEN c = pcgHdFont(i)
            IF pcgHdLevel(i) = 1 AND pcgTocLevels > 1 THEN
                pcgFont = pcFaceOf(c, 1, syn): pcgSyn = syn
                IF pcgY > pcgMT + 0.01 THEN pcgY = pcgY + pcgSize * 0.35
            ELSE
                pcgFont = c: pcgSyn = 0
            END IF
            lh = pcLineH
            x = pcgML + (pcgHdLevel(i) - 1) * pcgSize * 1.6
            nw = pcWidthPt("000000")
            w = pcgTocW - pcgMR - x - nw
            IF w < pcgSize * 4 THEN w = pcgSize * 4
            pcWrap pcgHdText(i), w
            FOR k = 1 TO pcgLineN
                IF pcgY + lh > pcgTocH - pcgMB + 0.01 AND pcgY > pcgMT + 0.01 THEN
                    n = n + 1: pcgY = pcgMT
                    IF pass = 2 THEN pcgPage = pcgPage + 1: pcEmitReset
                END IF
                IF k = 1 THEN y0 = pcgY: p = pcgPage
                IF pass = 2 THEN
                    num = pcgLine(k)
                    pcDrawLine x, pcgY, 0, num, 0, -1
                    IF k = pcgLineN THEN
                        tw = pcWidthPt(num)
                        num = pcLabelOf(pcPlaceOf(pcgHdPage(i)))
                        nw = pcWidthPt(num): dw = pcWidthPt(". ")
                        pcDrawLine pcgTocW - pcgMR - nw, pcgY, 0, num, 0, -1
                        c = INT((pcgTocW - pcgMR - nw - x - tw) / dw) - 1
                        IF c > 2 THEN
                            pcgSyn = 0
                            num = pcReplace(SPACE$(c), " ", ". ")
                            pcDrawLine pcgTocW - pcgMR - nw - c * dw, pcgY, 0, num, 0, -1
                        END IF
                        IF p = pcgPage THEN tw = y0 ELSE tw = pcgY
                        pcAddLink pcN(x) + " " + pcN(pcPY(pcgY + lh)) + " " + pcN(pcgTocW - pcgMR) + " " + pcN(pcPY(tw)), "#" + CHR$(0) + MKL$(pcgHdPage(i)) + MKD$(pcgHdY(i))
                    END IF
                END IF
                pcgY = pcgY + lh
            NEXT
        NEXT
        IF pass = 1 THEN
            pcPageSlots first + n - 1
            FOR i = first TO first + n - 1
                pcgPW(i) = pcgTocW: pcgPH(i) = pcgTocH: pcgPC(i) = "": pcgPR(i) = 0
                IF pcgTocAfter THEN pcgPT(i) = pcgPT(pcgTocAfter): pcgPB(i) = pcgPB(pcgTocAfter) ELSE pcgPT(i) = 0: pcgPB(i) = ""
            NEXT
            REDIM pcgPos(first + n - 1) AS LONG
            FOR i = 1 TO pcgPages
                pcgPos(i) = i
                IF i > pcgTocAfter THEN pcgPos(i) = i + n
            NEXT
            FOR i = 1 TO n: pcgPos(first + i - 1) = pcgTocAfter + i: NEXT
        END IF
    NEXT
    pcgPages = first + n - 1
    pcgML = m(1): pcgMT = m(2): pcgMR = m(3): pcgMB = m(4): pcgLS = kl
    pcgFont = kf: pcgSize = ks: pcgTextCol = kc: pcgPage = kp: pcgX = kx: pcgY = ky: pcgAlpha = ka: pcgColN = kcol: pcgSyn = kb: pcgAlign = kal
END SUB

' Room for pages up to n.
SUB pcPageSlots (n AS LONG)
    REDIM _PRESERVE pcgPW(n) AS DOUBLE, pcgPH(n) AS DOUBLE, pcgPC(n) AS STRING, pcgPR(n) AS LONG, pcgPT(n) AS LONG, pcgPB(n) AS STRING
END SUB

'-------------------------------------------------------------------------------
' Text with marks in it: <b>bold</b>, colours, sizes and links in one paragraph
'-------------------------------------------------------------------------------

' Writes text from the cursor as PdfPrint does, with marks for parts of it: <b>bold</b>,
' <i>slanted</i>, <u>underlined</u>, <s>struck out</s>, <sup>above</sup>, <sub>below</sub>,
' <code>Courier</code>, <color=#rrggbb>...</color>, <size=14>...</size>, <font=name>...</font>,
' <mark=#ffff00>...</mark> (a colour behind it), <link=target>...</link> and <br>. &lt; &gt;
' &amp; are < > and &; PdfPlain writes any text that way.
SUB PdfRich (s AS STRING, OPTIONAL how AS STRING = "")
    DIM al AS LONG
    pcNeedPage
    IF LEN(how) THEN al = pcAlignOf(how) ELSE al = pcgAlign
    pcFlow s, -1, al
END SUB

' The same in a box that is w wide, with its top-left corner at (x, y). The cursor does not move.
SUB PdfRichBox (x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, s AS STRING)
    DIM k AS LONG, yp AS DOUBLE
    pcNeedPage
    pcRichRead s, -1
    pcRichBreak 1, w * pcgK
    yp = y * pcgK
    FOR k = 1 TO pcgRlN
        pcRichDraw k, x * pcgK, yp, w * pcgK, pcgAlign
        yp = yp + pcgRlH(k)
    NEXT
END SUB

' The height that text with marks takes when it is wrapped to width w.
FUNCTION PdfRichHeight# (w AS DOUBLE, s AS STRING)
    pcNeed
    pcRichRead s, -1
    pcRichBreak 1, w * pcgK
    PdfRichHeight# = pcRichH(1, pcgRlN) / pcgK
END FUNCTION

' Text with every character as it is, for PdfRich: < > and & are not marks in it.
FUNCTION PdfPlain$ (s AS STRING)
    PdfPlain$ = pcReplace(pcReplace(pcReplace(s, "&", "&amp;"), "<", "&lt;"), ">", "&gt;")
END FUNCTION

' "#rrggbb", "#rgb" or the name of a colour as a PDF colour.
FUNCTION pcColorOf$ (c AS STRING, who AS STRING)
    DIM s AS STRING, i AS LONG
    s = LCASE$(LTRIM$(RTRIM$(c)))
    SELECT CASE s
        CASE "black": s = "#000000"
        CASE "white": s = "#ffffff"
        CASE "gray", "grey": s = "#808080"
        CASE "red": s = "#d02020"
        CASE "green": s = "#1e8a3c"
        CASE "blue": s = "#1f5fd0"
        CASE "orange": s = "#e07818"
        CASE "yellow": s = "#ffe040"
    END SELECT
    IF LEN(s) = 4 THEN s = "#" + STRING$(2, MID$(s, 2, 1)) + STRING$(2, MID$(s, 3, 1)) + STRING$(2, MID$(s, 4, 1))
    IF LEN(s) <> 7 OR LEFT$(s, 1) <> "#" THEN pcFail who + ": not a colour: " + c + " (#rrggbb)"
    FOR i = 2 TO 7
        IF INSTR("0123456789abcdef", MID$(s, i, 1)) = 0 THEN pcFail who + ": not a colour: " + c + " (#rrggbb)"
    NEXT
    pcColorOf$ = pcCol(VAL("&H" + MID$(s, 2, 2)), VAL("&H" + MID$(s, 4, 2)), VAL("&H" + MID$(s, 6, 2)))
END FUNCTION

' Reads text into letters and the runs they are in (parts of one look), with their widths and
' the places where a line may break. marks 0: the text has no marks, it is one run.
SUB pcRichRead (sIn AS STRING, marks AS LONG)
    DIM s AS STRING
    DIM kf AS LONG, ks AS DOUBLE, ky AS LONG, n AS LONG, i AS LONG, r AS LONG, cum AS DOUBLE, sc AS DOUBLE, x AS DOUBLE, last AS LONG
    s = sIn
    IF INSTR(s, CHR$(13)) THEN s = pcReplace(s, CHR$(13), "")
    pcgRnN = 0: pcgRxPlain = ""
    pcRichRun pcgFont, pcgSyn, 0, pcgSize, pcgTextCol, "", 0, 0, ""
    IF marks = 0 THEN
        pcgRxPlain = s
    ELSE
        pcRichMarks s
    END IF
    ' the letters of every run, measured in its font
    kf = pcgFont: ks = pcgSize: ky = pcgSyn
    n = LEN(pcgRxPlain)
    IF n + 2 > UBOUND(pcgRxCp) THEN REDIM pcgRxCp(n + 200) AS LONG, pcgRxAt(n + 200) AS LONG, pcgRxCum(n + 200) AS DOUBLE, pcgRxRun(n + 200) AS LONG, pcgRxBrk(n + 200) AS LONG
    n = 0: cum = 0
    pcgRnAt(pcgRnN + 1) = LEN(pcgRxPlain)
    FOR r = 1 TO pcgRnN
        IF pcgRnAt(r + 1) > pcgRnAt(r) THEN
            pcgFont = pcgRnFont(r): pcgSize = pcgRnSize(r)
            x = pcShape(MID$(pcgRxPlain, pcgRnAt(r) + 1, pcgRnAt(r + 1) - pcgRnAt(r)))
            sc = pcgSize / pcgFUpm(pcgFont): last = n
            FOR i = 1 TO pcgCN
                n = n + 1
                pcgRxCp(n) = pcgCp(i): pcgRxAt(n) = pcgRnAt(r) + pcgCb(i): pcgRxRun(n) = r
                IF i = 1 THEN pcgRxCum(n) = cum ELSE pcgRxCum(n) = pcgRxCum(n - 1)
                IF pcgGId(i) >= 0 THEN
                    IF NOT (pcgGM(i) AND pcgGA(i) = 0) THEN pcgRxCum(n) = cum + (pcgGX(i) + pcgGA(i)) * sc
                END IF
            NEXT
            cum = cum + x * sc
        END IF
    NEXT
    pcgRxN = n: pcgRxAt(n + 1) = LEN(pcgRxPlain) + 1: pcgRxCum(0) = 0: pcgRxCp(n + 1) = 0
    ' where lines may break, from all the letters
    pcShapeSlots n + 2
    FOR i = 1 TO n: pcgCp(i) = pcgRxCp(i): NEXT
    pcgCp(0) = 0: pcgCp(n + 1) = 0: pcgCN = n
    pcBreaks
    FOR i = 2 TO n: pcgRxBrk(i) = pcgBrk(i): NEXT
    pcgFont = kf: pcgSize = ks: pcgSyn = ky
END SUB

' The marks in rich text s: makes pcgRxPlain and the runs after the first.
SUB pcRichMarks (s AS STRING)
    DIM p AS LONG, q AS LONG, e AS LONG, t AS STRING, v AS STRING, d AS LONG, shut AS LONG, c AS LONG, i AS LONG, r AS LONG
    DIM tg(0 TO 40) AS STRING, fa(0 TO 40) AS LONG, bf(0 TO 40) AS LONG, sz(0 TO 40) AS DOUBLE, cl(0 TO 40) AS STRING
    DIM lk(0 TO 40) AS STRING, dc(0 TO 40) AS LONG, rs(0 TO 40) AS DOUBLE, bk(0 TO 40) AS STRING
    bf(0) = pcgFont: sz(0) = pcgSize: cl(0) = pcgTextCol
    p = 1
    DO WHILE p <= LEN(s)
        q = p
        DO WHILE q <= LEN(s)
            c = ASC(s, q)
            IF c = 60 OR c = 38 THEN EXIT DO
            q = q + 1
        LOOP
        IF q > p THEN pcgRxPlain = pcgRxPlain + MID$(s, p, q - p)
        IF q > LEN(s) THEN EXIT DO
        p = q
        IF c = 38 THEN
            ' &lt; and its like; any other & is itself
            t = LCASE$(MID$(s, p, 6))
            IF LEFT$(t, 4) = "&lt;" THEN
                pcgRxPlain = pcgRxPlain + "<": p = p + 4
            ELSEIF LEFT$(t, 4) = "&gt;" THEN
                pcgRxPlain = pcgRxPlain + ">": p = p + 4
            ELSEIF LEFT$(t, 5) = "&amp;" THEN
                pcgRxPlain = pcgRxPlain + "&": p = p + 5
            ELSE
                pcgRxPlain = pcgRxPlain + "&": p = p + 1
            END IF
            _CONTINUE
        END IF
        ' a < that no letter or / follows is itself
        t = LCASE$(MID$(s, p + 1, 1))
        IF NOT ((t >= "a" AND t <= "z") OR t = "/") OR LEN(t) = 0 THEN pcgRxPlain = pcgRxPlain + "<": p = p + 1: _CONTINUE
        e = INSTR(p, s, ">")
        IF e = 0 THEN pcFail "PdfRich: no > after " + MID$(s, p, 20)
        t = MID$(s, p + 1, e - p - 1): p = e + 1
        v = "": i = INSTR(t, "=")
        IF i THEN v = MID$(t, i + 1): t = LEFT$(t, i - 1)
        IF LEN(v) > 1 AND LEFT$(v, 1) = CHR$(34) AND RIGHT$(v, 1) = CHR$(34) THEN v = MID$(v, 2, LEN(v) - 2)
        t = LCASE$(LTRIM$(RTRIM$(t)))
        IF t = "br" OR t = "br/" OR t = "br /" THEN pcgRxPlain = pcgRxPlain + CHR$(10): _CONTINUE
        shut = (LEFT$(t, 1) = "/")
        IF shut THEN
            t = LTRIM$(MID$(t, 2))
            IF d = 0 THEN pcFail "PdfRich: </" + t + "> ends nothing"
            IF tg(d) <> t THEN pcFail "PdfRich: </" + t + "> where </" + tg(d) + "> should be"
            d = d - 1
        ELSE
            IF d = 40 THEN pcFail "PdfRich: more than 40 marks inside each other"
            d = d + 1: tg(d) = t
            fa(d) = fa(d - 1): bf(d) = bf(d - 1): sz(d) = sz(d - 1): cl(d) = cl(d - 1): lk(d) = lk(d - 1): dc(d) = dc(d - 1): rs(d) = rs(d - 1): bk(d) = bk(d - 1)
            SELECT CASE t
                CASE "b": fa(d) = fa(d) OR 1
                CASE "i": fa(d) = fa(d) OR 2
                CASE "u": dc(d) = dc(d) OR 1
                CASE "s": dc(d) = dc(d) OR 2
                CASE "sup": rs(d) = rs(d) + sz(d) * 0.36: sz(d) = sz(d) * 0.65
                CASE "sub": rs(d) = rs(d) - sz(d) * 0.14: sz(d) = sz(d) * 0.65
                CASE "color": cl(d) = pcColorOf(v, "PdfRich")
                CASE "mark": IF LEN(v) = 0 THEN bk(d) = "1 0.95 0.45" ELSE bk(d) = pcColorOf(v, "PdfRich")
                CASE "size"
                    IF VAL(v) <= 0 THEN pcFail "PdfRich: not a size: " + v
                    sz(d) = VAL(v)
                CASE "font": bf(d) = pcFontOf(v, "PdfRich")
                CASE "link"
                    IF LEN(v) = 0 THEN pcFail "PdfRich: <link=...> needs an address or #name"
                    pcNoSheet "PdfRich: a link"
                    lk(d) = pcReplace(v, "&amp;", "&")
                CASE "code"
                    ' Courier has no letters but the Western European ones
                    e = INSTR(p, LCASE$(s), "</code>")
                    IF e = 0 THEN e = LEN(s) + 1
                    IF pcWestern(MID$(s, p, e - p)) THEN bf(d) = 9: sz(d) = sz(d) * 0.92
                CASE ELSE: pcFail "PdfRich: no such mark: <" + t + "> (PdfPlain writes < as it is)"
            END SELECT
        END IF
        i = pcFaceOf(bf(d), fa(d), r)
        pcRichRun i, r OR (pcgSyn AND (bf(d) = pcgFont)), LEN(pcgRxPlain), sz(d), cl(d), lk(d), dc(d), rs(d), bk(d)
    LOOP
    IF d THEN pcFail "PdfRich: <" + tg(d) + "> has no </" + tg(d) + ">"
END SUB

' Is all of text in Windows-1252, the letters of the standard fonts?
FUNCTION pcWestern& (s AS STRING)
    DIM i AS LONG, nx AS LONG
    pcWestern& = -1
    i = 1
    DO WHILE i <= LEN(s)
        IF ASC(s, i) < 128 THEN
            i = i + 1
        ELSE
            IF pcWinAnsi(pcUtf8(s, i, nx)) = 63 THEN pcWestern& = 0: EXIT FUNCTION
            i = nx
        END IF
    LOOP
END FUNCTION

' A run that starts after byte at of the text (in place of the last one when that is empty).
SUB pcRichRun (f AS LONG, syn AS LONG, at AS LONG, size AS DOUBLE, col AS STRING, target AS STRING, deco AS LONG, rise AS DOUBLE, back AS STRING)
    DIM n AS LONG
    n = pcgRnN + 1
    IF pcgRnN THEN IF pcgRnAt(pcgRnN) = at THEN n = pcgRnN
    IF n + 1 > UBOUND(pcgRnAt) THEN
        REDIM _PRESERVE pcgRnAt(n + 32) AS LONG, pcgRnFont(n + 32) AS LONG, pcgRnSize(n + 32) AS DOUBLE, pcgRnCol(n + 32) AS STRING, pcgRnSyn(n + 32) AS LONG
        REDIM _PRESERVE pcgRnLink(n + 32) AS STRING, pcgRnDeco(n + 32) AS LONG, pcgRnRise(n + 32) AS DOUBLE, pcgRnBack(n + 32) AS STRING
    END IF
    pcgRnN = n
    pcgRnAt(n) = at: pcgRnFont(n) = f: pcgRnSyn(n) = syn: pcgRnSize(n) = size: pcgRnCol(n) = col
    pcgRnLink(n) = target: pcgRnDeco(n) = deco: pcgRnRise(n) = rise: pcgRnBack(n) = back
END SUB

' Wraps the letters from number st on to lines of at most maxW points.
SUB pcRichBreak (st AS LONG, maxW AS DOUBLE)
    DIM s AS LONG, i AS LONG, n AS LONG, b1 AS LONG, b2 AS LONG, b3 AS LONG, cut AS LONG, over AS LONG, e AS LONG, pe AS LONG
    n = pcgRxN: pcgRlN = 0: s = st
    IF s > n THEN pcRichLine s, s - 1, -1: EXIT SUB
    DO WHILE s <= n
        pe = s
        DO WHILE pe <= n
            IF pcgRxCp(pe) = 10 THEN EXIT DO
            pe = pe + 1
        LOOP
        ' the paragraph s to pe - 1
        IF pe = s THEN pcRichLine s, s - 1, -1
        DO WHILE s < pe
            b1 = 0: b2 = 0: b3 = 0: over = 0
            FOR i = s TO pe - 1
                IF i > s THEN
                    SELECT CASE pcgRxBrk(i)
                        CASE 1: b1 = i
                        CASE 2: b2 = i
                        CASE 3: b3 = i
                    END SELECT
                END IF
                IF pcgRxCp(i) <> 32 AND i > s THEN IF pcgRxCum(i) - pcgRxCum(s - 1) > maxW + 0.001 THEN over = i: EXIT FOR
            NEXT
            IF over = 0 THEN
                cut = pe
            ELSE
                cut = b1
                IF cut = 0 THEN cut = b2
                IF cut = 0 THEN cut = b3
                IF cut = 0 THEN
                    cut = over
                    DO WHILE cut > s + 1 AND pcCpMark(pcgRxCp(cut)): cut = cut - 1: LOOP
                END IF
            END IF
            e = cut - 1
            DO WHILE e > s AND pcgRxCp(e) = 32: e = e - 1: LOOP
            pcRichLine s, e, (cut >= pe)
            s = cut
            DO WHILE s < pe AND pcgRxCp(s) = 32: s = s + 1: LOOP
        LOOP
        s = pe + 1
        ' a line end after the last letter begins an empty line
        IF pe = n THEN pcRichLine n + 1, n, -1
    LOOP
END SUB

' Adds the line of the letters s to e, with its height and where its baseline is.
SUB pcRichLine (s AS LONG, e AS LONG, last AS LONG)
    DIM n AS LONG, r AS LONG, r1 AS LONG, up AS DOUBLE, down AS DOUBLE, a AS DOUBLE, kf AS LONG, ks AS DOUBLE
    n = pcgRlN + 1
    IF n > UBOUND(pcgRlS) THEN REDIM _PRESERVE pcgRlS(n + 32) AS LONG, pcgRlE(n + 32) AS LONG, pcgRlH(n + 32) AS DOUBLE, pcgRlB(n + 32) AS DOUBLE, pcgRlLast(n + 32) AS LONG
    pcgRlN = n: pcgRlS(n) = s: pcgRlE(n) = e: pcgRlLast(n) = last
    kf = pcgFont: ks = pcgSize
    IF e >= s THEN
        r = pcgRxRun(s): r1 = pcgRxRun(e)
    ELSEIF s <= pcgRxN AND s >= 1 THEN
        r = pcgRxRun(s): r1 = r
    ELSE
        r = pcgRnN: r1 = r
    END IF
    up = -1E+9: down = -1E+9
    FOR r = r TO r1
        pcgFont = pcgRnFont(r): pcgSize = pcgRnSize(r)
        a = pcBaseOff + pcgRnRise(r)
        IF a > up THEN up = a
        a = pcLineH - pcBaseOff - pcgRnRise(r)
        IF a > down THEN down = a
    NEXT
    pcgRlB(n) = up: pcgRlH(n) = up + down
    pcgFont = kf: pcgSize = ks
END SUB

' The height of the lines a to b.
FUNCTION pcRichH# (a AS LONG, b AS LONG)
    DIM i AS LONG, h AS DOUBLE
    FOR i = a TO b: h = h + pcgRlH(i): NEXT
    pcRichH# = h
END FUNCTION

' Draws line k with its top at yTop between x and x + w, aligned as al says.
SUB pcRichDraw (k AS LONG, xIn AS DOUBLE, yTop AS DOUBLE, w AS DOUBLE, al AS LONG)
    DIM i AS LONG, j AS LONG, r AS LONG, s AS LONG, e AS LONG, x AS DOUBLE, lw AS DOUBLE, extra AS DOUBLE, exT AS DOUBLE
    DIM kf AS LONG, ks AS DOUBLE, kc AS STRING, ky AS LONG, x1 AS DOUBLE, yb AS DOUBLE, y AS DOUBLE, t AS DOUBLE, more AS DOUBLE, q AS LONG
    s = pcgRlS(k): e = pcgRlE(k)
    IF e < s THEN EXIT SUB
    lw = pcgRxCum(e) - pcgRxCum(s - 1)
    x = xIn
    IF al = 1 THEN x = x + (w - lw) / 2
    IF al = 2 THEN x = x + w - lw
    IF al >= 3 AND pcgRlLast(k) = 0 AND w > lw THEN
        pcShapeSlots e - s + 4
        FOR i = s TO e: pcgCp(i - s + 1) = pcgRxCp(i): NEXT
        pcgCN = e - s + 1: pcgCp(0) = 0: pcgCp(pcgCN + 1) = 0
        pcRichWords s, e
        pcSpread w - lw, al, extra, exT
    END IF
    kf = pcgFont: ks = pcgSize: kc = pcgTextCol: ky = pcgSyn
    yb = yTop + pcgRlB(k)
    i = s
    DO WHILE i <= e
        r = pcgRxRun(i): j = i
        DO WHILE j < e
            IF pcgRxRun(j + 1) <> r THEN EXIT DO
            j = j + 1
        LOOP
        ' the room that justifying adds in this piece and after it
        more = 0
        IF extra <> 0 OR exT <> 0 THEN
            FOR q = i TO j
                IF pcgRxCp(q) = 32 THEN more = more + extra
                IF exT <> 0 AND q < j THEN IF pcThaiGap(pcgRxCp(q), pcgRxCp(q + 1), pcgRxBrk(q + 1)) THEN more = more + exT
            NEXT
        END IF
        x1 = x + pcgRxCum(j) - pcgRxCum(i - 1) + more
        pcgFont = pcgRnFont(r): pcgSize = pcgRnSize(r): pcgTextCol = pcgRnCol(r): pcgSyn = pcgRnSyn(r)
        y = yb - pcgRnRise(r)
        IF LEN(pcgRnBack(r)) THEN
            pcSetFill pcgRnBack(r)
            pcOp pcN(x) + " " + pcN(pcPY(y + pcgSize * 0.25)) + " " + pcN(x1 - x) + " " + pcN(pcgSize * 1.15) + " re f"
        END IF
        t = pcShape(MID$(pcgRxPlain, pcgRxAt(i), pcgRxAt(j + 1) - pcgRxAt(i)))
        pcgExThai = exT
        IF exT <> 0 THEN pcRichWords i, j
        pcDrawGlyphs x, pcPY(y), extra
        pcgExThai = 0
        IF pcgRnDeco(r) THEN
            pcSetFill pcgTextCol
            IF pcgRnDeco(r) AND 1 THEN pcOp pcN(x) + " " + pcN(pcPY(y + pcgSize * 0.14)) + " " + pcN(x1 - x) + " " + pcN(pcgSize * 0.055) + " re f"
            IF pcgRnDeco(r) AND 2 THEN pcOp pcN(x) + " " + pcN(pcPY(y - pcgSize * 0.24)) + " " + pcN(x1 - x) + " " + pcN(pcgSize * 0.055) + " re f"
        END IF
        IF LEN(pcgRnLink(r)) THEN pcAddLink pcRectOf(x, pcPY(y + pcgSize * 0.25), x1, pcPY(y - pcgSize * 0.9)), pcgRnLink(r)
        IF exT <> 0 AND j < e THEN IF pcThaiGap(pcgRxCp(j), pcgRxCp(j + 1), pcgRxBrk(j + 1)) THEN x1 = x1 + exT
        x = x1: i = j + 1
    LOOP
    pcgFont = kf: pcgSize = ks: pcgTextCol = kc: pcgSyn = ky
END SUB

' Writes text from the cursor to the right margin, over columns and pages, and goes to the line
' after it: with what pcgFlMark, pcgFlBars and pcgFlBack say beside and behind it.
SUB pcFlow (s AS STRING, marks AS LONG, al AS LONG)
    DIM k AS LONG, w AS DOUBLE, at AS LONG, side AS DOUBLE, i AS LONG
    pcRichRead s, marks
    IF LEN(pcgFlBack) THEN side = pcgSize * 0.5
    w = pcPrintW
    pcRichBreak 1, w - 2 * side
    k = 1
    DO WHILE k <= pcgRlN
        DO WHILE pcgY + pcgRlH(k) > pcgPH(pcgPage) - pcgMB + 0.01 AND pcgY > pcgMT + 0.01
            pcBreakPage
        LOOP
        IF ABS(pcPrintW - w) > 0.01 THEN
            w = pcPrintW: at = pcgRlS(k)
            pcRichBreak at, w - 2 * side
            k = 1
        END IF
        IF LEN(pcgFlBack) THEN
            pcSetFill pcgFlBack
            pcOp pcN(pcgX) + " " + pcN(pcPY(pcgY + pcgRlH(k))) + " " + pcN(w) + " " + pcN(pcgRlH(k)) + " re f"
        END IF
        FOR i = 1 TO LEN(pcgFlBars) STEP 8
            pcSetFill "0.75 0.78 0.82"
            pcOp pcN(pcgX - CVD(MID$(pcgFlBars, i, 8))) + " " + pcN(pcPY(pcgY + pcgRlH(k))) + " 2 " + pcN(pcgRlH(k)) + " re f"
        NEXT
        IF LEN(pcgFlMark) THEN pcListMark pcgFlMark, pcgX, pcgY + pcgRlB(k): pcgFlMark = ""
        pcRichDraw k, pcgX + side, pcgY, w - 2 * side, al
        pcgY = pcgY + pcgRlH(k)
        k = k + 1
    LOOP
END SUB

' The room to add after every space (extra) and between Thai syllables (exT) of the letters in
' pcgCp to make their line slack points longer. al 3: at spaces only; 4: at Thai syllables too.
SUB pcSpread (slack AS DOUBLE, al AS LONG, extra AS DOUBLE, exT AS DOUBLE)
    DIM i AS LONG, sp AS LONG, th AS LONG
    extra = 0: exT = 0
    FOR i = 1 TO pcgCN
        IF pcgCp(i) = 32 THEN sp = sp + 1
        IF al = 4 AND i < pcgCN THEN IF pcThaiGap(pcgCp(i), pcgCp(i + 1), pcBreakAt(i + 1)) THEN th = th + 1
    NEXT
    ' a space takes four times what a syllable does
    IF sp * 4 + th = 0 THEN EXIT SUB
    IF th THEN exT = slack / (sp * 4 + th): extra = exT * 4 ELSE extra = slack / sp
END SUB

' Is there a place to widen between the letters a and b, where the text may break as brk says?
FUNCTION pcThaiGap& (a AS LONG, b AS LONG, brk AS LONG)
    pcThaiGap& = (brk = 1 AND a >= &HE01 AND a <= &HE5B AND b >= &HE01 AND b <= &HE5B)
END FUNCTION

'-------------------------------------------------------------------------------
' Lists
'-------------------------------------------------------------------------------

' Starts a list, or a list inside the one there is. style: "bullet" (the default), "dash", "1",
' "a", "A", "i", "I" (numbers, letters, Roman numbers), the Thai letter ko kai or the Thai
' digit one for Thai letters and digits, or any other text, which stands before every item as
' it is. start is the first number.
SUB PdfList (OPTIONAL style AS STRING = "bullet", OPTIONAL start AS LONG = 1)
    pcNeedPage
    IF pcgLiN = 9 THEN pcFail "PdfList: more than 9 lists inside each other"
    IF start < 1 THEN pcFail "PdfList: the first number is 1 or more"
    pcgLiN = pcgLiN + 1
    pcgLiStyle(pcgLiN) = style: pcgLiCount(pcgLiN) = start - 1: pcgLiX(pcgLiN) = pcgX
    pcgX = pcgX + pcgSize * 1.9
END SUB

' An item of the list: its mark and the text, wrapped beside it. how: "rich" for text with the
' marks of PdfRich.
SUB PdfItem (s AS STRING, OPTIONAL how AS STRING = "")
    pcNeedPage
    IF pcgLiN = 0 THEN pcFail "PdfItem: PdfList first"
    IF LEN(how) > 0 AND LCASE$(how) <> "rich" THEN pcFail "PdfItem: rich or nothing, not " + how
    pcListNext
    pcFlow s, LEN(how) > 0, pcgAlign
END SUB

' Makes the mark of the next item, for the next line that is written.
SUB pcListNext
    DIM st AS STRING
    pcgLiCount(pcgLiN) = pcgLiCount(pcgLiN) + 1
    st = pcgLiStyle(pcgLiN)
    SELECT CASE st
        CASE "bullet", "": pcgFlMark = CHR$(0) + CHR$(1 + (pcgLiN - 1) MOD 3)
        CASE "dash": pcgFlMark = CHR$(0) + CHR$(4)
        CASE "1", "a", "A", "i", "I", CHR$(224) + CHR$(184) + CHR$(129), CHR$(224) + CHR$(185) + CHR$(145)
            pcgFlMark = pcCount(pcgLiCount(pcgLiN), st) + "."
        CASE ELSE: pcgFlMark = st
    END SELECT
END SUB

' Draws the mark of an item before x, its text's left edge, on the baseline yb.
SUB pcListMark (m AS STRING, x AS DOUBLE, yb AS DOUBLE)
    DIM r AS DOUBLE, cx AS DOUBLE, kind AS LONG, ka AS DOUBLE, kl AS STRING, kw AS DOUBLE, kd AS STRING, kg AS LONG
    IF ASC(m, 1) > 0 THEN
        ka = pcShape(m) * pcgSize / pcgFUpm(pcgFont)
        pcDrawGlyphs x - pcgSize * 0.5 - ka, pcPY(yb), 0
        EXIT SUB
    END IF
    ' bullets are drawn, so that every font has them: a dot, a ring, a square, a dash
    kind = ASC(m, 2)
    r = pcgSize * 0.16: cx = x - pcgSize * 0.5 - r
    kl = pcgFillCol: kg = pcgGrad: pcgGrad = 0: pcgFillCol = pcgTextCol
    IF kind = 1 THEN PdfCircle cx / pcgK, (yb - pcgSize * 0.32) / pcgK, r / pcgK, "fill"
    IF kind = 2 THEN
        ka = pcgLW: kw = pcgLW: kd = pcgDash
        pcgFillCol = pcgLineCol: pcgLineCol = pcgTextCol: pcgLW = pcgSize * 0.06: pcgDash = ""
        PdfCircle cx / pcgK, (yb - pcgSize * 0.32) / pcgK, r * 0.9 / pcgK
        pcgLineCol = pcgFillCol: pcgLW = kw: pcgDash = kd
    END IF
    IF kind = 3 THEN PdfRect (cx - r * 0.85) / pcgK, (yb - pcgSize * 0.32 - r * 0.85) / pcgK, r * 1.7 / pcgK, r * 1.7 / pcgK, "fill"
    ' the boxes of a list of tasks, open and ticked
    IF kind >= 5 THEN
        r = pcgSize * 0.66: cx = x - pcgSize * 0.5 - r: ka = pcPY(yb) - pcgSize * 0.02
        pcOp "q " + pcgTextCol + " RG " + pcN(pcgSize * 0.06) + " w 1 J 1 j [] 0 d " + pcN(cx) + " " + pcN(ka) + " " + pcN(r) + " " + pcN(r) + " re S"
        IF kind = 6 THEN pcOp pcN(pcgSize * 0.1) + " w " + pcN(cx + r * 0.22) + " " + pcN(ka + r * 0.5) + " m " + pcN(cx + r * 0.43) + " " + pcN(ka + r * 0.26) + " l " + pcN(cx + r * 0.8) + " " + pcN(ka + r * 0.78) + " l S"
        pcOp "Q"
    END IF
    IF kind = 4 THEN PdfRect (x - pcgSize) / pcgK, (yb - pcgSize * 0.32) / pcgK, pcgSize * 0.5 / pcgK, pcgSize * 0.06 / pcgK, "fill"
    pcgFillCol = kl: pcgGrad = kg
END SUB

' Ends the list; the cursor goes back to where its marks began.
SUB PdfListEnd
    pcNeed
    IF pcgLiN = 0 THEN pcFail "PdfListEnd: PdfList first"
    pcgX = pcgLiX(pcgLiN): pcgLiN = pcgLiN - 1
END SUB

'-------------------------------------------------------------------------------
' Cells of tables with a look of their own, over more columns or rows; foot and sums
'-------------------------------------------------------------------------------

' What a table begins with here.
SUB pcTableMore
    DIM i AS LONG, k AS LONG
    pcgGHn = 0: pcgGHr = 0: pcgGN = 0: pcgGR = 0: pcgGCol = 0: pcgGKind = 0
    FOR i = 1 TO 64
        pcgGBusy(i) = 0: pcgTbDec(i) = 0: pcgTbComma(i) = 0
        FOR k = 1 TO 3: pcgTbSum(i, k) = 0: NEXT
    NEXT
    pcgTbFoot = "": pcgTbHere = 0
END SUB

' Adds a cell to the row being made, which PdfRowEnd writes: over cols columns and rows rows
' (the cells of the rows after it go beside it). style: words separated by ";": bold, italic,
' left, center, right, justify, thai, top, middle, bottom, rich (the marks of PdfRich),
' color=#rrggbb, fill=#rrggbb, size=9, font=name, border=none, all or sides such as
' border=top+bottom.
SUB PdfCell (s AS STRING, OPTIONAL cols AS LONG = 1, OPTIONAL rows AS LONG = 1, OPTIONAL style AS STRING = "")
    pcNeedPage
    IF NOT pcgTbOn THEN pcFail "PdfCell: PdfTable first"
    pcCellAdd s, cols, rows, style, "PdfCell"
END SUB

SUB pcCellAdd (s AS STRING, cols AS LONG, rows AS LONG, style AS STRING, who AS STRING)
    DIM n AS LONG, c AS LONG, i AS LONG
    IF cols < 1 OR rows < 1 THEN pcFail who + ": a cell is 1 column and 1 row or more"
    ' the next column that no cell above reaches into
    c = pcgGCol + 1
    DO WHILE c <= pcgTbN
        IF pcgGBusy(c) = 0 THEN EXIT DO
        c = c + 1
    LOOP
    IF c + cols - 1 > pcgTbN THEN pcFail who + ": the row has more cells than the table's" + STR$(pcgTbN) + " columns"
    FOR i = c TO c + cols - 1
        IF pcgGBusy(i) THEN pcFail who + ": the cell goes over one from the row above"
    NEXT
    n = pcgGN + 1
    IF n > UBOUND(pcgCTxt) THEN
        REDIM _PRESERVE pcgCTxt(n + 32) AS STRING, pcgCRow(n + 32) AS LONG, pcgCCol(n + 32) AS LONG, pcgCCols(n + 32) AS LONG, pcgCRows(n + 32) AS LONG
        REDIM _PRESERVE pcgCFont(n + 32) AS LONG, pcgCSize(n + 32) AS DOUBLE, pcgCInk(n + 32) AS STRING, pcgCFill(n + 32) AS STRING, pcgCAl(n + 32) AS LONG
        REDIM _PRESERVE pcgCVal(n + 32) AS LONG, pcgCRich(n + 32) AS LONG, pcgCSyn(n + 32) AS LONG, pcgCEdge(n + 32) AS LONG, pcgCDone(n + 32) AS LONG
    END IF
    pcgGN = n: pcgGCol = c + cols - 1
    pcgCTxt(n) = s: pcgCRow(n) = pcgGR + 1: pcgCCol(n) = c: pcgCCols(n) = cols: pcgCRows(n) = rows
    FOR i = c TO c + cols - 1: pcgGBusy(i) = rows: NEXT
    pcCellStyle n, style, who
END SUB

SUB pcCellStyle (n AS LONG, style AS STRING, who AS STRING)
    REDIM parts(0) AS STRING
    DIM k AS LONG, i AS LONG, w AS STRING, v AS STRING, face AS LONG, p AS LONG
    pcgCFont(n) = pcgFont: pcgCSize(n) = pcgSize: pcgCInk(n) = pcgTextCol: pcgCFill(n) = "": pcgCAl(n) = pcgTbA(pcgCCol(n))
    pcgCVal(n) = 0: pcgCRich(n) = 0: pcgCSyn(n) = 0: pcgCEdge(n) = -1: pcgCDone(n) = 0
    k = pcSplit(style, ";", parts())
    FOR i = 1 TO k
        w = LTRIM$(RTRIM$(parts(i))): v = "": p = INSTR(w, "=")
        IF p THEN v = LTRIM$(MID$(w, p + 1)): w = RTRIM$(LEFT$(w, p - 1))
        SELECT CASE LCASE$(w)
            CASE ""
            CASE "bold": face = face OR 1
            CASE "italic": face = face OR 2
            CASE "left", "center", "right", "justify", "thai": pcgCAl(n) = pcAlignOf(w)
            CASE "top": pcgCVal(n) = 0
            CASE "middle": pcgCVal(n) = 1
            CASE "bottom": pcgCVal(n) = 2
            CASE "rich": pcgCRich(n) = -1
            CASE "color": pcgCInk(n) = pcColorOf(v, who)
            CASE "fill": IF LCASE$(v) = "header" THEN pcgCFill(n) = pcgTbHFill ELSE pcgCFill(n) = pcColorOf(v, who)
            CASE "size"
                IF VAL(v) <= 0 THEN pcFail who + ": not a size: " + v
                pcgCSize(n) = VAL(v)
            CASE "font": pcgCFont(n) = pcFontOf(v, who)
            CASE "border"
                v = "+" + LCASE$(v) + "+": pcgCEdge(n) = 0
                IF INSTR(v, "+all+") THEN pcgCEdge(n) = 15
                IF INSTR(v, "+top+") THEN pcgCEdge(n) = pcgCEdge(n) OR 1
                IF INSTR(v, "+bottom+") THEN pcgCEdge(n) = pcgCEdge(n) OR 2
                IF INSTR(v, "+left+") THEN pcgCEdge(n) = pcgCEdge(n) OR 4
                IF INSTR(v, "+right+") THEN pcgCEdge(n) = pcgCEdge(n) OR 8
                IF pcgCEdge(n) = 0 AND v <> "+none+" THEN pcFail who + ": border=none, all, top, bottom, left or right"
            CASE ELSE: pcFail who + ": not a style: " + parts(i)
        END SELECT
    NEXT
    IF face THEN pcgCFont(n) = pcFaceOf(pcgCFont(n), face, p): pcgCSyn(n) = p
END SUB

' Writes the row made with PdfCell. kind "header" makes it a header row, which comes back at
' the top of every page. Rows that a cell joins stay together on one page.
SUB PdfRowEnd (OPTIONAL kind AS STRING = "")
    DIM hdr AS LONG
    pcNeedPage
    IF NOT pcgTbOn THEN pcFail "PdfRowEnd: PdfTable first"
    SELECT CASE LCASE$(LTRIM$(RTRIM$(kind)))
        CASE "": hdr = 0
        CASE "header": hdr = -1
        CASE ELSE: pcFail "PdfRowEnd: header or nothing, not " + kind
    END SELECT
    IF hdr AND pcgTbRow > 0 THEN pcFail "PdfRowEnd: the header comes before the rows"
    pcRowClose hdr
END SUB

SUB pcRowClose (hdr AS LONG)
    DIM c AS LONG, busy AS LONG
    ' the columns that got no cell are empty ones
    c = 1
    DO WHILE pcgGCol < pcgTbN
        busy = 0
        FOR c = pcgGCol + 1 TO pcgTbN
            IF pcgGBusy(c) = 0 THEN busy = c: EXIT FOR
        NEXT
        IF busy = 0 THEN EXIT DO
        pcCellAdd "", 1, 1, "", "PdfRowEnd"
    LOOP
    IF pcgGR = 0 THEN pcgGKind = hdr
    pcgGR = pcgGR + 1: pcgGCol = 0: busy = 0
    FOR c = 1 TO pcgTbN
        IF pcgGBusy(c) THEN pcgGBusy(c) = pcgGBusy(c) - 1
        IF pcgGBusy(c) THEN busy = -1
    NEXT
    ' a cell reaches into the next row: wait for it
    IF busy THEN EXIT SUB
    c = pcgGR
    IF pcgGKind THEN
        pcGroupOut pcgGHn + 1, pcgGN, c, -1
        ' these rows are part of the header from here on
        FOR busy = pcgGHn + 1 TO pcgGN: pcgCRow(busy) = pcgCRow(busy) + pcgGHr: NEXT
        pcgGHn = pcgGN: pcgGHr = pcgGHr + c
    ELSE
        pcGroupOut pcgGHn + 1, pcgGN, c, 0
        pcgGN = pcgGHn
    END IF
    pcgGR = 0
END SUB

' The heights of nr rows made of the cells a to b, in pcgGh(1 TO nr); together.
FUNCTION pcGroupLay# (a AS LONG, b AS LONG, nr AS LONG)
    DIM i AS LONG, r AS LONG, h AS DOUBLE, sum AS DOUBLE, pass AS LONG
    REDIM pcgGh(nr) AS DOUBLE
    FOR pass = 1 TO 2
        FOR i = a TO b
            IF (pcgCRows(i) = 1) = (pass = 1) THEN
                pcCellLay i
                h = pcRichH(1, pcgRlN) + 2 * pcgTbPad
                sum = 0
                FOR r = pcgCRow(i) TO pcgCRow(i) + pcgCRows(i) - 1: sum = sum + pcgGh(r): NEXT
                IF h > sum THEN r = pcgCRow(i) + pcgCRows(i) - 1: pcgGh(r) = pcgGh(r) + h - sum
            END IF
        NEXT
    NEXT
    sum = 0
    FOR r = 1 TO nr
        IF pcgGh(r) <= 0 THEN pcgGh(r) = pcLineH + 2 * pcgTbPad
        sum = sum + pcgGh(r)
    NEXT
    pcGroupLay# = sum
END FUNCTION

' Wraps the text of cell i.
SUB pcCellLay (i AS LONG)
    DIM kf AS LONG, ks AS DOUBLE, kc AS STRING, ky AS LONG
    kf = pcgFont: ks = pcgSize: kc = pcgTextCol: ky = pcgSyn
    pcgFont = pcgCFont(i): pcgSize = pcgCSize(i): pcgTextCol = pcgCInk(i): pcgSyn = pcgCSyn(i)
    pcRichRead pcgCTxt(i), pcgCRich(i)
    pcRichBreak 1, pcColsW(pcgCCol(i), pcgCCols(i)) - 2 * pcgTbPad
    pcgFont = kf: pcgSize = ks: pcgTextCol = kc: pcgSyn = ky
END SUB

' The width of n columns from column c on.
FUNCTION pcColsW# (c AS LONG, n AS LONG)
    DIM i AS LONG, w AS DOUBLE
    FOR i = c TO c + n - 1: w = w + pcgTbW(i): NEXT
    pcColsW# = w
END FUNCTION

' Writes rows (cells a to b, nr rows) at the cursor, or on the next page when they do not fit.
' kind: -1 the header, 0 rows, 1 the foot, which has its room, 2 a subtotal.
SUB pcGroupOut (a AS LONG, b AS LONG, nr AS LONG, kind AS LONG)
    DIM h AS DOUBLE, room AS DOUBLE, i AS LONG, r AS LONG, more AS LONG, use AS DOUBLE, y0 AS DOUBLE
    h = pcGroupLay(a, b, nr)
    DO
        room = pcBottom(kind) - pcgY
        IF h <= room OR kind = 1 THEN EXIT DO
        IF kind = -1 THEN
            IF pcgY <= pcgMT + 0.01 THEN EXIT DO
            pcBreakPage: pcgX = pcgTbX
        ELSE
            IF pcgY <= pcgMT + pcgTbHH + 0.01 THEN EXIT DO
            pcTableBreak 0
            h = pcGroupLay(a, b, nr)
        END IF
    LOOP
    IF h > room AND kind = 0 THEN
        IF nr > 1 THEN pcFail "PdfRowEnd: the rows that a cell joins are higher than a page"
        ' one row over more than one page: each piece has the lines there is room for
        DO
            room = pcBottom(0) - pcgY - 2 * pcgTbPad
            y0 = pcgY: more = 0: h = 0
            FOR i = a TO b
                pcCellLay i
                use = 0: r = pcgCDone(i)
                DO WHILE r < pcgRlN
                    IF use + pcgRlH(r + 1) > room + 0.01 AND use > 0 THEN EXIT DO
                    use = use + pcgRlH(r + 1): r = r + 1
                LOOP
                IF r < pcgRlN THEN more = -1
                IF use > h THEN h = use
            NEXT
            REDIM pcgGh(1) AS DOUBLE
            pcgGh(1) = h + 2 * pcgTbPad
            pcGroupDraw a, b, y0, -1
            pcgY = y0 + pcgGh(1)
            IF more THEN pcTableBreak -1
        LOOP WHILE more
        pcgTbRow = pcgTbRow + 1: pcgTbHere = pcgTbHere + 1
        pcGroupSums a, b
        EXIT SUB
    END IF
    y0 = pcgY
    IF kind = -1 THEN pcHeaderAt
    pcGroupDraw a, b, y0, 0
    pcgY = y0 + h
    IF kind = -1 THEN
        pcgTbHH = pcgTbHH + h: pcgTbHBot = pcgY: pcgTbHEnd = pcLen(pcgPC(pcgPage))
    ELSEIF kind = 0 THEN
        pcgTbRow = pcgTbRow + nr: pcgTbHere = pcgTbHere + nr
        pcGroupSums a, b
    ELSEIF kind = 2 THEN
        pcgTbHere = pcgTbHere + 1
    END IF
END SUB

SUB pcGroupSums (a AS LONG, b AS LONG)
    DIM i AS LONG
    FOR i = a TO b: pcSumAdd pcgCCol(i), pcgCTxt(i): NEXT
END SUB

' Notes where the header on this page begins, unless a header row is just above.
SUB pcHeaderAt
    IF pcgTbHPage = pcgPage AND pcgTbHBot = pcgY AND pcgTbHEnd = pcLen(pcgPC(pcgPage)) AND pcgTbHH > 0 THEN EXIT SUB
    pcgTbHPage = pcgPage: pcgTbHTop = pcgY: pcgTbHAt = pcLen(pcgPC(pcgPage)): pcgTbHH = 0
END SUB

' Draws the rows with their top at y0. split: the lines that were not written yet, as many as fit.
SUB pcGroupDraw (a AS LONG, b AS LONG, y0 AS DOUBLE, split AS LONG)
    DIM i AS LONG, r AS LONG, x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, fill AS STRING, edge AS LONG, k AS LONG, first AS LONG
    DIM used AS DOUBLE, ty AS DOUBLE, pass AS LONG
    FOR pass = 1 TO 2
        FOR i = a TO b
            x = pcgTbX + pcColsW(1, pcgCCol(i) - 1): w = pcColsW(pcgCCol(i), pcgCCols(i))
            y = y0: h = 0
            FOR r = 1 TO pcgCRow(i) + pcgCRows(i) - 1
                IF r < pcgCRow(i) THEN y = y + pcgGh(r) ELSE h = h + pcgGh(r)
            NEXT
            IF pass = 1 THEN
                fill = pcgCFill(i)
                IF LEN(fill) = 0 THEN
                    IF pcgGKind THEN
                        fill = pcgTbHFill
                    ELSEIF LEN(pcgTbStripe) > 0 AND (pcgTbRow + pcgCRow(i) - 1) MOD 2 = 1 THEN
                        fill = pcgTbStripe
                    END IF
                END IF
                IF LEN(fill) THEN pcSetFill fill: pcOp pcN(x) + " " + pcN(pcPY(y + h)) + " " + pcN(w) + " " + pcN(h) + " re f"
            ELSE
                pcCellLay i
                first = 1
                IF split THEN first = pcgCDone(i) + 1
                used = 0: k = first
                DO WHILE k <= pcgRlN
                    IF split <> 0 AND used + pcgRlH(k) > h - 2 * pcgTbPad + 0.01 THEN EXIT DO
                    used = used + pcgRlH(k): k = k + 1
                LOOP
                ty = y + pcgTbPad
                IF pcgCVal(i) = 1 THEN ty = y + (h - used) / 2
                IF pcgCVal(i) = 2 THEN ty = y + h - pcgTbPad - used
                FOR r = first TO k - 1
                    pcRichDraw r, x + pcgTbPad, ty, w - 2 * pcgTbPad, pcgCAl(i)
                    ty = ty + pcgRlH(r)
                NEXT
                IF split THEN pcgCDone(i) = k - 1
                edge = pcgCEdge(i)
                IF edge = -1 THEN
                    IF pcgTbBorder = 1 THEN edge = 15 ELSE IF pcgTbBorder = 2 THEN edge = 3 ELSE edge = 0
                END IF
                IF edge THEN
                    pcSetStroke
                    IF edge = 15 THEN
                        pcOp pcN(x) + " " + pcN(pcPY(y + h)) + " " + pcN(w) + " " + pcN(h) + " re S"
                    ELSE
                        IF edge AND 1 THEN pcOp pcN(x) + " " + pcN(pcPY(y)) + " m " + pcN(x + w) + " " + pcN(pcPY(y)) + " l S"
                        IF edge AND 2 THEN pcOp pcN(x) + " " + pcN(pcPY(y + h)) + " m " + pcN(x + w) + " " + pcN(pcPY(y + h)) + " l S"
                        IF edge AND 4 THEN pcOp pcN(x) + " " + pcN(pcPY(y)) + " m " + pcN(x) + " " + pcN(pcPY(y + h)) + " l S"
                        IF edge AND 8 THEN pcOp pcN(x + w) + " " + pcN(pcPY(y)) + " m " + pcN(x + w) + " " + pcN(pcPY(y + h)) + " l S"
                    END IF
                END IF
            END IF
        NEXT
    NEXT
END SUB

' How far down the rows of the table go: to the bottom margin, less the room of the foot.
FUNCTION pcBottom# (kind AS LONG)
    DIM h AS DOUBLE
    h = pcgPH(pcgPage) - pcgMB + 0.01
    IF (kind = 0 OR kind = 2) AND LEN(pcgTbFoot) > 0 THEN h = h - pcFootH
    pcBottom# = h
END FUNCTION

' Leaves this page in the middle of a table: the foot, the next page, the header. split: a row
' is divided here.
SUB pcTableBreak (split AS LONG)
    IF pcgTbHere = 0 AND split = 0 THEN
        pcTakeHeader
    ELSEIF LEN(pcgTbFoot) THEN
        pcFootDraw
    END IF
    pcgX = pcgTbX
    pcBreakPage
    pcgX = pcgTbX: pcgTbHere = 0
    pcPageSums
    pcHeaderAgain
END SUB

SUB pcPageSums
    DIM i AS LONG
    FOR i = 1 TO 64: pcgTbSum(i, 2) = 0: NEXT
END SUB

' Writes the header rows again.
SUB pcHeaderAgain
    DIM k AS LONG, h AS DOUBLE
    IF LEN(pcgTbHead) THEN pcTableRow pcgTbHead, -1
    IF pcgGHn THEN
        ' (as the header, whatever is being made)
        k = pcgGKind: pcgGKind = -1
        h = pcGroupLay(1, pcgGHn, pcgGHr)
        pcHeaderAt
        pcGroupDraw 1, pcgGHn, pcgY, 0
        pcgY = pcgY + h: pcgTbHH = pcgTbHH + h: pcgTbHBot = pcgY: pcgTbHEnd = pcLen(pcgPC(pcgPage))
        pcgGKind = k
    END IF
END SUB

' The foot of the table: a row at the bottom of every page of it and at its end. In it (and in
' PdfTableSubtotal) {total} is the sum of the numbers of its column so far, {pagesum} of those on this page
' and {sum} of those since the last subtotal. style: as for PdfCell. Call it before the rows.
SUB PdfTableFoot (cells AS STRING, OPTIONAL style AS STRING = "fill=header")
    pcNeedPage
    IF NOT pcgTbOn THEN pcFail "PdfTableFoot: PdfTable first"
    pcgTbFoot = cells: pcgTbFStyle = style: pcgTbFFont = pcgFont: pcgTbFSize = pcgSize: pcgTbFCol = pcgTextCol
END SUB

' A row with the sums of the columns since the last one: PdfTableSubtotal "North||{sum}".
SUB PdfTableSubtotal (cells AS STRING, OPTIONAL style AS STRING = "fill=header")
    DIM i AS LONG, n AS LONG
    pcNeedPage
    IF NOT pcgTbOn THEN pcFail "PdfTableSubtotal: PdfTable first"
    IF pcgGR > 0 OR pcgGCol > 0 THEN pcFail "PdfTableSubtotal: end the row first (PdfRowEnd)"
    n = pcgGN: i = pcgGKind: pcgGKind = 0
    pcSumCells cells, style, "PdfTableSubtotal"
    pcGroupOut n + 1, pcgGN, 1, 2
    pcgGN = n: pcgGKind = i
    FOR i = 1 TO 64: pcgTbSum(i, 1) = 0: NEXT
END SUB

' Makes the cells of a row with sums, after the cells there are.
SUB pcSumCells (cells AS STRING, style AS STRING, who AS STRING)
    REDIM parts(0) AS STRING
    DIM n AS LONG, i AS LONG, r AS LONG, s AS STRING, busy(1 TO 64) AS LONG, c AS LONG
    n = pcSplit(cells, "|", parts())
    r = pcgGR: c = pcgGCol: pcgGR = 0: pcgGCol = 0
    FOR i = 1 TO 64: busy(i) = pcgGBusy(i): pcgGBusy(i) = 0: NEXT
    FOR i = 1 TO pcgTbN
        s = ""
        IF i <= n THEN s = parts(i)
        IF INSTR(s, "{") THEN
            s = pcReplace(s, "{sum}", pcSumText(i, 1))
            s = pcReplace(s, "{pagesum}", pcSumText(i, 2))
            s = pcReplace(s, "{total}", pcSumText(i, 3))
        END IF
        pcCellAdd s, 1, 1, style, who
    NEXT
    FOR i = 1 TO 64: pcgGBusy(i) = busy(i): NEXT
    pcgGR = r: pcgGCol = c
END SUB

FUNCTION pcFootH#
    DIM n AS LONG
    n = pcFootCells
    pcFootH# = pcGroupLayKeep(n + 1, pcgGN)
    pcgGN = n
END FUNCTION

' The height of the row made of cells a to b; the heights in pcgGh stay as they are.
FUNCTION pcGroupLayKeep# (a AS LONG, b AS LONG)
    DIM n AS LONG, i AS LONG
    n = UBOUND(pcgGh)
    REDIM keep(n) AS DOUBLE
    FOR i = 0 TO n: keep(i) = pcgGh(i): NEXT
    pcGroupLayKeep# = pcGroupLay(a, b, 1)
    REDIM pcgGh(n) AS DOUBLE
    FOR i = 0 TO n: pcgGh(i) = keep(i): NEXT
END FUNCTION

' Makes the cells of the foot after the others; how many there were.
FUNCTION pcFootCells&
    DIM kf AS LONG, ks AS DOUBLE, kc AS STRING
    kf = pcgFont: ks = pcgSize: kc = pcgTextCol
    pcFootCells& = pcgGN
    pcgFont = pcgTbFFont: pcgSize = pcgTbFSize: pcgTextCol = pcgTbFCol
    pcSumCells pcgTbFoot, pcgTbFStyle, "PdfTableFoot"
    pcgFont = kf: pcgSize = ks: pcgTextCol = kc
END FUNCTION

SUB pcFootDraw
    DIM n AS LONG, k AS LONG, i AS LONG, m AS LONG, st AS STRING
    m = UBOUND(pcgGh)
    REDIM keep(m) AS DOUBLE
    FOR i = 0 TO m: keep(i) = pcgGh(i): NEXT
    k = pcgGKind: pcgGKind = 0: st = pcgTbStripe: pcgTbStripe = ""
    n = pcFootCells
    pcGroupOut n + 1, pcgGN, 1, 1
    pcgGN = n: pcgGKind = k: pcgTbStripe = st
    REDIM pcgGh(m) AS DOUBLE
    FOR i = 0 TO m: pcgGh(i) = keep(i): NEXT
END SUB

' Adds the number in a cell to the sums of column c; text that is not a number adds nothing.
SUB pcSumAdd (c AS LONG, s AS STRING)
    DIM t AS STRING, i AS LONG, a AS LONG, dot AS LONG, digits AS LONG, comma AS LONG, r AS STRING
    t = LTRIM$(RTRIM$(s))
    IF LEN(t) = 0 OR LEN(t) > 30 THEN EXIT SUB
    FOR i = 1 TO LEN(t)
        a = ASC(t, i)
        SELECT CASE a
            CASE 48 TO 57: digits = digits + 1: r = r + CHR$(a)
            CASE 45, 43: IF i > 1 THEN EXIT SUB ELSE r = r + CHR$(a)
            CASE 44: comma = -1: IF dot > 0 OR digits = 0 THEN EXIT SUB
            CASE 46: IF dot THEN EXIT SUB ELSE dot = i: r = r + "."
            CASE ELSE: EXIT SUB
        END SELECT
    NEXT
    IF digits = 0 THEN EXIT SUB
    IF dot THEN IF LEN(t) - dot > pcgTbDec(c) THEN pcgTbDec(c) = LEN(t) - dot
    IF comma THEN pcgTbComma(c) = -1
    FOR i = 1 TO 3: pcgTbSum(c, i) = pcgTbSum(c, i) + VAL(r): NEXT
END SUB

' A sum with the decimals and the commas that the numbers of its column have.
FUNCTION pcSumText$ (c AS LONG, k AS LONG)
    pcSumText$ = pcNumber(pcgTbSum(c, k), pcgTbDec(c), pcgTbComma(c))
END FUNCTION

' A number with dec decimals (6 at most) and, when comma is not 0, commas between thousands.
FUNCTION pcNumber$ (v AS DOUBLE, decIn AS LONG, comma AS LONG)
    DIM d AS LONG, a AS DOUBLE, m AS DOUBLE, s AS STRING, f AS STRING, w AS STRING, i AS LONG, ip AS DOUBLE
    d = decIn
    IF d > 6 THEN d = 6
    m = 10 ^ d
    IF ABS(v) * m > 9E+15 THEN pcNumber$ = LTRIM$(STR$(v)): EXIT FUNCTION
    a = INT(ABS(v) * m + 0.5)
    ip = INT(a / m)
    s = pcI(ip)
    IF d THEN f = "." + RIGHT$("000000" + pcI(a - ip * m), d)
    IF comma THEN
        FOR i = LEN(s) TO 1 STEP -1
            w = MID$(s, i, 1) + w
            IF (LEN(s) - i) MOD 3 = 2 AND i > 1 THEN w = "," + w
        NEXT
        s = w
    END IF
    IF v < 0 AND a > 0 THEN s = "-" + s
    pcNumber$ = s + f
END FUNCTION

'-------------------------------------------------------------------------------
' Language and metadata
'-------------------------------------------------------------------------------

' The language of the document ("th-TH", "en"), for programs that read it aloud or search it.
SUB PdfLanguage (code AS STRING)
    DIM i AS LONG, c AS LONG
    pcNeed
    FOR i = 1 TO LEN(code)
        c = ASC(code, i)
        IF NOT ((c >= 48 AND c <= 57) OR (c >= 65 AND c <= 90) OR (c >= 97 AND c <= 122) OR (c = 45 AND i > 1)) THEN pcFail "PdfLanguage: not a language: " + code
    NEXT
    pcgLang = code
END SUB

' -1 writes the title, the author and the rest as XMP metadata too, which is what archives and
' programs that sort documents read.
SUB PdfMetadata (onOff AS LONG)
    pcNeed: pcgXmp = onOff
END SUB

FUNCTION pcXml$ (s AS STRING)
    DIM i AS LONG, r AS STRING, nx AS LONG, cp AS LONG, c AS LONG
    i = 1
    DO WHILE i <= LEN(s)
        c = ASC(s, i): cp = pcUtf8(s, i, nx)
        SELECT CASE cp
            CASE 38: r = r + "&amp;"
            CASE 60: r = r + "&lt;"
            CASE 62: r = r + "&gt;"
            CASE 34: r = r + "&quot;"
            CASE 0 TO 8, 11, 12, 14 TO 31, &HD800& TO &HDFFF&, &HFFFE&, &HFFFF&
            CASE IS > &H10FFFF&
            CASE ELSE
                IF nx = i + 1 AND c >= 128 THEN r = r + pcUtf8Of(cp) ELSE r = r + MID$(s, i, nx - i)
        END SELECT
        i = nx
    LOOP
    pcXml$ = r
END FUNCTION

' The XMP packet; dt is the date as yyyymmddhhmmss.
FUNCTION pcXmpData$ (dt AS STRING)
    DIM s AS STRING, d AS STRING, nl AS STRING
    nl = CHR$(10)
    d = LEFT$(dt, 4) + "-" + MID$(dt, 5, 2) + "-" + MID$(dt, 7, 2) + "T" + MID$(dt, 9, 2) + ":" + MID$(dt, 11, 2) + ":" + MID$(dt, 13, 2)
    s = "<?xpacket begin=" + CHR$(34) + CHR$(239) + CHR$(187) + CHR$(191) + CHR$(34) + " id=" + CHR$(34) + "W5M0MpCehiHzreSzNTczkc9d" + CHR$(34) + "?>" + nl
    s = s + "<x:xmpmeta xmlns:x='adobe:ns:meta/'>" + nl + "<rdf:RDF xmlns:rdf='http://www.w3.org/1999/02/22-rdf-syntax-ns#'>" + nl
    s = s + "<rdf:Description rdf:about='' xmlns:dc='http://purl.org/dc/elements/1.1/' xmlns:xmp='http://ns.adobe.com/xap/1.0/' xmlns:pdf='http://ns.adobe.com/pdf/1.3/'>" + nl
    s = s + "<dc:format>application/pdf</dc:format>" + nl
    IF LEN(pcgInfo(1)) THEN s = s + "<dc:title><rdf:Alt><rdf:li xml:lang='x-default'>" + pcXml(pcgInfo(1)) + "</rdf:li></rdf:Alt></dc:title>" + nl
    IF LEN(pcgInfo(2)) THEN s = s + "<dc:creator><rdf:Seq><rdf:li>" + pcXml(pcgInfo(2)) + "</rdf:li></rdf:Seq></dc:creator>" + nl
    IF LEN(pcgInfo(3)) THEN s = s + "<dc:description><rdf:Alt><rdf:li xml:lang='x-default'>" + pcXml(pcgInfo(3)) + "</rdf:li></rdf:Alt></dc:description>" + nl
    IF LEN(pcgLang) THEN s = s + "<dc:language><rdf:Bag><rdf:li>" + pcgLang + "</rdf:li></rdf:Bag></dc:language>" + nl
    IF LEN(pcgInfo(4)) THEN s = s + "<pdf:Keywords>" + pcXml(pcgInfo(4)) + "</pdf:Keywords>" + nl
    s = s + "<pdf:Producer>pagecraft " + pcVersion + "</pdf:Producer>" + nl
    IF LEN(pcgInfo(5)) THEN s = s + "<xmp:CreatorTool>" + pcXml(pcgInfo(5)) + "</xmp:CreatorTool>" + nl
    s = s + "<xmp:CreateDate>" + d + "</xmp:CreateDate>" + nl + "<xmp:ModifyDate>" + d + "</xmp:ModifyDate>" + nl
    s = s + "</rdf:Description>" + nl + "</rdf:RDF>" + nl + "</x:xmpmeta>" + nl + "<?xpacket end=" + CHR$(34) + "w" + CHR$(34) + "?>"
    pcXmpData$ = s
END FUNCTION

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
    DIM own AS LONG, ownLk AS LONG, tpObj AS LONG, bkObj AS LONG, xmpObj AS LONG, pwObj AS LONG
    pcNoSheet "PdfSave"
    IF pcgPages = 0 THEN PdfPage
    ' the pages of the table of contents are there only while the file is made
    own = pcgPages: ownLk = pcgLkN
    pcMakeContents
    ' what follows the content of every page: the header and footer
    kp = pcgPage
    REDIM fin(pcgPages) AS STRING
    FOR p = 1 TO pcgPages
        keep = ""
        SWAP keep, pcgPC(p)
        pcgPage = p: pcEmitReset
        IF pcgHFOn(1) OR pcgHFOn(2) THEN pcDrawHF p
        IF LEN(pcgWm) THEN pcDrawWatermark p
        IF p = kp THEN fin(p) = pcOpenEnds
        fin(p) = fin(p) + "Q" + CHR$(10) + pcgPC(p)
        SWAP keep, pcgPC(p)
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
        IF pcgImUsed(i) THEN
            imObj(i) = nx
            IF LEN(pcgImMask(i)) THEN nx = nx + 2 ELSE nx = nx + 1
        END IF
    NEXT
    REDIM lks(pcgPages) AS STRING ' the links of every page
    FOR i = 1 TO pcgLkN
        p = pcgLkPage(i)
        IF p > 0 AND p <= pcgPages THEN lks(p) = lks(p) + " " + pcI(nx) + " 0 R"
        lkObj(i) = nx: nx = nx + 1
    NEXT
    tpObj = nx: nx = nx + pcgTpN
    $IF PAGECRAFT_FORMS = DEFINED THEN
        nx = pcFormsFrom(nx)
    $END IF
    bkObj = nx: IF pcgBkN THEN nx = nx + pcgBkN + 1
    xmpObj = nx: IF pcgXmp THEN nx = nx + 1
    pwObj = nx: IF pcgPwOn THEN nx = nx + 1
    n = nx - 1
    REDIM pcgObjOff(n) AS LONG
    dt = pcgDate
    IF LEN(dt) = 0 THEN dt = MID$(DATE$, 7, 4) + LEFT$(DATE$, 2) + MID$(DATE$, 4, 2) + LEFT$(TIME$, 2) + MID$(TIME$, 4, 2) + MID$(TIME$, 7, 2)
    IF pcgPwOn THEN pcgOut = "%PDF-2.0" ELSE pcgOut = "%PDF-1.7"
    pcgOut = pcgOut + CHR$(10) + "%" + CHR$(226) + CHR$(227) + CHR$(207) + CHR$(211) + CHR$(10)
    pcgSeal = 0
    IF pcgPwOn THEN
        ' (what the file is encrypted with is written as it is, before the rest)
        $IF PAGECRAFT_PASSWORD = DEFINED THEN
            pcObj pwObj, pcEncryptDict
        $END IF
        pcgSeal = -1
    END IF
    s = "<< /Type /Catalog /Pages 2 0 R"
    IF pcgBkN THEN s = s + " /Outlines " + pcI(bkObj) + " 0 R /PageMode /UseOutlines"
    IF pcgLbN THEN s = s + pcLabelTree
    $IF PAGECRAFT_FORMS = DEFINED THEN
        s = s + pcFormsCatalog
    $END IF
    IF pcgXmp THEN s = s + " /Metadata " + pcI(xmpObj) + " 0 R"
    IF LEN(pcgLang) THEN s = s + " /Lang (" + pcgLang + ")"
    pcObj 1, s + " >>"
    s = "<< /Type /Pages /Kids ["
    REDIM order(pcgPages) AS LONG
    FOR p = 1 TO pcgPages: order(pcPlaceOf(p)) = p: NEXT
    FOR p = 1 TO pcgPages: s = s + " " + pcI(pageObj(order(p))) + " 0 R": NEXT
    pcObj 2, s + " ] /Count " + pcI(pcgPages) + " >>"
    res = "<< /ProcSet [/PDF /Text /ImageB /ImageC /ImageI]"
    s = ""
    FOR i = 1 TO pcgFN
        IF pcgFUsed(i) THEN s = s + " /F" + pcI(i) + " " + pcI(fontObj(i)) + " 0 R"
    NEXT
    IF LEN(s) THEN res = res + " /Font <<" + s + " >>"
    s = ""
    FOR i = 1 TO pcgImN
        IF pcgImUsed(i) THEN s = s + " /Im" + pcI(i) + " " + pcI(imObj(i)) + " 0 R"
    NEXT
    FOR i = 1 TO pcgTpN: s = s + " /T" + pcI(i) + " " + pcI(tpObj + i - 1) + " 0 R": NEXT
    IF LEN(s) THEN res = res + " /XObject <<" + s + " >>"
    s = ""
    FOR i = 1 TO pcgAlN: s = s + " /G" + pcI(i) + " << " + pcgAlDict(i) + " >>": NEXT
    IF LEN(s) THEN res = res + " /ExtGState <<" + s + " >>"
    s = ""
    FOR i = 1 TO pcgShN: s = s + " /Sh" + pcI(i) + " " + pcgShDict(i): NEXT
    IF LEN(s) THEN res = res + " /Shading <<" + s + " >>"
    pcObj 3, res + " >>"
    s = "<<"
    IF LEN(pcgInfo(1)) THEN s = s + " /Title " + pcTextString(pcgInfo(1))
    IF LEN(pcgInfo(2)) THEN s = s + " /Author " + pcTextString(pcgInfo(2))
    IF LEN(pcgInfo(3)) THEN s = s + " /Subject " + pcTextString(pcgInfo(3))
    IF LEN(pcgInfo(4)) THEN s = s + " /Keywords " + pcTextString(pcgInfo(4))
    IF LEN(pcgInfo(5)) THEN s = s + " /Creator " + pcTextString(pcgInfo(5))
    s = s + " /Producer (pagecraft " + pcVersion + ") /CreationDate (D:" + dt + ") /ModDate (D:" + dt + ") >>"
    pcObj 4, s
    FOR p = 1 TO pcgPages
        s = "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 " + pcN(pcgPW(p)) + " " + pcN(pcgPH(p)) + "] /Resources 3 0 R /Contents " + pcI(pageObj(p) + 1) + " 0 R"
        IF pcgPR(p) THEN s = s + " /Rotate " + pcI(pcgPR(p))
        x = lks(p)
        $IF PAGECRAFT_FORMS = DEFINED THEN
            x = x + pcFormsAnnots(p)
        $END IF
        IF LEN(x) THEN s = s + " /Annots [" + x + " ]"
        pcObj pageObj(p), s + " >>"
        pcStreamObj pageObj(p) + 1, "", pcPageBack(p) + "q" + CHR$(10) + pcgPC(p) + fin(p), pcgCompress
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
        IF NOT pcgImUsed(i) THEN _CONTINUE ' only its size was asked for
        s = pcgImDict(i)
        IF LEN(pcgImMask(i)) THEN s = s + " /SMask " + pcI(imObj(i) + 1) + " 0 R"
        pcStreamObj imObj(i), s, pcgImData(i), 0
        IF LEN(pcgImMask(i)) THEN pcStreamObj imObj(i) + 1, pcgImMaskDict(i), pcgImMask(i), 0
    NEXT
    FOR i = 1 TO pcgLkN
        s = "<< /Type /Annot /Subtype /Link /Rect [" + pcgLkRect(i) + "] /Border [0 0 0]"
        x = pcgLkUrl(i)
        fo = 0
        IF LEFT$(x, 1) = "#" THEN fo = pcFindAnchor(LCASE$(LTRIM$(RTRIM$(MID$(x, 2)))))
        IF LEFT$(x, 2) = "#" + CHR$(0) THEN
            s = s + " /Dest [" + pcI(pageObj(CVL(MID$(x, 3, 4)))) + " 0 R /XYZ null " + pcN(CVD(MID$(x, 7, 8))) + " null]"
        ELSEIF fo THEN
            s = s + " /Dest [" + pcI(pageObj(pcgAnPage(fo))) + " 0 R /XYZ null " + pcN(pcgAnY(fo)) + " null]"
        ELSEIF LEFT$(x, 1) = "#" THEN
            fo = VAL(MID$(x, 2))
            IF fo < 1 THEN fo = 1
            IF fo > own THEN fo = own
            s = s + " /Dest [" + pcI(pageObj(fo)) + " 0 R /XYZ null null null]"
        ELSE
            s = s + " /A << /S /URI /URI (" + pcEsc(pcUri(x)) + ") >>"
        END IF
        pcObj lkObj(i), s + " >>"
    NEXT
    FOR i = 1 TO pcgTpN
        s = "/Type /XObject /Subtype /Form /BBox [0 0 " + pcN(pcgTpW(i)) + " " + pcN(pcgTpH(i)) + "] /Resources 3 0 R"
        IF pcgAlN THEN s = s + " /Group << /S /Transparency >>"
        pcStreamObj tpObj + i - 1, s, "0 g 0 G 1 w [] 0 d 0 J 0 j" + CHR$(10) + pcgTpC(i), pcgCompress
    NEXT
    $IF PAGECRAFT_FORMS = DEFINED THEN
        pcFormsObjs pageObj()
    $END IF
    IF pcgBkN THEN pcOutlineObjs bkObj, pageObj()
    IF pcgXmp THEN pcStreamObj xmpObj, "/Type /Metadata /Subtype /XML", pcXmpData(dt), 0
    pcgSeal = 0
    ' the cross-reference table and the trailer
    fo = LEN(pcgOut)
    s = "xref" + CHR$(10) + "0 " + pcI(n + 1) + CHR$(10) + "0000000000 65535 f " + CHR$(10)
    FOR i = 1 TO n
        IF pcgObjOff(i) THEN s = s + RIGHT$("000000000" + pcI(pcgObjOff(i)), 10) + " 00000 n " + CHR$(10) ELSE s = s + "0000000000 65535 f " + CHR$(10)
    NEXT
    x = pcHashHex(pcgInfo(1) + dt + pcI(LEN(pcgOut)) + LEFT$(pcgOut, 4096) + RIGHT$(pcgOut, 4096))
    $IF PAGECRAFT_PASSWORD = DEFINED THEN
        ' anyone can read it: with a password it says nothing about the document
        IF pcgPwOn THEN x = pcHexOf(RandomBytes(16))
    $END IF
    s = s + "trailer" + CHR$(10) + "<< /Size " + pcI(n + 1) + " /Root 1 0 R /Info 4 0 R /ID [<" + x + "> <" + x + ">]"
    IF pcgPwOn THEN s = s + " /Encrypt " + pcI(pwObj) + " 0 R"
    s = s + " >>" + CHR$(10)
    s = s + "startxref" + CHR$(10) + pcI(fo) + CHR$(10) + "%%EOF" + CHR$(10)
    PdfData$ = pcgOut + s
    pcgOut = ""
    pcgPages = own: pcgLkN = ownLk: REDIM pcgPos(0) AS LONG
END FUNCTION

' What is behind the content of page p: its colour and its template.
FUNCTION pcPageBack$ (p AS LONG)
    DIM s AS STRING, t AS LONG
    s = ""
    IF LEN(pcgPB(p)) THEN s = "q " + pcgPB(p) + " rg 0 0 " + pcN(pcgPW(p)) + " " + pcN(pcgPH(p)) + " re f Q" + CHR$(10)
    t = pcgPT(p)
    IF t THEN s = s + "q " + pcF(pcgPW(p) / pcgTpW(t)) + " 0 0 " + pcF(pcgPH(p) / pcgTpH(t)) + " 0 0 cm /T" + pcI(t) + " Do Q" + CHR$(10)
    pcPageBack$ = s
END FUNCTION

' The entry of the catalog with the labels of the pages.
FUNCTION pcLabelTree$
    DIM p AS LONG, i AS LONG, s AS STRING, st AS STRING
    s = " /PageLabels << /Nums ["
    FOR p = 1 TO pcgPages
        FOR i = 1 TO pcgLbN
            IF pcPlaceOf(pcgLbPage(i)) = p THEN EXIT FOR
        NEXT
        IF i <= pcgLbN THEN
            s = s + " " + pcI(p - 1) + " <<"
            st = pcgLbStyle(i)
            IF st = "1" THEN s = s + " /S /D"
            IF st = "i" THEN s = s + " /S /r"
            IF st = "I" THEN s = s + " /S /R"
            IF st = "a" OR st = "A" THEN s = s + " /S /" + st
            IF LEN(pcgLbPre(i)) THEN s = s + " /P " + pcTextString(pcgLbPre(i))
            IF pcgLbStart(i) > 1 THEN s = s + " /St " + pcI(pcgLbStart(i))
            s = s + " >>"
        ELSEIF p = 1 THEN
            s = s + " 0 << /S /D >>"
        END IF
    NEXT
    pcLabelTree$ = s + " ] >>"
END FUNCTION

' The objects of the outline: its root is object root, bookmark i is root + i.
SUB pcOutlineObjs (root AS LONG, pageObj() AS LONG)
    DIM i AS LONG, k AS LONG, lv AS LONG, s AS STRING
    DIM up(0 TO pcgBkN) AS LONG, first(0 TO pcgBkN) AS LONG, last(0 TO pcgBkN) AS LONG, prev(0 TO pcgBkN) AS LONG, nxt(0 TO pcgBkN) AS LONG, below(0 TO pcgBkN) AS LONG
    DIM newest(0 TO pcgBkN) AS LONG ' the last bookmark of every level so far
    FOR i = 1 TO pcgBkN
        lv = pcgBkLevel(i): k = newest(lv - 1): up(i) = k
        IF first(k) = 0 THEN first(k) = i ELSE prev(i) = last(k): nxt(last(k)) = i
        last(k) = i: newest(lv) = i
    NEXT
    FOR i = pcgBkN TO 1 STEP -1: below(up(i)) = below(up(i)) + below(i) + 1: NEXT
    pcObj root, "<< /Type /Outlines /First " + pcI(root + first(0)) + " 0 R /Last " + pcI(root + last(0)) + " 0 R /Count " + pcI(pcgBkN) + " >>"
    FOR i = 1 TO pcgBkN
        s = "<< /Title " + pcTextString(pcgBkText(i)) + " /Parent " + pcI(root + up(i)) + " 0 R /Dest [" + pcI(pageObj(pcgBkPage(i))) + " 0 R /XYZ null " + pcN(pcgBkY(i)) + " null]"
        IF prev(i) THEN s = s + " /Prev " + pcI(root + prev(i)) + " 0 R"
        IF nxt(i) THEN s = s + " /Next " + pcI(root + nxt(i)) + " 0 R"
        IF first(i) THEN s = s + " /First " + pcI(root + first(i)) + " 0 R /Last " + pcI(root + last(i)) + " 0 R /Count " + pcI(below(i))
        pcObj root + i, s + " >>"
    NEXT
END SUB

' Writes object n.
SUB pcObj (n AS LONG, body AS STRING)
    pcgObjOff(n) = LEN(pcgOut)
    pcgOut = pcgOut + pcI(n) + " 0 obj" + CHR$(10)
    $IF PAGECRAFT_PASSWORD = DEFINED THEN
        IF pcgSeal THEN pcgOut = pcgOut + pcSealStrings(body) ELSE pcgOut = pcgOut + body
    $ELSE
        pcgOut = pcgOut + body
    $END IF
    pcgOut = pcgOut + CHR$(10) + "endobj" + CHR$(10)
END SUB

' Writes stream object n: the dictionary's entries, the data, compressed when zip is not 0.
SUB pcStreamObj (n AS LONG, dict AS STRING, dat AS STRING, zip AS LONG)
    DIM z AS STRING, s AS STRING
    s = dict
    IF zip THEN
        z = _DEFLATE$(dat)
        s = s + " /Filter /FlateDecode"
    ELSE
        z = dat
    END IF
    $IF PAGECRAFT_PASSWORD = DEFINED THEN
        IF pcgSeal THEN z = pcSeal(z): s = pcSealStrings(s)
    $END IF
    pcgObjOff(n) = LEN(pcgOut)
    pcgOut = pcgOut + pcI(n) + " 0 obj" + CHR$(10) + "<< " + LTRIM$(s + " /Length " + pcI(LEN(z))) + " >>" + CHR$(10) + "stream" + CHR$(10)
    pcgOut = pcgOut + z + CHR$(10) + "endstream" + CHR$(10) + "endobj" + CHR$(10)
END SUB

' The five objects of an embedded TrueType font, from number fo on: Type0
' font, CIDFontType2, font descriptor, font file, ToUnicode.
SUB pcTrueTypeObjs (f AS LONG, fo AS LONG)
    DIM nm AS STRING, s AS STRING, g AS LONG, w AS STRING, rn AS LONG, cp AS LONG, cnt AS LONG, sc AS DOUBLE
    DIM body AS STRING, prog AS STRING, tu AS STRING, flags AS LONG, at AS LONG
    sc = 1000 / pcgFUpm(f)
    ' glyph 0 is always in the font
    at = pcgFAt(f)
    IF pcgGlU(at) = 0 THEN pcgGlU(at) = -1
    prog = pcFontProgram(f)
    nm = pcgFPs(f)
    IF NOT pcgFFull(f) THEN nm = pcSubsetTag(f) + "+" + nm
    pcObj fo, "<< /Type /Font /Subtype /Type0 /BaseFont /" + nm + " /Encoding /Identity-H /DescendantFonts [" + pcI(fo + 1) + " 0 R] /ToUnicode " + pcI(fo + 4) + " 0 R >>"
    ' widths of the glyphs used
    w = "": rn = -2
    FOR g = 0 TO pcgFNumG(f) - 1
        IF pcgGlU(at + g) <> 0 THEN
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
        cp = pcgGlU(at + g)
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
    DIM h AS STRING, i AS LONG, r AS STRING, used AS STRING
    used = SPACE$(pcgFNumG(f) * 4 + 4)
    FOR i = 0 TO pcgFNumG(f) - 1: MID$(used, i * 4 + 1, 4) = MKL$(pcgGlU(pcgFAt(f) + i)): NEXT
    MID$(used, i * 4 + 1, 4) = MKL$(0)
    h = pcHashHex(pcgFPs(f) + used)
    $IF PAGECRAFT_PASSWORD = DEFINED THEN
        ' the name of a font can be read without the password, so it does not come from the letters
        IF pcgPwOn THEN h = pcHexOf(RandomBytes(6))
    $END IF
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
    DIM ofs AS LONG, sr AS LONG, es AS LONG, sum AS _UNSIGNED LONG, adj AS _INTEGER64, headAt AS LONG, pad AS STRING, here AS STRING
    d = pcgFData(f)
    IF pcgFFull(f) AND pcgFBase(f) = 0 THEN pcFontProgram$ = d: EXIT FUNCTION
    keepAll = pcgFFull(f)
    ng = pcgFNumG(f)
    keep = STRING$(ng, 0)
    FOR g = 0 TO ng - 1
        IF keepAll OR pcgGlU(pcgFAt(f) + g) <> 0 THEN ASC(keep, g + 1) = 1
    NEXT
    ASC(keep, 1) = 1
    ' the parts of composite glyphs
    DO
        more = 0
        FOR g = 0 TO ng - 1
            IF ASC(keep, g + 1) = 1 THEN
                ASC(keep, g + 1) = 2
                o = pcGlyphAt(f, d, g, ln)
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
    glyf = "": loca = "": here = pcBE32(0)
    FOR g = 0 TO ng - 1
        loca = loca + here
        IF ASC(keep, g + 1) THEN
            o = pcGlyphAt(f, d, g, ln)
            IF ln > 0 THEN
                glyf = glyf + MID$(d, o + 1, ln)
                IF LEN(glyf) MOD 4 THEN glyf = glyf + STRING$(4 - LEN(glyf) MOD 4, 0)
                here = pcBE32(LEN(glyf))
            END IF
        END IF
    NEXT
    loca = loca + here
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
