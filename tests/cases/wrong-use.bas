' What wrong use says. The program runs itself once for each, as a wrong use ends it.
'$IMPORT:'pagecraft_codes'
'$IMPORT:'pagecraft_forms'
'$IMPORT:'pagecraft_markdown'
'$IMPORT:'pagecraft_password'
'$IMPORT:'pagecraft_thai'
'$IMPORT:'pagecraft_data'
$CONSOLE:ONLY

DIM n AS LONG, t AS STRING, c AS LONG
IF LEN(COMMAND$) THEN Wrong VAL(COMMAND$): PRINT "nothing was wrong": SYSTEM
DO
    n = n + 1
    c = SHELL(CHR$(34) + COMMAND$(0) + CHR$(34) + STR$(n) + " > wrong.txt 2>&1")
    OPEN "wrong.txt" FOR BINARY AS #1: t = SPACE$(LOF(1)): GET #1, , t: CLOSE #1
    IF INSTR(t, "no more") THEN EXIT DO
    DO WHILE LEN(t) > 0 AND INSTR(CHR$(13) + CHR$(10), RIGHT$(t, 1)) > 0: t = LEFT$(t, LEN(t) - 1): LOOP
    PRINT LTRIM$(STR$(n)); " exit"; c; " "; t
LOOP

SUB Wrong (n AS LONG)
    DIM x(1 TO 2) AS DOUBLE, y(1 TO 2) AS DOUBLE, f AS LONG
    PdfNew "A5": PdfPage
    SELECT CASE n
        CASE 1: PdfPop
        CASE 2: PdfLineTo 1, 1
        CASE 3: PdfPolygon x(), y(), 3
        CASE 4: PdfAlpha 1.5
        CASE 5: PdfGradient "up", 0, 0, 0, 1, 1, 1
        CASE 6: PdfPattern "10?", 0, 0, 10, 10
        CASE 7: PdfDrawTemplate "none", 0, 0
        CASE 8: PdfTemplate "t": PdfTemplate "u"
        CASE 9: PdfTemplate "t": f = LEN(PdfData)
        CASE 10: PdfPageRotate 45
        CASE 11: PdfPageLabel "x"
        CASE 12: PdfColumns 200
        CASE 13: PdfTextLink 1, 1, "x", "#nowhere": f = LEN(PdfData)
        CASE 14: PdfAnchor "a": PdfAnchor "a"
        CASE 15: PdfHeading "h", 7
        CASE 16: PdfRich "<b>open"
        CASE 17: PdfRich "<i>a</b>"
        CASE 18: PdfRich "<blink>a</blink>"
        CASE 19: PdfRich "a <"
        CASE 20: PdfItem "no list"
        CASE 21: PdfCell "no table"
        CASE 22: PdfTable "10,10": PdfCell "a", 3
        CASE 23: PdfTable "10,10": PdfCell "a", 1, 1, "purple"
        CASE 24: PdfChart "", "a|b": PdfChartSeries "s", "1|2|3"
        CASE 25: PdfChart "", "a|b": PdfChartSeries "s", "1|x"
        CASE 26: PdfChart "", "a": PdfChartSeries "s", "1": PdfChartDraw "bubble", 0, 0, 50, 50
        CASE 27: PdfChart "", "a": PdfChartSeries "s", "-1": PdfChartDraw "pie", 0, 0, 50, 50
        CASE 28: PdfAttach "no such file.txt"
        CASE 29: PdfFieldText "a", 0, 0, 10, 5: PdfFieldText "a", 0, 10, 10, 5
        CASE 30: PdfFieldChoice "a", 0, 0, 10, 5, "x|y", "z"
        CASE 31: PdfFieldText "a", 0, 0, 10, 5, "me", "password"
        CASE 32: PdfPassword "รหัส"
        CASE 33: PdfPassword "user", "", "print"
        CASE 34: PdfLanguage "not a language"
        CASE 35: PdfQr STRING$(8000, "x"), 0, 0, 50
        CASE 36: PdfQr "x", 0, 0, 50, "Z"
        CASE 37: PdfBarcode "ean13", "8851234567890", 0, 0, 50, 20
        CASE 38: PdfBarcode "morse", "sos", 0, 0, 50, 20
        CASE 39: f = DF_ParseCSV("a,b" + CHR$(10) + "x,2"): PdfFrame f, "c"
        CASE 40: f = DF_ParseCSV("a,b" + CHR$(10) + "x,2"): PdfFrameChart f, "bar", "b", "a", 0, 0, 50, 50
        CASE 41: PdfImageData "", 0, 0
        CASE 42: PdfImageData "GIF89a", 0, 0
        CASE ELSE: PRINT "no more": SYSTEM
    END SELECT
END SUB
