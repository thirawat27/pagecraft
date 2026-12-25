'===============================================================================
' pagecraft_forms ('$IMPORT:'pagecraft_forms')
'===============================================================================
' Fields to fill in on the screen, notes and attached files, for pagecraft:
'
'   '$IMPORT:'pagecraft_forms'
'   PdfPage
'   PdfFieldText "name", 50, 40, 80, 7
'   PdfFieldTick "agree", 50, 50, 5
'   PdfFieldChoice "size", 50, 60, 40, 7, "S|M|L", "M"
'   PdfNote 135, 40, "Your full name"
'   PdfAttach "prices.csv"
'   PdfSave "form.pdf"
'
' It is a module of its own so that programs without forms compile faster.
'===============================================================================

$LET PAGECRAFT_FORMS = 1

'$IMPORT:'pagecraft'

' attachments, notes and form fields
DIM SHARED pcgAtN AS LONG, pcgNoN AS LONG, pcgFdN AS LONG
REDIM SHARED pcgAtName(0) AS STRING, pcgAtData(0) AS STRING, pcgAtDesc(0) AS STRING
REDIM SHARED pcgNoPage(0) AS LONG, pcgNoBody(0) AS STRING
REDIM SHARED pcgFdPage(0) AS LONG, pcgFdName(0) AS STRING, pcgFdSum(0) AS LONG, pcgFdKind(0) AS LONG, pcgFdBody(0) AS STRING, pcgFdRect(0) AS STRING
REDIM SHARED pcgFdW(0) AS DOUBLE, pcgFdH(0) AS DOUBLE, pcgFdOn(0) AS STRING, pcgFdOff(0) AS STRING, pcgFdVal(0) AS STRING, pcgFdSet(0) AS LONG
DIM SHARED pcgNoObj AS LONG, pcgFdObj AS LONG, pcgAtObj AS LONG ' their numbers in the file

'-------------------------------------------------------------------------------
' Attachments, notes and form fields
'-------------------------------------------------------------------------------

' Puts a file into the document, as readers list attachments. attName: its name there (that of
' the file when left out); about: a line about it.
SUB PdfAttach (fpath AS STRING, OPTIONAL attName AS STRING = "", OPTIONAL about AS STRING = "")
    DIM n AS STRING, i AS LONG
    pcNeed
    IF NOT _FILEEXISTS(fpath) THEN pcFail "PdfAttach: cannot read the file " + fpath
    n = attName
    IF LEN(n) = 0 THEN
        n = fpath
        FOR i = LEN(n) TO 1 STEP -1
            IF MID$(n, i, 1) = "/" OR MID$(n, i, 1) = "\" THEN n = MID$(n, i + 1): EXIT FOR
        NEXT
    END IF
    PdfAttachData n, pcReadFile(fpath), about
END SUB

' The same with the bytes of the attachment in a string.
SUB PdfAttachData (attName AS STRING, bytes AS STRING, OPTIONAL about AS STRING = "")
    DIM n AS LONG, i AS LONG
    pcNeed
    IF LEN(attName) = 0 THEN pcFail "PdfAttachData: the attachment needs a name"
    FOR i = 1 TO pcgAtN
        IF pcgAtName(i) = attName THEN pcFail "PdfAttach: there is an attachment called " + attName + " already"
    NEXT
    ' in the order of their names, as the file needs them
    n = pcgAtN + 1: pcgAtN = n
    REDIM _PRESERVE pcgAtName(n) AS STRING, pcgAtData(n) AS STRING, pcgAtDesc(n) AS STRING
    i = n
    DO WHILE i > 1
        IF pcgAtName(i - 1) < attName THEN EXIT DO
        pcgAtName(i) = pcgAtName(i - 1): pcgAtData(i) = pcgAtData(i - 1): pcgAtDesc(i) = pcgAtDesc(i - 1)
        i = i - 1
    LOOP
    pcgAtName(i) = attName: pcgAtData(i) = bytes: pcgAtDesc(i) = about
END SUB

' A note on the page, shown as a small sign at (x, y) that opens. author: who it is from;
' icon: "note", "comment", "help", "key", "insert" or "paragraph". Its colour is the fill colour.
SUB PdfNote (x AS DOUBLE, y AS DOUBLE, s AS STRING, OPTIONAL author AS STRING = "", OPTIONAL icon AS STRING = "note")
    DIM n AS LONG, nm AS STRING, b AS STRING
    pcNoSheet "PdfNote"
    pcNeedPage
    SELECT CASE LCASE$(LTRIM$(RTRIM$(icon)))
        CASE "note", "": nm = "Note"
        CASE "comment": nm = "Comment"
        CASE "help": nm = "Help"
        CASE "key": nm = "Key"
        CASE "insert": nm = "Insert"
        CASE "paragraph": nm = "Paragraph"
        CASE ELSE: pcFail "PdfNote: no such icon: " + icon
    END SELECT
    n = pcgNoN + 1: pcgNoN = n
    REDIM _PRESERVE pcgNoPage(n) AS LONG, pcgNoBody(n) AS STRING
    pcgNoPage(n) = pcgPage
    ' 28 = print, and neither scaled nor turned with the page
    b = "<< /Type /Annot /Subtype /Text /Rect [" + pcRectOf(x * pcgK, pcPY(y * pcgK) - 20, x * pcgK + 20, pcPY(y * pcgK)) + "] /F 28 /Name /" + nm + " /Contents " + pcTextString(s)
    IF LEN(author) THEN b = b + " /T " + pcTextString(author)
    IF pcgFillCol = "0 0 0" THEN b = b + " /C [1 0.88 0.35]" ELSE b = b + " /C [" + pcgFillCol + "]"
    pcgNoBody(n) = b + " >>"
END SUB

' What every field does first: checks its name and notes its place. kind: 1 text, 2 a tick box,
' 3 a choice, 4 one of the round buttons that share a name.
FUNCTION pcNewField& (who AS STRING, fieldName AS STRING, kind AS LONG, x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE)
    DIM n AS LONG, i AS LONG, sum AS LONG
    pcNoSheet who
    pcNeedPage
    IF LEN(fieldName) = 0 OR INSTR(fieldName, ".") > 0 THEN pcFail who + ": the field needs a name, without a dot in it"
    IF w <= 0 OR h <= 0 THEN pcFail who + ": the field needs a width and a height"
    sum = pcSumOf(fieldName)
    FOR i = 1 TO pcgFdN
        IF pcgFdSum(i) = sum THEN IF pcgFdName(i) = fieldName AND NOT (kind = 4 AND pcgFdKind(i) = 4) THEN pcFail who + ": there is a field called " + fieldName + " already"
    NEXT
    n = pcgFdN + 1: pcgFdN = n
    REDIM _PRESERVE pcgFdPage(n) AS LONG, pcgFdName(n) AS STRING, pcgFdSum(n) AS LONG, pcgFdKind(n) AS LONG, pcgFdBody(n) AS STRING, pcgFdRect(n) AS STRING
    REDIM _PRESERVE pcgFdW(n) AS DOUBLE, pcgFdH(n) AS DOUBLE, pcgFdOn(n) AS STRING, pcgFdOff(n) AS STRING, pcgFdVal(n) AS STRING, pcgFdSet(n) AS LONG
    pcgFdPage(n) = pcgPage: pcgFdName(n) = fieldName: pcgFdSum(n) = sum: pcgFdKind(n) = kind
    pcgFdW(n) = w * pcgK: pcgFdH(n) = h * pcgK
    pcgFdRect(n) = pcRectOf(x * pcgK, pcPY((y + h) * pcgK), (x + w) * pcgK, pcPY(y * pcgK))
    pcNewField& = n
END FUNCTION

' The flags of a field from its options: "readonly;required;multiline;password;max=20;edit".
FUNCTION pcFieldFlags& (options AS STRING, allowed AS STRING, who AS STRING, most AS LONG)
    REDIM parts(0) AS STRING
    DIM n AS LONG, i AS LONG, o AS STRING, fl AS LONG
    n = pcSplit(options, ";", parts())
    most = 0
    FOR i = 1 TO n
        o = LCASE$(LTRIM$(RTRIM$(parts(i))))
        IF LEN(o) = 0 THEN _CONTINUE
        IF LEFT$(o, 4) = "max=" AND INSTR(allowed, "max") > 0 THEN
            most = VAL(MID$(o, 5))
            IF most < 1 THEN pcFail who + ": max=" + MID$(o, 5) + " is not a number of letters"
            _CONTINUE
        END IF
        IF INSTR(";" + allowed + ";", ";" + o + ";") = 0 THEN pcFail who + ": not an option: " + parts(i)
        SELECT CASE o
            CASE "readonly": fl = fl OR 1
            CASE "required": fl = fl OR 2
            CASE "multiline": fl = fl OR 4096
            CASE "password": fl = fl OR 8192
            CASE "edit": fl = fl OR 262144
        END SELECT
    NEXT
    pcFieldFlags& = fl
END FUNCTION

' The /DA entry: the font readers write in when the field is changed. A font that was loaded
' has only the letters the document uses, so that is Helvetica then.
FUNCTION pcFieldDA$
    DIM f AS LONG
    f = pcgFont
    IF f > 12 THEN f = 1
    pcgFUsed(f) = -1
    pcFieldDA$ = " /DA (/F" + pcI(f) + " " + pcN(pcgSize) + " Tf " + pcgTextCol + " rg)"
END FUNCTION

' Draws the box of a field on the sheet, in the line colour.
SUB pcFieldBox (n AS LONG)
    DIM d AS DOUBLE
    d = pcgLW / 2
    IF pcgLW > 0 THEN pcSetStroke: pcOp pcN(d) + " " + pcN(d) + " " + pcN(pcgFdW(n) - pcgLW) + " " + pcN(pcgFdH(n) - pcgLW) + " re S"
END SUB

' A field to type text into, with the font, size, colours and line of this moment; name is what
' programs that read the form call it. options, separated by ";": multiline, password,
' required, readonly, max=20 (letters).
SUB PdfFieldText (fieldName AS STRING, x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, OPTIONAL value AS STRING = "", OPTIONAL options AS STRING = "")
    DIM n AS LONG, fl AS LONG, most AS LONG, b AS STRING, s AS STRING, i AS LONG
    n = pcNewField("PdfFieldText", fieldName, 1, x, y, w, h)
    fl = pcFieldFlags(options, "multiline;password;required;readonly;max", "PdfFieldText", most)
    IF LEN(value) > 0 AND (fl AND 8192) <> 0 THEN pcFail "PdfFieldText: a password is not kept in the file, where anyone could read it"
    b = "/FT /Tx /Ff " + pcI(fl) + pcFieldDA
    IF pcgAlign = 1 OR pcgAlign = 2 THEN b = b + " /Q " + pcI(pcgAlign)
    IF most THEN b = b + " /MaxLen " + pcI(most)
    IF LEN(value) THEN b = b + " /V " + pcTextString(value) + " /DV " + pcTextString(value)
    pcgFdBody(n) = b
    s = value
    pcSheetOn pcgFdW(n), pcgFdH(n)
    pcFieldBox n
    IF LEN(s) THEN
        pcOp "/Tx BMC q 1 1 " + pcN(pcgFdW(n) - 2) + " " + pcN(pcgFdH(n) - 2) + " re W n"
        pcgEmFill = "?"
        IF fl AND 4096 THEN
            pcWrap s, pcgFdW(n) - 6
            FOR i = 1 TO pcgLineN
                pcDrawLine 3, 2 + (i - 1) * pcLineH, pcgFdW(n) - 6, pcgLine(i), pcgAlign, pcgLineLast(i)
            NEXT
        ELSE
            pcDrawLine 3, (pcgFdH(n) - pcLineH) / 2, pcgFdW(n) - 6, s, pcgAlign, -1
        END IF
        pcOp "Q EMC"
    END IF
    pcgFdOn(n) = pcSheetOff
END SUB

' A box to tick, size wide and high. ticked -1: it has a tick already. options: required, readonly.
SUB PdfFieldTick (fieldName AS STRING, x AS DOUBLE, y AS DOUBLE, size AS DOUBLE, OPTIONAL ticked AS LONG = 0, OPTIONAL options AS STRING = "")
    DIM n AS LONG, fl AS LONG, most AS LONG, s AS DOUBLE
    n = pcNewField("PdfFieldTick", fieldName, 2, x, y, size, size)
    fl = pcFieldFlags(options, "required;readonly", "PdfFieldTick", most)
    pcgFdBody(n) = "/FT /Btn /Ff " + pcI(fl)
    pcgFdVal(n) = "Yes": pcgFdSet(n) = (ticked <> 0)
    s = pcgFdW(n)
    pcSheetOn s, s
    pcFieldBox n
    pcgFdOff(n) = pcgPC(0)
    pcOp "q " + pcgTextCol + " RG " + pcN(s * 0.12) + " w 1 J 1 j [] 0 d " + pcN(s * 0.24) + " " + pcN(s * 0.5) + " m " + pcN(s * 0.43) + " " + pcN(s * 0.28) + " l " + pcN(s * 0.77) + " " + pcN(s * 0.74) + " l S Q"
    pcgFdOn(n) = pcSheetOff
END SUB

' A round button, size wide and high: of those with the same name one can be chosen, and value
' is what the field is then. chosen -1: this one is already. options: required, readonly.
SUB PdfFieldRadio (fieldName AS STRING, value AS STRING, x AS DOUBLE, y AS DOUBLE, size AS DOUBLE, OPTIONAL chosen AS LONG = 0, OPTIONAL options AS STRING = "")
    DIM n AS LONG, fl AS LONG, most AS LONG, i AS LONG, r AS DOUBLE
    n = pcNewField("PdfFieldRadio", fieldName, 4, x, y, size, size)
    IF LEN(value) = 0 OR LEN(value) > 100 OR value = "Off" THEN pcFail "PdfFieldRadio: a button needs a value of 1 to 100 letters, not Off"
    fl = pcFieldFlags(options, "required;readonly", "PdfFieldRadio", most)
    FOR i = 1 TO n - 1
        IF pcgFdName(i) = fieldName THEN
            IF pcgFdVal(i) = pcName(value) THEN pcFail "PdfFieldRadio: " + fieldName + " has a button " + value + " already"
            IF chosen THEN pcgFdSet(i) = 0
        END IF
    NEXT
    ' 49152: round buttons, one of which stays chosen
    pcgFdBody(n) = "/FT /Btn /Ff " + pcI(fl + 49152)
    pcgFdVal(n) = pcName(value): pcgFdSet(n) = (chosen <> 0)
    r = pcgFdW(n) / 2
    pcSheetOn r * 2, r * 2
    IF pcgLW > 0 AND r > pcgLW THEN PdfCircle r / pcgK, r / pcgK, (r - pcgLW / 2) / pcgK
    pcgFdOff(n) = pcgPC(0)
    pcSetFill pcgTextCol
    pcOp pcCircleAt(r, r, r * 0.5) + "f"
    pcgFdOn(n) = pcSheetOff
END SUB

' A circle as a path, in points from the bottom-left.
FUNCTION pcCircleAt$ (x AS DOUBLE, y AS DOUBLE, r AS DOUBLE)
    DIM c AS DOUBLE, s AS STRING
    c = r * 0.5522847498
    s = pcN(x + r) + " " + pcN(y) + " m " + pcN(x + r) + " " + pcN(y + c) + " " + pcN(x + c) + " " + pcN(y + r) + " " + pcN(x) + " " + pcN(y + r) + " c "
    s = s + pcN(x - c) + " " + pcN(y + r) + " " + pcN(x - r) + " " + pcN(y + c) + " " + pcN(x - r) + " " + pcN(y) + " c "
    s = s + pcN(x - r) + " " + pcN(y - c) + " " + pcN(x - c) + " " + pcN(y - r) + " " + pcN(x) + " " + pcN(y - r) + " c "
    pcCircleAt$ = s + pcN(x + c) + " " + pcN(y - r) + " " + pcN(x + r) + " " + pcN(y - c) + " " + pcN(x + r) + " " + pcN(y) + " c h "
END FUNCTION

' Text as a PDF name (without its /): other bytes than letters and digits as #XX.
FUNCTION pcName$ (s AS STRING)
    DIM i AS LONG, c AS LONG, r AS STRING
    FOR i = 1 TO LEN(s)
        c = ASC(s, i)
        IF (c >= 48 AND c <= 57) OR (c >= 65 AND c <= 90) OR (c >= 97 AND c <= 122) OR c = 45 OR c = 95 THEN r = r + CHR$(c) ELSE r = r + "#" + RIGHT$("0" + HEX$(c), 2)
    NEXT
    pcName$ = r
END FUNCTION

' A list to choose from: items separated by "|", value the one that is chosen. options: edit
' (other text can be typed too), required, readonly.
SUB PdfFieldChoice (fieldName AS STRING, x AS DOUBLE, y AS DOUBLE, w AS DOUBLE, h AS DOUBLE, items AS STRING, OPTIONAL value AS STRING = "", OPTIONAL options AS STRING = "")
    REDIM parts(0) AS STRING
    DIM n AS LONG, fl AS LONG, most AS LONG, b AS STRING, i AS LONG, k AS LONG, found AS LONG, a AS DOUBLE, c AS DOUBLE
    n = pcNewField("PdfFieldChoice", fieldName, 3, x, y, w, h)
    fl = pcFieldFlags(options, "edit;required;readonly", "PdfFieldChoice", most)
    IF LEN(items) = 0 THEN pcFail "PdfFieldChoice: there is nothing to choose from"
    k = pcSplit(items, "|", parts())
    ' 131072: a list that opens
    b = "/FT /Ch /Ff " + pcI(fl OR 131072) + pcFieldDA + " /Opt ["
    FOR i = 1 TO k
        b = b + " " + pcTextString(parts(i))
        IF parts(i) = value THEN found = -1
    NEXT
    b = b + " ]"
    IF LEN(value) THEN
        IF found = 0 AND (fl AND 262144) = 0 THEN pcFail "PdfFieldChoice: " + value + " is not one of the items"
        b = b + " /V " + pcTextString(value) + " /DV " + pcTextString(value)
    END IF
    pcgFdBody(n) = b
    pcSheetOn pcgFdW(n), pcgFdH(n)
    pcFieldBox n
    ' the sign that it opens
    a = pcgFdW(n) - pcgFdH(n) / 2 - 1: c = pcgFdH(n) / 2
    IF pcgFdH(n) < pcgFdW(n) / 2 THEN pcOp "q 0.35 0.35 0.35 rg " + pcN(a - c * 0.35) + " " + pcN(c * 1.18) + " m " + pcN(a + c * 0.35) + " " + pcN(c * 1.18) + " l " + pcN(a) + " " + pcN(c * 0.78) + " l h f Q"
    IF LEN(value) THEN
        pcOp "/Tx BMC q 1 1 " + pcN(pcgFdW(n) - 2) + " " + pcN(pcgFdH(n) - 2) + " re W n"
        pcgEmFill = "?"
        pcDrawLine 3, (pcgFdH(n) - pcLineH) / 2, pcgFdW(n) - 6, value, 0, -1
        pcOp "Q EMC"
    END IF
    pcgFdOn(n) = pcSheetOff
END SUB

'-------------------------------------------------------------------------------
' Writing the file
'-------------------------------------------------------------------------------

' What a new document begins with.
SUB pcFormsNew
    pcgAtN = 0: REDIM pcgAtName(0) AS STRING, pcgAtData(0) AS STRING, pcgAtDesc(0) AS STRING
    pcgNoN = 0: REDIM pcgNoPage(0) AS LONG, pcgNoBody(0) AS STRING
    pcgFdN = 0
    REDIM pcgFdPage(0) AS LONG, pcgFdName(0) AS STRING, pcgFdSum(0) AS LONG, pcgFdKind(0) AS LONG, pcgFdBody(0) AS STRING, pcgFdRect(0) AS STRING
    REDIM pcgFdW(0) AS DOUBLE, pcgFdH(0) AS DOUBLE, pcgFdOn(0) AS STRING, pcgFdOff(0) AS STRING, pcgFdVal(0) AS STRING, pcgFdSet(0) AS LONG
END SUB

' Gives the objects of the file their numbers, from nx on, and says which is next.
FUNCTION pcFormsFrom& (nx AS LONG)
    pcgNoObj = nx
    pcgFdObj = pcgNoObj + pcgNoN
    pcgAtObj = pcgFdObj + pcgFdN * 4
    pcFormsFrom& = pcgAtObj + pcgAtN * 2
END FUNCTION

' What the catalog of the file says about them.
FUNCTION pcFormsCatalog$
    DIM i AS LONG, s AS STRING
    IF pcgAtN THEN
        s = " /Names << /EmbeddedFiles << /Names ["
        FOR i = 1 TO pcgAtN: s = s + " " + pcTextString(pcgAtName(i)) + " " + pcI(pcgAtObj + i * 2 - 2) + " 0 R": NEXT
        s = s + " ] >> >>"
    END IF
    IF pcgFdN THEN s = s + " /AcroForm << /Fields [" + pcFieldList(pcgFdObj) + " ] /DR 3 0 R >>"
    pcFormsCatalog$ = s
END FUNCTION

' The notes and fields on page p.
FUNCTION pcFormsAnnots$ (p AS LONG)
    DIM i AS LONG, x AS STRING
    FOR i = 1 TO pcgNoN
        IF pcgNoPage(i) = p THEN x = x + " " + pcI(pcgNoObj + i - 1) + " 0 R"
    NEXT
    FOR i = 1 TO pcgFdN
        IF pcgFdPage(i) = p THEN x = x + " " + pcI(pcgFdObj + i * 4 - 4) + " 0 R"
    NEXT
    pcFormsAnnots$ = x
END FUNCTION

' Their objects.
SUB pcFormsObjs (pageObj() AS LONG)
    DIM i AS LONG, s AS STRING
    FOR i = 1 TO pcgNoN: pcObj pcgNoObj + i - 1, pcgNoBody(i): NEXT
    FOR i = 1 TO pcgFdN: pcFieldObjs i, pcgFdObj, pageObj(pcgFdPage(i)): NEXT
    FOR i = 1 TO pcgAtN
        s = "<< /Type /Filespec /F " + pcTextString(pcAscii(pcgAtName(i))) + " /UF " + pcTextString(pcgAtName(i))
        IF LEN(pcgAtDesc(i)) THEN s = s + " /Desc " + pcTextString(pcgAtDesc(i))
        pcObj pcgAtObj + i * 2 - 2, s + " /EF << /F " + pcI(pcgAtObj + i * 2 - 1) + " 0 R >> >>"
        pcStreamObj pcgAtObj + i * 2 - 1, "/Type /EmbeddedFile /Params << /Size " + pcI(LEN(pcgAtData(i))) + " >>", pcgAtData(i), pcgCompress
    NEXT
END SUB

' The first field with the name of field i (round buttons share one).
FUNCTION pcFirstField& (i AS LONG)
    DIM k AS LONG
    FOR k = 1 TO i
        IF pcgFdName(k) = pcgFdName(i) THEN EXIT FOR
    NEXT
    pcFirstField& = k
END FUNCTION

' The fields of the form: four objects for each from number at on (the field on its page, its two
' looks, and what round buttons have in common).
FUNCTION pcFieldList$ (at AS LONG)
    DIM i AS LONG, s AS STRING
    s = ""
    FOR i = 1 TO pcgFdN
        IF pcgFdKind(i) <> 4 THEN
            s = s + " " + pcI(at + i * 4 - 4) + " 0 R"
        ELSEIF pcFirstField(i) = i THEN
            s = s + " " + pcI(at + i * 4 - 1) + " 0 R"
        END IF
    NEXT
    pcFieldList$ = s
END FUNCTION

SUB pcFieldObjs (i AS LONG, at AS LONG, page AS LONG)
    DIM o AS LONG, s AS STRING, look AS STRING, k AS LONG, v AS STRING, kids AS STRING
    o = at + i * 4 - 4
    s = "<< /Type /Annot /Subtype /Widget /Rect [" + pcgFdRect(i) + "] /F 4 /P " + pcI(page) + " 0 R"
    IF pcgFdKind(i) = 4 THEN s = s + " /Parent " + pcI(at + pcFirstField(i) * 4 - 1) + " 0 R" ELSE s = s + " /T " + pcTextString(pcgFdName(i)) + " " + pcgFdBody(i)
    look = "/Type /XObject /Subtype /Form /BBox [0 0 " + pcN(pcgFdW(i)) + " " + pcN(pcgFdH(i)) + "] /Resources 3 0 R"
    IF pcgFdKind(i) = 1 OR pcgFdKind(i) = 3 THEN
        s = s + " /AP << /N " + pcI(o + 1) + " 0 R >>"
    ELSE
        IF pcgFdSet(i) THEN v = "/" + pcgFdVal(i) ELSE v = "/Off"
        s = s + " /AS " + v + " /AP << /N << /" + pcgFdVal(i) + " " + pcI(o + 1) + " 0 R /Off " + pcI(o + 2) + " 0 R >> >>"
        IF pcgFdKind(i) = 2 THEN s = s + " /V " + v
        pcStreamObj o + 2, look, pcgFdOff(i), pcgCompress
    END IF
    pcObj o, s + " >>"
    pcStreamObj o + 1, look, pcgFdOn(i), pcgCompress
    IF pcgFdKind(i) = 4 THEN
        IF pcFirstField(i) = i THEN
            v = "/Off"
            FOR k = i TO pcgFdN
                IF pcgFdName(k) = pcgFdName(i) THEN
                    kids = kids + " " + pcI(at + k * 4 - 4) + " 0 R"
                    IF pcgFdSet(k) THEN v = "/" + pcgFdVal(k)
                END IF
            NEXT
            pcObj o + 3, "<< /T " + pcTextString(pcgFdName(i)) + " " + pcgFdBody(i) + " /V " + v + " /Kids [" + kids + " ] >>"
        END IF
    END IF
END SUB

' Text with every byte that is not plain ASCII as "_".
FUNCTION pcAscii$ (s AS STRING)
    DIM i AS LONG, r AS STRING
    r = s
    FOR i = 1 TO LEN(r)
        IF ASC(r, i) < 32 OR ASC(r, i) > 126 THEN MID$(r, i, 1) = "_"
    NEXT
    pcAscii$ = r
END FUNCTION
