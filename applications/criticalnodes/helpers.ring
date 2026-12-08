/*
    Critical Nodes Application - Using RingQt 
*/

# ---- palette (also used by the network painter) -----------------------
cColNavy     = "#0F172A"
cColAccent   = "#2563EB"
cColCritical = "#EF4444"
cColLeaf     = "#F59E0B"
cColNormal   = "#10B981"
cColIsolated = "#94A3B8"

# ---- Qt style sheet ----------------------------------------------------
cAppStyle = '
* { font-family: "Segoe UI"; font-size: 10pt; color: #0F172A; }
QMainWindow, QWidget#root, QDialog { background-color: #F1F5F9; }

QFrame#header { background-color: #0F172A; }
QLabel#logo { background-color: #2563EB; color: white; border-radius: 9px; font-weight: 700; font-size: 11pt; }
QLabel#title { color: white; font-size: 15pt; font-weight: 600; }
QLabel#subtitle { color: #94A3B8; font-size: 9pt; }

QFrame#card { background-color: white; border: 1px solid #E2E8F0; border-radius: 12px; }
QFrame#kpi  { background-color: white; border: 1px solid #E2E8F0; border-radius: 12px; }
QLabel { background: transparent; }
QLabel#cardTitle { font-size: 11pt; font-weight: 600; }
QLabel#muted { color: #64748B; }
QLabel#small { color: #64748B; font-size: 9pt; }
QLabel#kpiValue { font-size: 24pt; font-weight: 700; }
QLabel#kpiName  { color: #64748B; font-size: 9pt; }
QLabel#nodeName { font-size: 16pt; font-weight: 700; }
QLabel#hopLine  { color: #334155; }
QLabel#colHead  { color: #64748B; font-size: 9pt; font-weight: 600; }

QLineEdit { background: white; border: 1px solid #CBD5E1; border-radius: 7px; padding: 6px 9px; selection-background-color: #BFDBFE; selection-color: #0F172A; }
QLineEdit:focus { border: 1px solid #2563EB; }

QPushButton { background-color: white; border: 1px solid #CBD5E1; border-radius: 7px; padding: 7px 16px; }
QPushButton:hover { background-color: #F8FAFC; border-color: #94A3B8; }
QPushButton:pressed { background-color: #E2E8F0; }
QPushButton#primary { background-color: #2563EB; color: white; border: 1px solid #2563EB; font-weight: 600; }
QPushButton#primary:hover { background-color: #1D4ED8; }
QPushButton#primary:pressed { background-color: #1E40AF; }
QPushButton#headerBtn { background-color: transparent; color: #E2E8F0; border: 1px solid #334155; padding: 7px 14px; }
QPushButton#headerBtn:hover { background-color: #1E293B; border-color: #475569; }

QMenu { background-color: white; border: 1px solid #E2E8F0; padding: 5px; }
QMenu::item { padding: 7px 26px 7px 14px; border-radius: 5px; }
QMenu::item:selected { background-color: #DBEAFE; color: #0F172A; }

QTabWidget::pane { border: none; top: 0px; }
QTabBar::tab { background: transparent; color: #64748B; padding: 8px 18px; border-bottom: 2px solid transparent; font-weight: 600; }
QTabBar::tab:selected { color: #2563EB; border-bottom: 2px solid #2563EB; }
QTabBar::tab:hover:!selected { color: #0F172A; }

QTableWidget { background-color: white; alternate-background-color: #F8FAFC; border: none; gridline-color: #EEF2F7;
               selection-background-color: #DBEAFE; selection-color: #0F172A; outline: 0; }
QTableWidget::item { padding: 3px 8px; border: none; }
QTableWidget::item:selected { background-color: #DBEAFE; }
QTableWidget::item:selected:!active { background-color: #DBEAFE; color: #0F172A; }
QHeaderView::section { background-color: #F1F5F9; color: #475569; font-weight: 600; border: none; border-bottom: 1px solid #E2E8F0; padding: 7px 8px; }

QListWidget { background-color: white; border: none; outline: 0; }
QListWidget::item { padding: 6px 10px; border-radius: 5px; }
QListWidget::item:selected { background-color: #DBEAFE; color: #0F172A; }

QScrollArea { background-color: #F8FAFC; border: 1px solid #E2E8F0; border-radius: 8px; }
QScrollBar:vertical { background: transparent; width: 10px; margin: 2px; }
QScrollBar::handle:vertical { background: #CBD5E1; border-radius: 4px; min-height: 30px; }
QScrollBar:horizontal { background: transparent; height: 10px; margin: 2px; }
QScrollBar::handle:horizontal { background: #CBD5E1; border-radius: 4px; min-width: 30px; }
QScrollBar::add-line, QScrollBar::sub-line { width: 0px; height: 0px; }
QScrollBar::add-page, QScrollBar::sub-page { background: transparent; }

QProgressBar { background-color: #E2E8F0; border: none; border-radius: 4px; max-height: 8px; min-height: 8px; }
QProgressBar::chunk { background-color: #2563EB; border-radius: 4px; }

QStatusBar { background-color: white; border-top: 1px solid #E2E8F0; }
QStatusBar QLabel { color: #64748B; padding: 0 8px; }
QMessageBox { background-color: white; }
'

func mkColor nR, nG, nB, nA
    return new qColor() { setrgb(nR, nG, nB, nA) }

# "#RRGGBB" -> qColor
func hexColor cHex, nAlpha
    nR = dec(substr(cHex, 2, 2))
    nG = dec(substr(cHex, 4, 2))
    nB = dec(substr(cHex, 6, 2))
    return mkColor(nR, nG, nB, nAlpha)

func mkBrush oColor
    return new qBrush() { setstyle(1) setcolor(oColor) }

func mkPen oColor, nWidth
    return new qPen() { setcolor(oColor) setwidth(nWidth) }

func makeLabel oParent, cText, cName
    oLabel = new qLabel(oParent)
    oLabel.setText(cText)
    if cName != ""
        oLabel.setObjectName(cName)
    ok
    return oLabel

func makeButton oParent, cText, cName, cEvent
    oButton = new qPushButton(oParent)
    oButton.setText(cText)
    if cName != ""
        oButton.setObjectName(cName)
    ok
    if cEvent != ""
        oButton.setClickEvent(cEvent)
    ok
    oButton.setMinimumHeight(36)          # never squeezed by a crowded column
    return oButton

func makeEdit oParent, cText
    oEdit = new qLineEdit(oParent)
    oEdit.setText(cText)
    oEdit.setMinimumHeight(34)            # never squeezed by a crowded column
    return oEdit

# white rounded panel; returns [frame, vertical layout]
func makeCard oParent, nMargin
    oFrame = new qFrame(oParent, 0)
    oFrame.setObjectName("card")
    oLay = new qVBoxLayout()
    oLay.setContentsMargins(nMargin, nMargin, nMargin, nMargin)
    oLay.setSpacing(10)
    oFrame.setLayout(oLay)
    return [oFrame, oLay]

func msgBox oParent, cTitle, cText
    oBox = new qMessageBox(oParent)
    oBox.setWindowTitle(cTitle)
    oBox.setText(cText)
    oBox.exec()

func askSaveFile oParent, cTitle, cFilter, cExt
    oDialog = new qFileDialog(oParent)
    cFile = oDialog.getSaveFileName(oParent, cTitle, currentdir(), cFilter)
    if cFile != "" and lower(right(cFile, len(cExt))) != cExt
        cFile += cExt
    ok
    return cFile

# the open dialog starts in the Networks folder (the sample networks)
func askOpenFile oParent, cTitle, cFilter
    cStart = currentdir()
    if direxists(cStart + "/Networks")
        cStart += "/Networks"
    ok
    oDialog = new qFileDialog(oParent)
    return oDialog.getOpenFileName(oParent, cTitle, cStart, cFilter)

# safe text -> number (Ring's number() raises an error on bad text)
func toNum cText
    cText = trim(cText)
    if cText = ""  return 0 ok
    nDots = 0
    for i = 1 to len(cText)
        c = substr(cText, i, 1)
        if c = "."
            nDots++
            if nDots > 1  return 0 ok
        but c = "-" and i = 1
            # leading sign is fine
        but not isdigit(c)
            return 0
        ok
    next
    if cText = "-" or cText = "."  return 0 ok
    return number(cText)

# sorted list without duplicates and without nSelf
func uniqueSorted aList, nSelf
    aOut = []
    for n in aList
        if n != nSelf and find(aOut, n) = 0
            aOut + n
        ok
    next
    return sort(aOut)

# like joinList, but long lists are cut after nMax entries: "2, 3, 5 ... +14 more"
func joinListMax aList, nMax
    nItems = len(aList)
    if nItems <= nMax
        return joinList(aList)
    ok
    aShort = []
    for x = 1 to nMax
        aShort + aList[x]
    next
    return joinList(aShort) + " ... +" + (nItems - nMax) + " more"

func joinList aList
    if len(aList) = 0
        return "none"
    ok
    cOut = ""
    for x = 1 to len(aList)
        if x > 1  cOut += ", " ok
        cOut += "" + aList[x]
    next
    return cOut
