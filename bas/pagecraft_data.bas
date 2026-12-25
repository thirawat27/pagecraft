'===============================================================================
' pagecraft_data ('$IMPORT:'pagecraft_data')
'===============================================================================
' Tables and charts of pagecraft from the frames of the dataframe package:
'
'   '$IMPORT:'pagecraft_data'
'   sales& = DF_ReadCSV("sales.csv")
'   PdfPage
'   PdfFrame sales&
'   PdfFrameChart sales&, "bar", "month", "north, south", 15, 150, 180, 70
'   PdfSave "sales.pdf"
'
' It is a module of its own so that programs without frames do not carry dataframe.
'===============================================================================

'$IMPORT:'pagecraft_charts'
'$IMPORT:'dataframe'

' Writes a frame as a table at the cursor, over as many pages as it needs, with the names of
' the columns in bold as its header row. cols: which columns, "name, price" ("" for all).
' widths: as for PdfTable; "" makes every column as wide as its text. Numbers are on the
' right. foot: the row at the end of the table on every page, as for PdfTableFoot
' ("Total|{total}"). decimals: 0 to 6 writes the columns whose numbers have fractions with that
' many decimals and commas between the thousands (1,234.50); -1 as they are in the frame.
SUB PdfFrame (df AS LONG, OPTIONAL cols AS STRING = "", OPTIONAL widths AS STRING = "", OPTIONAL foot AS STRING = "", OPTIONAL decimals AS LONG = -1)
    REDIM col(0) AS STRING, wide(0) AS DOUBLE, dec(0) AS LONG
    DIM n AS LONG, i AS LONG, r AS LONG, s AS STRING, how AS STRING, w AS STRING, sum AS DOUBLE, avail AS DOUBLE, least AS DOUBLE, t AS DOUBLE
    DIM kf AS LONG, bold AS LONG, syn AS LONG
    pcNeedPage
    n = pcFrameCols(df, cols, col())
    IF n > 64 THEN pcFail "PdfFrame: more than 64 columns"
    IF decimals < -1 OR decimals > 6 THEN pcFail "PdfFrame: 0 to 6 decimals, or -1, not" + STR$(decimals)
    kf = pcgFont: bold = pcFaceOf(kf, 1, syn)
    REDIM wide(n) AS DOUBLE, dec(n) AS LONG
    FOR i = 1 TO n
        dec(i) = -1
        IF decimals >= 0 AND DF_Type(df, col(i)) = "number" THEN
            FOR r = 0 TO DF_Rows(df) - 1
                IF INSTR(DF_GetText(df, r, col(i)), ".") THEN dec(i) = decimals: EXIT FOR
            NEXT
        END IF
        IF i > 1 THEN how = how + ","
        IF DF_Type(df, col(i)) = "number" THEN how = how + "right" ELSE how = how + "left"
    NEXT
    w = widths
    IF LEN(w) = 0 THEN
        FOR i = 1 TO n
            pcgFont = bold: wide(i) = pcWidthPt(col(i)): pcgFont = kf
            FOR r = 0 TO DF_Rows(df) - 1
                ' (only a longer text can be wider by much: the others are not measured)
                s = pcFrameText(df, r, col(i), dec(i))
                IF LEN(s) * pcgSize > wide(i) THEN t = pcWidthPt(s): IF t > wide(i) THEN wide(i) = t
            NEXT
            wide(i) = wide(i) + 2 * pcgTbPad + 1: sum = sum + wide(i)
        NEXT
        avail = pcPrintW: least = avail / n / 3
        FOR i = 1 TO n
            IF i > 1 THEN w = w + ","
            IF sum <= avail THEN
                w = w + pcF(wide(i) / pcgK)
            ELSE
                IF wide(i) < least THEN wide(i) = least
                w = w + pcF(wide(i)) + "*"
            END IF
        NEXT
    END IF
    PdfTable w, how
    FOR i = 1 TO n: PdfCell col(i), 1, 1, "bold": NEXT
    PdfRowEnd "header"
    IF LEN(foot) THEN PdfTableFoot foot, "bold;fill=header"
    FOR r = 0 TO DF_Rows(df) - 1
        s = ""
        FOR i = 1 TO n
            IF i > 1 THEN s = s + "|"
            ' "|" parts the cells of a row: one in a text is written as a broken bar
            s = s + pcReplace(pcFrameText(df, r, col(i), dec(i)), "|", pcUtf8Of(166))
        NEXT
        PdfRow s
    NEXT
    PdfTableEnd
END SUB

' Draws a chart of a frame in the box at (x, y), w wide and h high: kind as for PdfChartDraw,
' xCol the column with the names under it, yCols the columns with the numbers ("north, south").
SUB PdfFrameChart (df AS LONG, kind AS STRING, xCol AS STRING, yCols AS STRING, x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, OPTIONAL title AS STRING = "", OPTIONAL options AS STRING = "")
    REDIM col(0) AS STRING
    DIM n AS LONG, i AS LONG, r AS LONG, s AS STRING
    IF DF_Rows(df) = 0 THEN pcFail "PdfFrameChart: the frame has no rows"
    FOR r = 0 TO DF_Rows(df) - 1
        IF r THEN s = s + "|"
        s = s + pcReplace(DF_GetText(df, r, xCol), "|", pcUtf8Of(166))
    NEXT
    PdfChart title, s
    n = pcFrameCols(df, yCols, col())
    FOR i = 1 TO n
        IF DF_Type(df, col(i)) <> "number" THEN pcFail "PdfFrameChart: the column " + col(i) + " has no numbers"
        s = ""
        FOR r = 0 TO DF_Rows(df) - 1
            IF r THEN s = s + "|"
            s = s + DF_GetText(df, r, col(i))
        NEXT
        PdfChartSeries col(i), s
    NEXT
    PdfChartDraw kind, x, y, w, h, options
END SUB

' A cell as text; dec 0 or more: a number with that many decimals and commas.
FUNCTION pcFrameText$ (df AS LONG, r AS LONG, c AS STRING, dec AS LONG)
    pcFrameText$ = DF_GetText(df, r, c)
    IF dec >= 0 THEN IF DF_IsNA(df, r, c) = 0 THEN pcFrameText$ = pcNumber(DF_Get(df, r, c), dec, -1)
END FUNCTION

' The names in cols (all of the frame when it is ""), in col(1 TO the result).
FUNCTION pcFrameCols& (df AS LONG, cols AS STRING, col() AS STRING)
    DIM n AS LONG, i AS LONG, k AS LONG
    IF LEN(LTRIM$(cols)) THEN
        n = pcSplit(cols, ",", col())
        FOR i = 1 TO n
            col(i) = LTRIM$(RTRIM$(col(i)))
            FOR k = 0 TO DF_Cols(df) - 1
                IF DF_Name(df, k) = col(i) THEN EXIT FOR
            NEXT
            IF k = DF_Cols(df) THEN pcFail "PdfFrame: the frame has no column " + col(i)
        NEXT
    ELSE
        n = DF_Cols(df)
        REDIM col(n) AS STRING
        FOR i = 1 TO n: col(i) = DF_Name(df, i - 1): NEXT
    END IF
    IF n = 0 THEN pcFail "PdfFrame: the frame has no columns"
    pcFrameCols& = n
END FUNCTION
