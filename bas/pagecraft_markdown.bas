'===============================================================================
' pagecraft_markdown ('$IMPORT:'pagecraft_markdown')
'===============================================================================
' Markdown on the pages of pagecraft:
'
'   '$IMPORT:'pagecraft_markdown'
'   PdfPage
'   PdfMarkdown "# Title" + CHR$(10) + "Some **bold** words."
'   PdfSave "text.pdf"
'
' It is a module of its own so that programs without Markdown compile faster.
'===============================================================================

$LET PAGECRAFT_MARKDOWN = 1

'$IMPORT:'pagecraft'

'-------------------------------------------------------------------------------
' Markdown
'-------------------------------------------------------------------------------

' Writes a text in Markdown from the cursor: headings (which are bookmarks too), paragraphs with
' **bold**, *slanted*, ~~struck out~~, `code` and [links](https://...), lists, lists of tasks,
' quotations, tables, blocks of code, lines and, on a line of their own, pictures from folder
' (![text](file.png); without folder their text is written). HTML in it is shown as text.
SUB PdfMarkdown (s AS STRING, OPTIONAL folder AS STRING = "")
    DIM t AS STRING, ka AS LONG
    pcNoSheet "PdfMarkdown"
    pcNeedPage
    IF pcgTbOn THEN pcFail "PdfMarkdown: PdfTableEnd first"
    t = pcReplace(s, CHR$(13) + CHR$(10), CHR$(10))
    t = pcReplace(pcReplace(t, CHR$(13), CHR$(10)), CHR$(9), "    ")
    IF LEFT$(t, 3) = CHR$(239) + CHR$(187) + CHR$(191) THEN t = MID$(t, 4)
    ka = pcgAlign
    IF ka = 1 OR ka = 2 THEN pcgAlign = 0
    pcMdBlocks t, folder, 0, 0
    pcgAlign = ka: pcgFlMark = ""
END SUB

' The spaces a line begins with.
FUNCTION pcIndent& (s AS STRING)
    DIM i AS LONG
    FOR i = 1 TO LEN(s)
        IF ASC(s, i) <> 32 THEN EXIT FOR
    NEXT
    pcIndent& = i - 1
END FUNCTION

' What block a line begins: 0 a paragraph, 1 nothing (an empty line), 2 a heading, 3 a line
' across, 4 code, 5 a quotation, 6 an item of a list (at: where its text begins, mark: its mark).
FUNCTION pcMdKind& (s AS STRING, at AS LONG, mark AS STRING)
    DIM t AS STRING, i AS LONG, c AS STRING, n AS LONG
    t = LTRIM$(s): at = 0: mark = ""
    pcMdKind& = 0
    IF LEN(RTRIM$(t)) = 0 THEN pcMdKind& = 1: EXIT FUNCTION
    c = LEFT$(t, 1)
    SELECT CASE c
        CASE "#"
            DO WHILE MID$(t, n + 1, 1) = "#": n = n + 1: LOOP
            IF n <= 6 AND (MID$(t, n + 1, 1) = " " OR LEN(t) = n) THEN pcMdKind& = 2: at = n: EXIT FUNCTION
        CASE "`", "~"
            IF LEFT$(t, 3) = STRING$(3, c) AND (c = "~" OR INSTR(4, t, "`") = 0 OR LEFT$(t, 4) = "````") THEN pcMdKind& = 4: EXIT FUNCTION
        CASE ">": pcMdKind& = 5: EXIT FUNCTION
        CASE "-", "*", "_"
            FOR i = 1 TO LEN(t)
                IF MID$(t, i, 1) = c THEN
                    n = n + 1
                ELSEIF MID$(t, i, 1) <> " " THEN
                    n = 0: EXIT FOR
                END IF
            NEXT
            IF n >= 3 THEN pcMdKind& = 3: EXIT FUNCTION
    END SELECT
    IF (c = "-" OR c = "*" OR c = "+") AND (MID$(t, 2, 1) = " " OR LEN(t) = 1) THEN mark = c: n = 1
    IF c >= "0" AND c <= "9" THEN
        i = 1
        DO WHILE MID$(t, i, 1) >= "0" AND MID$(t, i, 1) <= "9" AND i <= 9: i = i + 1: LOOP
        IF (MID$(t, i, 1) = "." OR MID$(t, i, 1) = ")") AND (MID$(t, i + 1, 1) = " " OR LEN(t) = i) THEN mark = LEFT$(t, i): n = i
    END IF
    IF LEN(mark) THEN
        pcMdKind& = 6
        i = pcIndent(MID$(t, n + 1))
        IF i > 4 OR i = 0 THEN i = 1
        at = pcIndent(s) + n + i
    END IF
END FUNCTION

' Is this the line under the heads of a table (---|:--:|---)?
FUNCTION pcMdTableLine& (s AS STRING)
    DIM i AS LONG, c AS LONG, bar AS LONG, dash AS LONG
    pcMdTableLine& = 0
    FOR i = 1 TO LEN(s)
        c = ASC(s, i)
        IF c = 124 THEN bar = -1 ELSE IF c = 45 THEN dash = -1 ELSE IF c <> 58 AND c <> 32 THEN EXIT FUNCTION
    NEXT
    pcMdTableLine& = (bar AND dash)
END FUNCTION

' The room before a block that is not the first.
SUB pcMdGap (blocks AS LONG, tight AS LONG)
    IF blocks > 0 AND pcgY > pcgMT + 0.01 THEN IF tight THEN pcgY = pcgY + pcLineH * 0.12 ELSE pcgY = pcgY + pcLineH * 0.5
    blocks = blocks + 1
END SUB

' Writes the blocks of a text; deep: how many lists and quotations it is in.
SUB pcMdBlocks (s AS STRING, folder AS STRING, deep AS LONG, tight AS LONG)
    REDIM ln(0) AS STRING
    DIM n AS LONG, i AS LONG, j AS LONG, kind AS LONG, at AS LONG, mark AS STRING, t AS STRING, blocks AS LONG, k AS LONG, a2 AS LONG, m2 AS STRING
    DIM kf AS LONG, ks AS DOUBLE, bars AS STRING, d AS DOUBLE, fence AS STRING, lev AS LONG, item AS STRING, loose AS LONG, first AS STRING, blank AS LONG
    n = pcSplit(s, CHR$(10), ln())
    i = 1
    DO WHILE i <= n
        kind = pcMdKind(ln(i), at, mark)
        IF deep >= 8 AND (kind = 5 OR kind = 6) THEN kind = 0
        SELECT CASE kind
            CASE 1: i = i + 1
            CASE 2
                pcMdGap blocks, tight
                t = RTRIM$(MID$(LTRIM$(ln(i)), at + 1))
                ' the signs a heading may end with
                k = LEN(t)
                DO WHILE k > 0
                    IF MID$(t, k, 1) <> "#" THEN EXIT DO
                    k = k - 1
                LOOP
                IF k = 0 THEN t = "" ELSE IF k < LEN(t) AND MID$(t, k, 1) = " " THEN t = LEFT$(t, k)
                pcMdHeading LTRIM$(RTRIM$(t)), at
                i = i + 1
            CASE 3
                pcMdGap blocks, tight
                pcRoom pcLineH
                pcOp "q 0.75 0.75 0.75 RG 0.7 w [] 0 d " + pcN(pcgX) + " " + pcN(pcPY(pcgY + pcLineH / 2)) + " m " + pcN(pcgX + pcPrintW) + " " + pcN(pcPY(pcgY + pcLineH / 2)) + " l S Q"
                pcgY = pcgY + pcLineH
                i = i + 1
            CASE 4
                pcMdGap blocks, tight
                t = LTRIM$(ln(i)): k = 0
                DO WHILE MID$(t, k + 1, 1) = LEFT$(t, 1): k = k + 1: LOOP
                fence = LEFT$(t, k): a2 = pcIndent(ln(i)): t = "": j = i + 1
                DO WHILE j <= n
                    m2 = LTRIM$(RTRIM$(ln(j)))
                    IF LEN(m2) >= k AND m2 = STRING$(LEN(m2), LEFT$(fence, 1)) THEN EXIT DO
                    IF j > i + 1 THEN t = t + CHR$(10)
                    IF pcIndent(ln(j)) >= a2 THEN t = t + MID$(ln(j), a2 + 1) ELSE t = t + LTRIM$(ln(j))
                    j = j + 1
                LOOP
                kf = pcgFont: ks = pcgSize
                IF pcWestern(t) THEN pcgFont = 9
                pcgSize = pcgSize * 0.88
                pcgFlBack = "0.95 0.95 0.96"
                pcFlow t, 0, 0
                pcgFlBack = ""
                pcgFont = kf: pcgSize = ks
                i = j + 1
            CASE 5
                pcMdGap blocks, tight
                t = "": j = i
                DO WHILE j <= n
                    k = pcMdKind(ln(j), a2, m2)
                    IF k = 5 THEN
                        m2 = MID$(LTRIM$(ln(j)), 2)
                        IF LEFT$(m2, 1) = " " THEN m2 = MID$(m2, 2)
                    ELSEIF k = 0 THEN
                        m2 = ln(j)
                    ELSE
                        EXIT DO
                    END IF
                    IF j > i THEN t = t + CHR$(10)
                    t = t + m2: j = j + 1
                LOOP
                d = pcgSize * 1.2: bars = pcgFlBars
                pcgFlBars = pcBarsOn(d) + MKD$(d)
                pcgX = pcgX + d
                pcMdBlocks t, folder, deep + 1, 0
                pcgX = pcgX - d: pcgFlBars = bars
                i = j
            CASE 6
                pcMdGap blocks, tight
                bars = pcgFlBars: first = RIGHT$(mark, 1)
                IF LEN(mark) > 1 THEN
                    k = VAL(mark): IF k < 1 THEN k = 1
                    PdfList "1", (k)
                ELSE
                    PdfList "bullet"
                END IF
                pcgFlBars = pcBarsOn(pcgX - pcgLiX(pcgLiN))
                ' are there empty lines between the items?
                loose = 0: lev = 0
                DO WHILE i <= n
                    kind = pcMdKind(ln(i), at, mark)
                    IF kind <> 6 THEN EXIT DO
                    IF RIGHT$(mark, 1) <> first THEN EXIT DO
                    item = MID$(ln(i), at + 1): j = i + 1: blank = 0
                    DO WHILE j <= n
                        k = pcMdKind(ln(j), a2, m2)
                        IF k = 1 THEN
                            blank = blank + 1
                        ELSEIF pcIndent(ln(j)) >= at THEN
                            item = item + STRING$(blank + 1, CHR$(10)) + MID$(ln(j), at + 1): blank = 0
                        ELSEIF k = 0 AND blank = 0 THEN
                            item = item + CHR$(10) + LTRIM$(ln(j))
                        ELSE
                            EXIT DO
                        END IF
                        j = j + 1
                    LOOP
                    IF lev THEN IF loose THEN pcgY = pcgY + pcLineH * 0.4 ELSE pcgY = pcgY + pcLineH * 0.12
                    loose = (blank > 0): lev = lev + 1
                    pcListNext
                    t = LCASE$(LEFT$(item, 4))
                    IF t = "[ ] " THEN pcgFlMark = CHR$(0) + CHR$(5): item = MID$(item, 5)
                    IF t = "[x] " THEN pcgFlMark = CHR$(0) + CHR$(6): item = MID$(item, 5)
                    IF LEN(LTRIM$(item)) THEN pcMdBlocks item, folder, deep + 1, INSTR(item, CHR$(10) + CHR$(10)) = 0
                    ' (an item that wrote no line has its mark still)
                    IF LEN(pcgFlMark) THEN pcFlow "", 0, 0
                    i = j
                LOOP
                PdfListEnd
                pcgFlBars = bars
            CASE ELSE
                j = 0
                IF i < n THEN IF INSTR(ln(i), "|") > 0 AND pcMdTableLine(ln(i + 1)) <> 0 THEN j = -1
                IF j THEN
                    pcMdGap blocks, tight
                    IF LEN(pcgFlMark) THEN pcFlow "", 0, 0
                    j = i + 2
                    DO WHILE j <= n
                        IF pcMdKind(ln(j), a2, m2) = 1 OR INSTR(ln(j), "|") = 0 THEN EXIT DO
                        j = j + 1
                    LOOP
                    pcMdTable ln(), i, j - 1
                    i = j
                ELSE
                    ' a paragraph, up to an empty line or a line that begins something else
                    t = LTRIM$(ln(i)): j = i + 1: lev = 0
                    DO WHILE j <= n
                        k = pcMdKind(ln(j), a2, m2)
                        m2 = RTRIM$(LTRIM$(ln(j)))
                        IF LEN(m2) THEN
                            IF m2 = STRING$(LEN(m2), "=") THEN lev = 1
                            IF m2 = STRING$(LEN(m2), "-") THEN lev = 2
                        END IF
                        IF lev THEN j = j + 1: EXIT DO
                        IF k > 0 AND (k < 6 OR deep < 8) THEN EXIT DO
                        t = t + CHR$(10) + LTRIM$(ln(j)): j = j + 1
                    LOOP
                    pcMdGap blocks, tight
                    IF lev THEN
                        pcMdHeading RTRIM$(t), lev
                    ELSEIF pcMdPicture(RTRIM$(t), folder) = 0 THEN
                        pcFlow pcMdInline(RTRIM$(t), 0), -1, pcgAlign
                    END IF
                    i = j
                END IF
        END SELECT
    LOOP
END SUB

' The bars of the quotations around, for text that begins d points further right.
FUNCTION pcBarsOn$ (d AS DOUBLE)
    DIM i AS LONG, r AS STRING
    FOR i = 1 TO LEN(pcgFlBars) STEP 8: r = r + MKD$(CVD(MID$(pcgFlBars, i, 8)) + d): NEXT
    pcBarsOn$ = r
END FUNCTION

' A heading, with the name that links to it use: its words with "-" between them.
SUB pcMdHeading (s AS STRING, level AS LONG)
    DIM k AS STRING, i AS LONG, c AS LONG, n AS LONG
    n = pcgHdN
    pcHeading pcMdInline(s, 0), level, -1
    IF pcgHdN = n THEN EXIT SUB
    FOR i = 1 TO LEN(pcgHdText(pcgHdN))
        c = ASC(pcgHdText(pcgHdN), i)
        IF c = 32 THEN k = k + "-"
        IF c = 45 OR c = 95 OR (c >= 48 AND c <= 57) OR (c >= 65 AND c <= 90) OR (c >= 97 AND c <= 122) OR c >= 128 THEN k = k + CHR$(c)
    NEXT
    k = LCASE$(k)
    IF LEN(k) = 0 THEN EXIT SUB
    IF pcFindAnchor(k) THEN EXIT SUB
    n = pcNewAnchor(k): pcgAnPage(n) = pcgHdPage(pcgHdN): pcgAnY(n) = pcgHdY(pcgHdN)
END SUB

' A paragraph that is only ![text](file): draws the picture when it is a file of the folder,
' no wider than the lines and no higher than the page; -1 when it did.
FUNCTION pcMdPicture& (s AS STRING, folder AS STRING)
    DIM p AS LONG, f AS STRING, i AS LONG, w AS DOUBLE, h AS DOUBLE, most AS DOUBLE
    pcMdPicture& = 0
    IF LEN(folder) = 0 OR LEFT$(s, 2) <> "![" OR RIGHT$(s, 1) <> ")" THEN EXIT FUNCTION
    p = INSTR(s, "](")
    IF p = 0 THEN EXIT FUNCTION
    f = LTRIM$(RTRIM$(MID$(s, p + 2, LEN(s) - p - 2)))
    i = INSTR(f, " " + CHR$(34)): IF i THEN f = RTRIM$(LEFT$(f, i - 1))
    f = pcReplace(f, "%20", " ")
    ' only files in the folder: no address, no way out of it
    IF LEN(f) = 0 OR INSTR(f, "..") > 0 OR INSTR(f, ":") > 0 OR INSTR(f, ")") > 0 OR LEFT$(f, 1) = "/" OR LEFT$(f, 1) = "\" THEN EXIT FUNCTION
    f = folder + "/" + f
    IF NOT _FILEEXISTS(f) THEN EXIT FUNCTION
    w = PdfImageWidth(f) * 0.75: h = PdfImageHeight(f) * 0.75
    most = pcPrintW
    IF w > most THEN h = h * most / w: w = most
    most = pcgPH(pcgPage) - pcgMB - pcgMT
    IF h > most THEN w = w * most / h: h = most
    pcRoom h
    PdfImage f, pcgX / pcgK, pcgY / pcgK, w / pcgK, h / pcgK
    pcgY = pcgY + h
    pcMdPicture& = -1
END FUNCTION

' The cells of a line of a table; \| is a | in a cell.
FUNCTION pcMdCells& (s AS STRING, cells() AS STRING)
    DIM t AS STRING, n AS LONG, i AS LONG
    t = LTRIM$(RTRIM$(pcReplace(s, "\|", CHR$(1))))
    IF LEFT$(t, 1) = "|" THEN t = MID$(t, 2)
    IF RIGHT$(t, 1) = "|" THEN t = LEFT$(t, LEN(t) - 1)
    n = pcSplit(t, "|", cells())
    FOR i = 1 TO n: cells(i) = pcReplace(LTRIM$(RTRIM$(cells(i))), CHR$(1), "|"): NEXT
    pcMdCells& = n
END FUNCTION

' A table: line a has its heads, a + 1 the alignments, then the rows up to line b.
SUB pcMdTable (ln() AS STRING, a AS LONG, b AS LONG)
    REDIM cells(0) AS STRING
    DIM n AS LONG, m AS LONG, i AS LONG, j AS LONG, wide(1 TO 64) AS DOUBLE, how AS STRING, w AS STRING, sum AS DOUBLE, avail AS DOUBLE, sep AS STRING
    n = pcMdCells(ln(a), cells())
    IF n > 64 THEN n = 64
    m = pcMdCells(ln(a + 1), cells())
    FOR i = 1 TO n
        w = "left"
        IF i <= m THEN
            IF RIGHT$(cells(i), 1) = ":" THEN IF LEFT$(cells(i), 1) = ":" THEN w = "center" ELSE w = "right"
        END IF
        how = how + sep + w: sep = ","
    NEXT
    ' as wide as their text, or shares of the page when that is too much
    FOR j = a TO b
        IF j <> a + 1 THEN
            m = pcMdCells(ln(j), cells())
            IF m > n THEN m = n
            FOR i = 1 TO m
                IF j = a THEN w = "<b>" + pcMdInline(cells(i), 0) + "</b>" ELSE w = pcMdInline(cells(i), 0)
                pcRichRead w, -1
                IF pcgRxCum(pcgRxN) > wide(i) THEN wide(i) = pcgRxCum(pcgRxN)
            NEXT
        END IF
    NEXT
    avail = pcPrintW
    FOR i = 1 TO n: wide(i) = wide(i) + 2 * pcgTbPad + 1: sum = sum + wide(i): NEXT
    w = "": sep = ""
    FOR i = 1 TO n
        IF sum > avail THEN
            IF wide(i) > avail / 2 THEN wide(i) = avail / 2
            IF wide(i) < avail / n / 4 THEN wide(i) = avail / n / 4
            w = w + sep + pcF(wide(i)) + "*"
        ELSE
            w = w + sep + pcF(wide(i) / pcgK)
        END IF
        sep = ","
    NEXT
    PdfTable w, how
    FOR j = a TO b
        IF j <> a + 1 THEN
            m = pcMdCells(ln(j), cells())
            IF m > n THEN m = n
            FOR i = 1 TO m
                IF j = a THEN PdfCell pcMdInline(cells(i), 0), 1, 1, "bold;rich" ELSE PdfCell pcMdInline(cells(i), 0), 1, 1, "rich"
            NEXT
            IF j = a THEN PdfRowEnd "header" ELSE PdfRowEnd
        END IF
    NEXT
    PdfTableEnd
END SUB

' Where the sign d (* ** *** _ __ ___ ~~) that opened before place p of s closes; 0 when it does not.
FUNCTION pcMdClose& (s AS STRING, p AS LONG, d AS STRING)
    DIM i AS LONG, r AS LONG, c AS STRING, n AS LONG, q AS LONG
    c = LEFT$(d, 1): n = LEN(d): i = p
    DO WHILE i <= LEN(s)
        SELECT CASE MID$(s, i, 1)
            CASE "\": i = i + 2
            CASE "`"
                r = 1
                DO WHILE MID$(s, i + r, 1) = "`": r = r + 1: LOOP
                q = INSTR(i + r, s, STRING$(r, "`"))
                IF q THEN i = q + r ELSE i = i + r
            CASE c
                r = 1
                DO WHILE MID$(s, i + r, 1) = c: r = r + 1: LOOP
                IF i > p AND MID$(s, i - 1, 1) <> " " AND MID$(s, i - 1, 1) <> CHR$(10) AND (r = n OR (r = 3 AND n < 3)) THEN
                    IF c <> "_" OR pcMdWord(MID$(s, i + r, 1)) = 0 THEN pcMdClose& = i + r - n: EXIT FUNCTION
                END IF
                i = i + r
            CASE ELSE: i = i + 1
        END SELECT
    LOOP
    pcMdClose& = 0
END FUNCTION

FUNCTION pcMdWord& (c AS STRING)
    pcMdWord& = (c >= "0" AND c <= "9") OR (c >= "A" AND c <= "Z") OR (c >= "a" AND c <= "z") OR c >= CHR$(128)
END FUNCTION

' Is it an address that a document may link to?
FUNCTION pcMdSafe& (u AS STRING)
    DIM p AS LONG, q AS LONG, s AS STRING
    p = INSTR(u, ":")
    pcMdSafe& = -1
    IF p = 0 THEN EXIT FUNCTION
    q = INSTR(u, "/")
    IF q > 0 AND q < p THEN EXIT FUNCTION
    IF LEFT$(u, 1) = "#" THEN EXIT FUNCTION
    s = LCASE$(LEFT$(u, p))
    pcMdSafe& = (s = "http:" OR s = "https:" OR s = "mailto:" OR s = "tel:")
END FUNCTION

' The text of a paragraph in Markdown, as text with the marks of PdfRich.
FUNCTION pcMdInline$ (s AS STRING, deep AS LONG)
    DIM i AS LONG, st AS LONG, c AS STRING, r AS STRING, q AS LONG, n AS LONG, t AS STRING, u AS STRING, none(1 TO 8) AS LONG, k AS LONG, prev AS STRING, e AS LONG, nest AS LONG
    i = 1: st = 1
    DO WHILE i <= LEN(s)
        c = MID$(s, i, 1)
        IF INSTR("\`*_~[!<>&" + CHR$(10), c) = 0 THEN i = i + 1: _CONTINUE
        r = r + MID$(s, st, i - st): st = i: t = "": e = 0
        SELECT CASE c
            CASE "\"
                u = MID$(s, i + 1, 1)
                IF u = CHR$(10) THEN
                    t = "<br>": e = i + 2
                ELSEIF LEN(u) > 0 AND pcMdWord(u) = 0 AND u <> " " THEN
                    t = PdfPlain(u): e = i + 2
                END IF
            CASE "`"
                n = 1
                DO WHILE MID$(s, i + n, 1) = "`": n = n + 1: LOOP
                q = i + n
                k = n: IF k > 8 THEN k = 8
                IF none(k) = 0 THEN
                    DO
                        q = INSTR(q, s, STRING$(n, "`"))
                        IF q = 0 THEN none(k) = -1: EXIT DO
                        IF MID$(s, q + n, 1) <> "`" THEN EXIT DO
                        DO WHILE MID$(s, q, 1) = "`": q = q + 1: LOOP
                    LOOP
                    IF q THEN
                        u = pcReplace(MID$(s, i + n, q - i - n), CHR$(10), " ")
                        IF LEN(u) > 2 AND LEFT$(u, 1) = " " AND RIGHT$(u, 1) = " " THEN u = MID$(u, 2, LEN(u) - 2)
                        t = "<code>" + PdfPlain(u) + "</code>": e = q + n
                    END IF
                END IF
                IF e = 0 THEN t = STRING$(n, "`"): e = i + n
            CASE "*", "_", "~"
                n = 1
                DO WHILE MID$(s, i + n, 1) = c: n = n + 1: LOOP
                prev = "": IF i > 1 THEN prev = MID$(s, i - 1, 1)
                u = MID$(s, i + n, 1)
                IF n <= 3 AND deep < 12 AND u <> " " AND u <> CHR$(10) AND LEN(u) > 0 AND (c <> "~" OR n = 2) AND (c <> "_" OR pcMdWord(prev) = 0) THEN
                    k = n: IF c = "_" THEN k = n + 3
                    IF c = "~" THEN k = 7
                    IF none(k) = 0 THEN
                        q = pcMdClose(s, i + n, STRING$(n, c))
                        IF q = 0 THEN
                            none(k) = -1
                        ELSE
                            t = pcMdInline(MID$(s, i + n, q - i - n), deep + 1)
                            IF c = "~" THEN
                                t = "<s>" + t + "</s>"
                            ELSE
                                IF n >= 2 THEN t = "<b>" + t + "</b>"
                                IF n <> 2 THEN t = "<i>" + t + "</i>"
                            END IF
                            e = q + n
                        END IF
                    END IF
                END IF
                IF e = 0 THEN t = STRING$(n, c): e = i + n
            CASE "[", "!"
                k = i: IF c = "!" THEN k = i + 1
                IF MID$(s, k, 1) = "[" AND deep < 12 THEN
                    nest = 0
                    FOR q = k TO k + 1000
                        u = MID$(s, q, 1)
                        IF LEN(u) = 0 THEN EXIT FOR
                        IF u = "\" THEN
                            q = q + 1
                        ELSEIF u = "[" THEN
                            nest = nest + 1
                        ELSEIF u = "]" THEN
                            nest = nest - 1
                            IF nest = 0 THEN EXIT FOR
                        END IF
                    NEXT
                    IF u = "]" AND nest = 0 AND MID$(s, q + 1, 1) = "(" THEN
                        n = 0: nest = 0
                        FOR k = q + 2 TO q + 2100
                            u = MID$(s, k, 1)
                            IF LEN(u) = 0 THEN EXIT FOR
                            IF u = "(" THEN nest = nest + 1
                            IF u = ")" THEN IF nest = 0 THEN n = k: EXIT FOR ELSE nest = nest - 1
                        NEXT
                        k = i: IF c = "!" THEN k = i + 1
                        IF n THEN
                            u = LTRIM$(RTRIM$(MID$(s, q + 2, n - q - 2)))
                            nest = INSTR(u, " "): IF nest THEN u = LEFT$(u, nest - 1)
                            IF LEFT$(u, 1) = "<" AND RIGHT$(u, 1) = ">" THEN u = MID$(u, 2, LEN(u) - 2)
                            t = pcMdInline(MID$(s, k + 1, q - k - 1), deep + 1): e = n + 1
                            IF c = "[" THEN t = pcMdLink(u, t)
                        END IF
                    END IF
                END IF
            CASE "<"
                q = INSTR(i, s, ">")
                IF q > 0 AND q < i + 2000 THEN
                    u = MID$(s, i + 1, q - i - 1)
                    IF LCASE$(LEFT$(u, 7)) = "http://" OR LCASE$(LEFT$(u, 8)) = "https://" THEN
                        IF INSTR(u, " ") = 0 THEN t = pcMdLink(u, PdfPlain(u)): e = q + 1
                    END IF
                    IF LCASE$(u) = "br" OR LCASE$(u) = "br/" OR LCASE$(u) = "br /" THEN t = "<br>": e = q + 1
                END IF
            CASE "&"
                IF LCASE$(MID$(s, i, 5)) = "&amp;" THEN t = "&amp;": e = i + 5
                IF LCASE$(MID$(s, i, 4)) = "&lt;" OR LCASE$(MID$(s, i, 4)) = "&gt;" THEN t = LCASE$(MID$(s, i, 4)): e = i + 4
                IF LCASE$(MID$(s, i, 6)) = "&quot;" THEN t = CHR$(34): e = i + 6
                IF LCASE$(MID$(s, i, 6)) = "&nbsp;" THEN t = pcUtf8Of(160): e = i + 6
            CASE CHR$(10)
                ' two spaces before the end of the line begin a new one; Thai goes on without a space
                e = i + 1
                IF RIGHT$(r, 2) = "  " THEN
                    r = RTRIM$(r): t = "<br>"
                ELSEIF MID$(s, i - 3, 1) = CHR$(224) AND INSTR(CHR$(184) + CHR$(185), MID$(s, i - 2, 1)) > 0 AND MID$(s, i + 1, 1) = CHR$(224) AND INSTR(CHR$(184) + CHR$(185), MID$(s, i + 2, 1)) > 0 AND i > 3 THEN
                    t = pcUtf8Of(&H200B)
                ELSE
                    r = RTRIM$(r): t = " "
                END IF
        END SELECT
        IF e = 0 THEN t = PdfPlain(c): e = i + 1
        r = r + t: i = e: st = i
    LOOP
    pcMdInline$ = r + MID$(s, st)
END FUNCTION

' t as a link to address u, or t alone when the address is not one to link to.
FUNCTION pcMdLink$ (u AS STRING, t AS STRING)
    IF LEN(u) = 0 OR pcMdSafe(u) = 0 THEN pcMdLink$ = t: EXIT FUNCTION
    pcMdLink$ = "<link=" + pcReplace(pcReplace(pcReplace(u, "&", "&amp;"), ">", "%3E"), CHR$(34), "%22") + "><color=#1f5fd0><u>" + t + "</u></color></link>"
END FUNCTION
