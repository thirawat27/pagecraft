'===============================================================================
' pagecraft_charts ('$IMPORT:'pagecraft_charts')
'===============================================================================
' Charts drawn as shapes on the pages of pagecraft: bar, stacked, line, pie, donut.
'
'   '$IMPORT:'pagecraft_charts'
'   PdfPage
'   PdfChart "Sales", "Jan|Feb|Mar"
'   PdfChartSeries "north", "12|19|8"
'   PdfChartDraw "bar", 15, 40, 120, 60, "values"
'   PdfSave "chart.pdf"
'
' It is a module of its own so that programs without charts compile faster.
' pagecraft_data has it too.
'===============================================================================

$LET PAGECRAFT_CHARTS = 1

'$IMPORT:'pagecraft'

' charts
DIM SHARED pcgChTitle AS STRING, pcgChN AS LONG, pcgChS AS LONG
REDIM SHARED pcgChCat(0) AS STRING, pcgChName(0) AS STRING, pcgChVal(0) AS STRING

' What a new document begins with.
SUB pcChartNew
    pcgChTitle = "": pcgChN = 0: pcgChS = 0
END SUB

'-------------------------------------------------------------------------------
' Charts
'-------------------------------------------------------------------------------

' Starts a chart: its title ("" for none) and the names of its columns, points or slices,
' separated by "|". PdfChartSeries gives the numbers and PdfChartDraw draws it.
SUB PdfChart (title AS STRING, names AS STRING)
    pcNeed
    pcgChTitle = title: pcgChS = 0
    pcgChN = pcSplit(names, "|", pcgChCat())
    IF pcgChN > 1000 THEN pcFail "PdfChart: more than 1000 names"
END SUB

' A series of the chart: its name, and a number for each name of the chart, separated by "|"
' (or by commas). An empty place is a number that is not known. Up to 8 series.
SUB PdfChartSeries (seriesName AS STRING, numbers AS STRING)
    REDIM parts(0) AS STRING
    DIM n AS LONG, i AS LONG, s AS STRING
    pcNeed
    IF pcgChN = 0 THEN pcFail "PdfChartSeries: PdfChart first"
    IF pcgChS = 8 THEN pcFail "PdfChartSeries: more than 8 series"
    IF INSTR(numbers, "|") THEN n = pcSplit(numbers, "|", parts()) ELSE n = pcSplit(numbers, ",", parts())
    IF n > pcgChN THEN pcFail "PdfChartSeries: " + pcI(n) + " numbers for " + pcI(pcgChN) + " names"
    FOR i = 1 TO n
        s = LTRIM$(RTRIM$(parts(i)))
        IF LEN(s) > 0 AND pcIsNumber(s) = 0 THEN pcFail "PdfChartSeries: not a number: " + s
    NEXT
    pcgChS = pcgChS + 1
    REDIM _PRESERVE pcgChName(pcgChS) AS STRING, pcgChVal(pcgChS) AS STRING
    pcgChName(pcgChS) = seriesName
    s = ""
    ' 9 bytes for each: is it known, and the number
    FOR i = 1 TO pcgChN
        IF i <= n THEN
            IF LEN(LTRIM$(parts(i))) THEN s = s + CHR$(1) + MKD$(VAL(LTRIM$(RTRIM$(parts(i))))): _CONTINUE
        END IF
        s = s + CHR$(0) + MKD$(0)
    NEXT
    pcgChVal(pcgChS) = s
END SUB

' Is s a number as BASIC writes it (-1.5, 2E+10)?
FUNCTION pcIsNumber& (s AS STRING)
    DIM i AS LONG, c AS LONG, digits AS LONG, dot AS LONG, ex AS LONG
    pcIsNumber& = 0
    IF LEN(s) > 40 THEN EXIT FUNCTION
    FOR i = 1 TO LEN(s)
        c = ASC(s, i)
        SELECT CASE c
            CASE 48 TO 57: digits = digits + 1
            CASE 43, 45
                IF i > 1 THEN IF i <> ex + 1 THEN EXIT FUNCTION
            CASE 46
                IF dot OR ex THEN EXIT FUNCTION
                dot = -1
            CASE 69, 101, 68, 100
                IF ex > 0 OR digits = 0 THEN EXIT FUNCTION
                ex = i: digits = 0
            CASE ELSE: EXIT FUNCTION
        END SELECT
    NEXT
    pcIsNumber& = (digits > 0)
    IF ex THEN IF ABS(VAL(MID$(s, ex + 1))) > 200 THEN pcIsNumber& = 0
END FUNCTION

' The number of series k at place i; known is 0 when there is none.
FUNCTION pcChartAt# (k AS LONG, i AS LONG, known AS LONG)
    known = ASC(pcgChVal(k), i * 9 - 8)
    pcChartAt# = CVD(MID$(pcgChVal(k), i * 9 - 7, 8))
END FUNCTION

' The colour of series (or slice) k: eight that people who see few colours can tell apart next
' to each other, then greys.
FUNCTION pcChartCol$ (k AS LONG)
    DIM s AS STRING
    s = "257de0f4723000b894f2a600ee7fac008a176a4ce2ec4647"
    IF k <= 8 THEN
        pcChartCol$ = pcColorOf("#" + MID$(s, k * 6 - 5, 6), "PdfChart")
    ELSE
        pcChartCol$ = pcN(0.45 + ((k - 9) MOD 4) * 0.13) + " " + pcN(0.45 + ((k - 9) MOD 4) * 0.13) + " " + pcN(0.45 + ((k - 9) MOD 4) * 0.13)
    END IF
END FUNCTION

' Draws the chart in the box at (x, y), w wide and h high, with the font and size of this
' moment. kind: "bar", "stacked", "line", "pie" or "donut". options, separated by ";": values
' (the numbers beside the marks), nolegend, min=0, max=100 (the ends of the scale), unit=%
' (after every number).
SUB PdfChartDraw (kind AS STRING, x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, OPTIONAL options AS STRING = "")
    REDIM parts(0) AS STRING
    DIM i AS LONG, n AS LONG, o AS STRING, v AS STRING, p AS LONG, showV AS LONG, noLeg AS LONG
    DIM minOn AS LONG, maxOn AS LONG, vMin AS DOUBLE, vMax AS DOUBLE, unit AS STRING
    DIM x0 AS DOUBLE, y0 AS DOUBLE, x1 AS DOUBLE, y1 AS DOUBLE, k AS STRING
    DIM kf AS LONG, ks AS DOUBLE, kc AS STRING, ka AS LONG, kfc AS STRING, klc AS STRING, klw AS DOUBLE, kd AS STRING, kg AS LONG, ky AS LONG, kcp AS STRING, syn AS LONG
    pcNeedPage
    IF pcgChS = 0 THEN pcFail "PdfChartDraw: PdfChart and PdfChartSeries first"
    IF w <= 0 OR h <= 0 THEN pcFail "PdfChartDraw: the chart needs a width and a height"
    n = pcSplit(options, ";", parts())
    FOR i = 1 TO n
        o = LTRIM$(RTRIM$(parts(i))): v = "": p = INSTR(o, "=")
        IF p THEN v = LTRIM$(MID$(o, p + 1)): o = RTRIM$(LEFT$(o, p - 1))
        SELECT CASE LCASE$(o)
            CASE ""
            CASE "values": showV = -1
            CASE "nolegend": noLeg = -1
            CASE "min", "max"
                IF pcIsNumber(v) = 0 THEN pcFail "PdfChartDraw: not a number: " + parts(i)
                IF LCASE$(o) = "min" THEN minOn = -1: vMin = VAL(v) ELSE maxOn = -1: vMax = VAL(v)
            CASE "unit": unit = MID$(parts(i), INSTR(parts(i), "=") + 1)
            CASE ELSE: pcFail "PdfChartDraw: not an option: " + parts(i)
        END SELECT
    NEXT
    kf = pcgFont: ks = pcgSize: kc = pcgTextCol: ka = pcgAlign: kfc = pcgFillCol: klc = pcgLineCol: klw = pcgLW: kd = pcgDash: kg = pcgGrad: ky = pcgSyn: kcp = pcgCap
    pcgGrad = 0: pcgDash = ""
    x0 = x * pcgK: y0 = y * pcgK: x1 = x0 + w * pcgK: y1 = y0 + h * pcgK
    IF LEN(pcgChTitle) THEN
        pcgFont = pcFaceOf(kf, 1, syn): pcgSyn = syn: pcgSize = ks * 1.15
        pcDrawLine x0, y0, 0, pcgChTitle, 0, -1
        y0 = y0 + pcLineH * 1.15
        pcgFont = kf: pcgSize = ks: pcgSyn = ky
    END IF
    k = LCASE$(LTRIM$(RTRIM$(kind)))
    SELECT CASE k
        CASE "bar", "stacked", "line"
            IF pcgChS > 1 AND noLeg = 0 THEN y0 = pcChartLegend(x0, y0, x1)
            pcChartAxes k, x0, y0, x1, y1, showV, minOn, vMin, maxOn, vMax, unit
        CASE "pie", "donut": pcChartPie k, x0, y0, x1, y1, showV, noLeg, unit
        CASE ELSE: pcFail "PdfChartDraw: bar, stacked, line, pie or donut, not " + kind
    END SELECT
    pcgFont = kf: pcgSize = ks: pcgTextCol = kc: pcgAlign = ka: pcgFillCol = kfc: pcgLineCol = klc: pcgLW = klw: pcgDash = kd: pcgGrad = kg: pcgSyn = ky: pcgCap = kcp
END SUB

' The names of the series with their colours, in rows from y0 down; the place under them.
FUNCTION pcChartLegend# (x0 AS DOUBLE, y0 AS DOUBLE, x1 AS DOUBLE)
    DIM i AS LONG, x AS DOUBLE, y AS DOUBLE, w AS DOUBLE
    x = x0: y = y0
    FOR i = 1 TO pcgChS
        w = pcWidthPt(pcgChName(i)) + pcgSize * 1.2
        IF x > x0 AND x + w > x1 THEN x = x0: y = y + pcLineH
        pcSetFill pcChartCol(i)
        pcOp pcN(x) + " " + pcN(pcPY(y + pcLineH / 2 + pcgSize * 0.35)) + " " + pcN(pcgSize * 0.7) + " " + pcN(pcgSize * 0.7) + " re f"
        pcDrawLine x + pcgSize, y, 0, pcgChName(i), 0, -1
        x = x + w + pcgSize
    NEXT
    pcChartLegend# = y + pcLineH * 1.3
END FUNCTION

' A bar from the line at y0 (its square end) to y1, both from the top, with round corners there.
SUB pcChartBar (x AS DOUBLE, w AS DOUBLE, y0 AS DOUBLE, y1 AS DOUBLE, col AS STRING, round AS LONG)
    DIM r AS DOUBLE, d AS DOUBLE, a AS DOUBLE, b AS DOUBLE, k AS DOUBLE
    IF ABS(y1 - y0) < 0.01 THEN EXIT SUB
    pcSetFill col
    a = pcPY(y0): b = pcPY(y1)
    r = 3
    IF r > w / 3 THEN r = w / 3
    IF r > ABS(b - a) THEN r = ABS(b - a)
    IF round = 0 THEN r = 0
    IF b < a THEN d = -r ELSE d = r
    k = 0.4477152502
    IF r = 0 THEN
        IF b < a THEN k = b ELSE k = a
        pcOp pcN(x) + " " + pcN(k) + " " + pcN(w) + " " + pcN(ABS(b - a)) + " re f"
    ELSE
        pcOp pcN(x) + " " + pcN(a) + " m " + pcN(x) + " " + pcN(b - d) + " l " + pcN(x) + " " + pcN(b - d * k) + " " + pcN(x + r * k) + " " + pcN(b) + " " + pcN(x + r) + " " + pcN(b) + " c"
        pcOp pcN(x + w - r) + " " + pcN(b) + " l " + pcN(x + w - r * k) + " " + pcN(b) + " " + pcN(x + w) + " " + pcN(b - d * k) + " " + pcN(x + w) + " " + pcN(b - d) + " c " + pcN(x + w) + " " + pcN(a) + " l h f"
    END IF
END SUB

' The decimals a number needs, 4 at most.
FUNCTION pcDecimals& (v AS DOUBLE)
    DIM d AS LONG, m AS DOUBLE
    m = 1
    FOR d = 0 TO 3
        IF ABS(v * m - INT(v * m + 0.5)) < 0.0000001 * (1 + ABS(v * m)) THEN EXIT FOR
        m = m * 10
    NEXT
    pcDecimals& = d
END FUNCTION

' Bars, stacked bars and lines, with their scale, between the points (x0, y0) and (x1, y1).
SUB pcChartAxes (kind AS STRING, x0 AS DOUBLE, y0 AS DOUBLE, x1 AS DOUBLE, y1 AS DOUBLE, showV AS LONG, minOn AS LONG, vMin AS DOUBLE, maxOn AS LONG, vMax AS DOUBLE, unit AS STRING)
    DIM i AS LONG, k AS LONG, v AS DOUBLE, known AS LONG, lo AS DOUBLE, hi AS DOUBLE, up AS DOUBLE, down AS DOUBLE, st AS DOUBLE, m AS DOUBLE
    DIM t AS LONG, t0 AS LONG, t1 AS LONG, d AS LONG, s AS STRING, lw AS DOUBLE, px AS DOUBLE, py AS DOUBLE, slot AS DOUBLE, bw AS DOUBLE, gap AS DOUBLE
    DIM sc AS DOUBLE, base0 AS DOUBLE, lh AS DOUBLE, ink AS STRING, soft AS STRING, most AS DOUBLE, every AS LONG, rows AS LONG, j AS LONG, dd AS LONG, on0 AS LONG
    DIM ty AS DOUBLE, tl AS DOUBLE, q AS DOUBLE, ks AS DOUBLE, vw AS DOUBLE
    ks = pcgSize
    ink = pcgTextCol: soft = "0.4 0.4 0.4": lh = pcLineH
    ' the ends of the scale
    lo = 1E+300: hi = -1E+300
    FOR i = 1 TO pcgChN
        up = 0: down = 0
        FOR k = 1 TO pcgChS
            v = pcChartAt(k, i, known)
            IF known THEN
                IF kind = "stacked" THEN
                    IF v > 0 THEN up = up + v ELSE down = down + v
                ELSE
                    IF v > hi THEN hi = v
                    IF v < lo THEN lo = v
                END IF
                IF pcDecimals(v) > dd THEN dd = pcDecimals(v)
                tl = pcWidthPt(pcNumber(v, pcDecimals(v), -1) + unit)
                IF tl > vw THEN vw = tl
            END IF
        NEXT
        IF kind = "stacked" THEN
            IF up > hi THEN hi = up
            IF down < lo THEN lo = down
        END IF
    NEXT
    IF hi < lo THEN lo = 0: hi = 1
    ' bars begin at 0; lines too, unless min says otherwise
    IF lo > 0 THEN lo = 0
    IF hi < 0 THEN hi = 0
    IF minOn THEN lo = vMin
    IF maxOn THEN hi = vMax
    IF hi <= lo THEN hi = lo + 1
    ' steps of 1, 2 or 5 and noughts
    m = 10 ^ INT(LOG((hi - lo) / 5) / LOG(10))
    st = m
    IF (hi - lo) / st > 5.01 THEN st = m * 2
    IF (hi - lo) / st > 5.01 THEN st = m * 5
    IF (hi - lo) / st > 5.01 THEN st = m * 10
    IF minOn = 0 THEN lo = INT(lo / st + 0.000001) * st
    IF maxOn = 0 THEN hi = -INT(-hi / st + 0.000001) * st
    t0 = -INT(-lo / st + 0.000001): t1 = INT(hi / st + 0.000001)
    d = pcDecimals(st)
    IF st < 0.0001 THEN d = 6
    FOR t = t0 TO t1
        tl = pcWidthPt(pcNumber(t * st, d, -1) + unit)
        IF tl > lw THEN lw = tl
    NEXT
    px = x0 + lw + pcgSize * 0.6
    slot = (x1 - px) / pcgChN
    IF slot <= 0 THEN pcFail "PdfChartDraw: the chart is too narrow"
    ' the names under the scale: on one line, wrapped, or not every one of them
    FOR i = 1 TO pcgChN
        v = pcWidthPt(pcgChCat(i))
        IF v > most THEN most = v
    NEXT
    every = 1: rows = 1
    IF most > slot - pcgSize * 0.4 THEN
        IF slot >= pcgSize * 4 THEN
            FOR i = 1 TO pcgChN
                pcWrap pcgChCat(i), slot - pcgSize * 0.4
                IF pcgLineN > rows THEN rows = pcgLineN
            NEXT
            IF rows > 3 THEN rows = 3
        ELSE
            every = -INT(-(most + pcgSize * 0.8) / slot)
        END IF
    END IF
    ' room above for the number on the highest mark
    ty = y0
    IF showV THEN ty = ty + lh ELSE ty = ty + lh / 2
    py = y1 - rows * lh - pcgSize * 0.3
    ' and below for the one under a bar that hangs
    IF showV <> 0 AND lo < 0 AND kind = "bar" THEN py = py - lh
    IF py - ty < pcgSize THEN pcFail "PdfChartDraw: the chart is too low"
    sc = (py - ty) / (hi - lo)
    ' the scale
    pcgLineCol = "0.86 0.86 0.86": pcgLW = 0.5: pcgTextCol = soft
    FOR t = t0 TO t1
        q = py - (t * st - lo) * sc
        IF t = 0 THEN s = "0" ELSE s = pcNumber(t * st, d, -1) + unit
        pcDrawLine x0, q - lh / 2, lw, s, 2, -1
        pcSetStroke
        pcOp pcN(px) + " " + pcN(pcPY(q)) + " m " + pcN(x1) + " " + pcN(pcPY(q)) + " l S"
    NEXT
    FOR i = 1 TO pcgChN STEP every
        IF every = 1 THEN
            pcWrap pcgChCat(i), slot - pcgSize * 0.4
            FOR j = 1 TO pcgLineN
                IF j <= rows THEN s = pcgLine(j): pcDrawLine px + (i - 1) * slot, y1 - rows * lh + (j - 1) * lh, slot, s, 1, -1
            NEXT
        ELSE
            pcDrawLine px + (i - 1) * slot, y1 - rows * lh, slot, pcgChCat(i), 1, -1
        END IF
    NEXT
    pcgTextCol = ink
    ' where bars begin: at 0, or at the end of the scale that is nearest to it
    base0 = py + lo * sc
    IF base0 > py THEN base0 = py
    IF base0 < ty THEN base0 = ty
    IF kind = "line" THEN
        pcgLW = 1.5: pcgCap = "1 J 1 j": pcgCapUsed = -1
        FOR k = 1 TO pcgChS
            pcgLineCol = pcChartCol(k): on0 = 0: s = ""
            FOR i = 1 TO pcgChN
                v = pcChartAt(k, i, known)
                IF known THEN
                    s = s + pcN(px + (i - 0.5) * slot) + " " + pcN(pcPY(pcChartY(v, lo, hi, py, sc)))
                    IF on0 THEN s = s + " l " ELSE s = s + " m "
                END IF
                on0 = known
            NEXT
            pcSetStroke
            IF LEN(s) THEN pcOp s + "S"
        NEXT
        ' dots on the points, with a white ring around them, when there is room
        FOR k = 1 TO pcgChS
            FOR i = 1 TO pcgChN
                v = pcChartAt(k, i, known)
                IF known THEN
                    q = pcChartY(v, lo, hi, py, sc)
                    IF slot >= 14 OR pcgChN = 1 THEN
                        pcgFillCol = "1 1 1": PdfCircle (px + (i - 0.5) * slot) / pcgK, q / pcgK, 3.6 / pcgK, "fill"
                        pcgFillCol = pcChartCol(k): PdfCircle (px + (i - 0.5) * slot) / pcgK, q / pcgK, 2.6 / pcgK, "fill"
                    END IF
                    IF showV THEN pcDrawLine px + (i - 1) * slot, q - lh - 3, slot, pcNumber(v, pcDecimals(v), -1) + unit, 1, -1
                END IF
            NEXT
        NEXT
    ELSE
        j = pcgChS
        IF kind = "stacked" THEN j = 1
        gap = 1.2
        bw = (slot * 0.72 - (j - 1) * gap) / j
        IF bw > 28 THEN bw = 28
        IF bw < 0.5 THEN bw = 0.5: gap = 0
        ' the numbers on bars that stand side by side are smaller when they do not fit there
        m = bw + gap: IF pcgChS = 1 THEN m = slot * 0.95
        IF kind = "bar" AND vw > m THEN pcgSize = pcgSize * m / vw
        IF pcgSize < ks * 0.6 THEN pcgSize = ks * 0.6
        lh = pcLineH
        FOR i = 1 TO pcgChN
            q = px + (i - 0.5) * slot - (j * bw + (j - 1) * gap) / 2
            up = 0: down = 0
            FOR k = 1 TO pcgChS
                v = pcChartAt(k, i, known)
                IF kind = "bar" THEN
                    IF known THEN
                        tl = pcChartY(v, lo, hi, py, sc)
                        pcChartBar q + (k - 1) * (bw + gap), bw, base0, tl, pcChartCol(k), -1
                        IF showV THEN
                            IF v < 0 THEN tl = tl + 1 ELSE tl = tl - lh
                            pcDrawLine q + (k - 1) * (bw + gap), tl, bw, pcNumber(v, pcDecimals(v), -1) + unit, 1, -1
                        END IF
                    END IF
                ELSEIF known <> 0 AND v <> 0 THEN
                    ' a thin white line parts a piece from the one it stands on
                    IF v > 0 THEN
                        tl = pcChartY(up, lo, hi, py, sc): up = up + v: m = pcChartY(up, lo, hi, py, sc)
                        IF up > v AND tl - m > gap * 2 THEN tl = tl - gap
                    ELSE
                        tl = pcChartY(down, lo, hi, py, sc): down = down + v: m = pcChartY(down, lo, hi, py, sc)
                        IF down < v AND m - tl > gap * 2 THEN tl = tl + gap
                    END IF
                    pcChartBar q, bw, tl, m, pcChartCol(k), 0
                END IF
            NEXT
            IF kind = "stacked" AND showV <> 0 AND up > 0 THEN pcDrawLine q, pcChartY(up, lo, hi, py, sc) - lh, bw, pcNumber(up, dd, -1) + unit, 1, -1
        NEXT
        pcgSize = ks
    END IF
    ' the line where bars begin, over their ends
    pcgLineCol = "0.45 0.45 0.45": pcgLW = 0.7
    pcSetStroke
    pcOp pcN(px) + " " + pcN(pcPY(base0)) + " m " + pcN(x1) + " " + pcN(pcPY(base0)) + " l S"
END SUB

' Where a number is on the scale (points from the top), kept inside it.
FUNCTION pcChartY# (v AS DOUBLE, lo AS DOUBLE, hi AS DOUBLE, py AS DOUBLE, sc AS DOUBLE)
    IF v < lo THEN pcChartY# = py: EXIT FUNCTION
    IF v > hi THEN pcChartY# = py - (hi - lo) * sc: EXIT FUNCTION
    pcChartY# = py - (v - lo) * sc
END FUNCTION

' A pie of the first series: slices with the clock from the top, and their names beside it.
SUB pcChartPie (kind AS STRING, x0 AS DOUBLE, y0 AS DOUBLE, x1 AS DOUBLE, y1 AS DOUBLE, showV AS LONG, noLeg AS LONG, unit AS STRING)
    DIM i AS LONG, v AS DOUBLE, known AS LONG, sum AS DOUBLE, r AS DOUBLE, cx AS DOUBLE, cy AS DOUBLE, a AS DOUBLE, b AS DOUBLE
    DIM lw AS DOUBLE, ty AS DOUBLE, s AS STRING, dd AS LONG, slices AS LONG, vw AS DOUBLE
    IF pcgChS > 1 THEN pcFail "PdfChartDraw: a pie shows one series, not" + STR$(pcgChS)
    FOR i = 1 TO pcgChN
        v = pcChartAt(1, i, known)
        IF v < 0 THEN pcFail "PdfChartDraw: a pie has no slice for" + STR$(v)
        sum = sum + v
        IF v > 0 THEN slices = slices + 1
        IF pcDecimals(v) > dd THEN dd = pcDecimals(v)
        IF pcWidthPt(pcgChCat(i)) > lw THEN lw = pcWidthPt(pcgChCat(i))
        s = pcNumber(v, pcDecimals(v), -1) + unit
        IF pcWidthPt(s) > vw THEN vw = pcWidthPt(s)
    NEXT
    ' the names and shares are on the right
    vw = vw + pcgSize: IF showV = 0 THEN vw = 0
    lw = lw + pcgSize * 2.6 + pcWidthPt("100.0%") + vw
    IF noLeg THEN lw = 0
    r = (x1 - x0 - lw) / 2
    IF r > (y1 - y0) / 2 THEN r = (y1 - y0) / 2
    IF r < pcgSize THEN pcFail "PdfChartDraw: the chart is too small"
    cx = x0 + r: cy = (y0 + y1) / 2
    IF sum <= 0 THEN
        pcgFillCol = "0.9 0.9 0.9": PdfCircle cx / pcgK, cy / pcgK, r / pcgK, "fill"
    ELSE
        pcgLineCol = "1 1 1": pcgLW = 1.2: pcgCap = "0 J 1 j": pcgCapUsed = -1
        a = 90
        FOR i = 1 TO pcgChN
            v = pcChartAt(1, i, known)
            IF v > 0 THEN
                b = a - v / sum * 360
                pcgFillCol = pcChartCol(i)
                IF slices = 1 THEN
                    PdfCircle cx / pcgK, cy / pcgK, r / pcgK, "fill"
                ELSE
                    PdfPie cx / pcgK, cy / pcgK, r / pcgK, a, b, "both"
                END IF
                a = b
            END IF
        NEXT
    END IF
    IF kind = "donut" THEN pcgFillCol = "1 1 1": PdfCircle cx / pcgK, cy / pcgK, r * 0.58 / pcgK, "fill"
    IF noLeg THEN EXIT SUB
    ty = cy - pcgChN * pcLineH / 2
    IF ty < y0 THEN ty = y0
    x0 = cx + r + pcgSize * 1.4
    lw = lw - pcgSize * 1.4 - vw
    FOR i = 1 TO pcgChN
        v = pcChartAt(1, i, known)
        pcSetFill pcChartCol(i)
        pcOp pcN(x0) + " " + pcN(pcPY(ty + pcLineH / 2 + pcgSize * 0.35)) + " " + pcN(pcgSize * 0.7) + " " + pcN(pcgSize * 0.7) + " re f"
        pcDrawLine x0 + pcgSize, ty, 0, pcgChCat(i), 0, -1
        IF sum > 0 THEN pcDrawLine x0, ty, lw, pcNumber(v / sum * 100, 1, 0) + "%", 2, -1
        IF showV THEN pcDrawLine x0, ty, lw + vw, pcNumber(v, dd, -1) + unit, 2, -1
        ty = ty + pcLineH
    NEXT
END SUB
