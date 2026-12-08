/*
    Critical Nodes Application - Using RingQt 
*/

class MainWindow

    oWin
    oRoot
    oGrid
    oConnList
    oTabs
    oScroll
    oCanvas
    oPix
    oFilter
    oTimer
    oLblStatus
    oLblDate
    oLblClock
    oWidth
    oHeight
    oNodes
    oRange
    oStats = 0
    aW = []                    # [name, widget] pairs, see setW()
    aKeep = []                 # actions / status bar kept alive
    aMenus = []                # drop-down menus of the header buttons
    aMenuButtons = []          # the buttons that open them
    nSel = 0                   # selected node (0 = none)
    lBusy = false              # true while the table is filled by code
    lDrag = false              # true while a node is dragged on the canvas
    aNotes = []                # corrections made to typed values (see readFields)
    cNotice = ""               # the same notes as text, shown once in the status bar

    aHeader = ["ID","X","Y","Range","Connected","Degree","Critical","1-Hop","2-Hop","3-Hop"]

    # ===============================================================
    # window
    # ===============================================================

    func showWindow
        oWin = new qMainWindow()
        oWin.setWindowTitle("Critical Nodes")
        oWin.setMinimumSize(1180, 720)
        oWin.setStyleSheet(cAppStyle)
        oWin.setWindowIcon(makeIcon())

        oRoot = new qWidget()
        oRoot.setObjectName("root")
        oMain = new qVBoxLayout()
        oMain.setContentsMargins(0, 0, 0, 0)
        oMain.setSpacing(0)
        oMain.addWidget(buildHeader())

        oBody = new qHBoxLayout()
        oBody.setContentsMargins(18, 16, 18, 14)
        oBody.setSpacing(16)
        oBody.addWidget(buildLeft())
        oBody.addWidget(buildCenter())
        oBody.addWidget(buildRight())
        oMain.addLayout(oBody)
        oRoot.setLayout(oMain)
        oWin.setCentralWidget(oRoot)

        buildStatusBar()

        # quit the program when the window is closed
        oWin.installEventFilter( new qAllEvents(oWin) { setCloseEvent("gMain.quit()") } )

        oWin.showMaximized()
        syncFields()
        nSel = 1
        analyzeAll()

    func quit
        oTimer.stop()
        gApp.quit()

    func getWindow
        return oWin

    # small app icon drawn with the painter
    func makeIcon
        oIconPix = new qPixMap2(64, 64)
        oIconPix.fill(mkColor(0, 0, 0, 0))
        oPaint = new qPainter()
        oPaint.begin(oIconPix)
        oPaint.setRenderHint(1, true)
        oPaint.setBrush(mkBrush(hexColor(cColAccent, 255)))
        oPaint.setPen(mkPen(hexColor(cColAccent, 255), 1))
        oPaint.drawRoundedRect(2, 2, 60, 60, 14, 14, 0)
        oPaint.setPen(mkPen(mkColor(255, 255, 255, 255), 3))
        oPaint.drawLine(18, 44, 32, 20)
        oPaint.drawLine(32, 20, 47, 44)
        oPaint.drawLine(18, 44, 47, 44)
        oPaint.setBrush(mkBrush(mkColor(255, 255, 255, 255)))
        oPaint.drawEllipse(12, 38, 12, 12)
        oPaint.drawEllipse(26, 14, 12, 12)
        oPaint.drawEllipse(41, 38, 12, 12)
        oPaint.endpaint()
        return new qIcon(oIconPix)

    # ===============================================================
    # header
    # ===============================================================

    func buildHeader
        oHeader = new qFrame(oRoot, 0)
        oHeader.setObjectName("header")
        oHeader.setFixedHeight(68)
        oLay = new qHBoxLayout()
        oLay.setContentsMargins(22, 0, 22, 0)
        oLay.setSpacing(14)

        oLogo = makeLabel(oHeader, "CN", "logo")
        oLogo.setFixedSize(40, 40)
        oLogo.setAlignment(132)
        oLay.addWidget(oLogo)

        oTitleLay = new qVBoxLayout()
        oTitleLay.setSpacing(0)
        oTitleLay.addWidget(makeLabel(oHeader, "Critical Nodes", "title"))
        oTitleLay.addWidget(makeLabel(oHeader, "Network connectivity analysis", "subtitle"))
        oLay.addLayout(oTitleLay)
        oLay.addStretch(1)

        oLay.addWidget(menuButton(oHeader, "Open",
                                  ["Network from DBF file ...", "Network from TXT file ..."],
                                  ["gMain.openDBF()", "gMain.openTXT()"]))
        oLay.addWidget(menuButton(oHeader, "Save",
                                  ["Network to DBF file ...", "Network to TXT file ..."],
                                  ["gMain.saveDBF()", "gMain.saveTXT()"]))
        oLay.addWidget(makeButton(oHeader, "Export to Excel", "headerBtn", "gMain.export2Excel()"))
        oLay.addWidget(makeButton(oHeader, "About", "headerBtn", "gAbout.showWindow()"))
        oHeader.setLayout(oLay)
        return oHeader

    # header button that opens a drop-down menu where it was clicked
    func menuButton oParent, cText, aItems, aEvents
        oMenu = new qMenu(oWin)
        for x = 1 to len(aItems)
            oAction = new qAction(oWin)
            oAction.setText(aItems[x])
            oAction.setClickEvent(aEvents[x])
            oMenu.addAction(oAction)
            aKeep + oAction
        next
        aMenus + oMenu
        oButton = makeButton(oParent, cText, "headerBtn", "gMain.popMenu(" + len(aMenus) + ")")
        aMenuButtons + oButton
        return oButton

    # the menu opens just below its button
    func popMenu nMenu
        oButton = aMenuButtons[nMenu]
        oPoint = new qPoint()
        oPoint.setX(0)
        oPoint.setY(oButton.height())
        oGlobal = oButton.mapToGlobal(oPoint)
        oNoAction = new qAction(oWin)                  # not in the menu: no item is aligned to the point
        aMenus[nMenu].exec_3(oGlobal, oNoAction)

    # ===============================================================
    # left column : settings + selected node
    # ===============================================================

    func buildLeft
        aCard = makeCard(oRoot, 18)
        aCard[1].setFixedWidth(290)
        oLay = aCard[2]
        oLay.addWidget(makeLabel(aCard[1], "Network", "cardTitle"))
        oLay.addWidget(makeLabel(aCard[1], "Area, size and radio range", "small"))

        oForm = new qGridLayout()
        oForm.setSpacing(8)
        oWidth  = makeEdit(aCard[1], "")
        oHeight = makeEdit(aCard[1], "")
        oNodes  = makeEdit(aCard[1], "")
        oRange  = makeEdit(aCard[1], "")
        addFormRow(oForm, 0, aCard[1], "Width (px)", oWidth)
        addFormRow(oForm, 1, aCard[1], "Height (px)", oHeight)
        addFormRow(oForm, 2, aCard[1], "Number of nodes", oNodes)
        addFormRow(oForm, 3, aCard[1], "Transmission range", oRange)
        oLay.addLayout(oForm)

        oLay.addWidget(makeButton(aCard[1], "Generate random network", "primary", "gMain.generate()"))
        oLay.addWidget(makeButton(aCard[1], "Apply settings", "", "gMain.applySettings()"))

        # --- selected node ---
        oLay.addSpacing(10)
        oLay.addWidget(makeLabel(aCard[1], "Selected node", "cardTitle"))
        oLay.addWidget(addW("nodeName", makeLabel(aCard[1], "-", "nodeName")))
        oChipLay = new qHBoxLayout()
        oChipLay.addWidget(addW("chip", makeLabel(aCard[1], "", "")))
        oChipLay.addStretch(1)
        oLay.addLayout(oChipLay)
        oLay.addWidget(addW("pos",    makeLabel(aCard[1], "", "hopLine")))
        oLay.addWidget(addW("rng",    makeLabel(aCard[1], "", "hopLine")))
        oLay.addWidget(addW("deg",    makeLabel(aCard[1], "", "hopLine")))
        oLay.addWidget(makeLabel(aCard[1], "1-hop neighbors", "small"))
        oLay.addWidget(wrap(addW("hop1", makeLabel(aCard[1], "", "hopLine"))))
        oLay.addWidget(makeLabel(aCard[1], "2-hop neighbors", "small"))
        oLay.addWidget(wrap(addW("hop2", makeLabel(aCard[1], "", "hopLine"))))
        oLay.addWidget(makeLabel(aCard[1], "3-hop neighbors", "small"))
        oLay.addWidget(wrap(addW("hop3", makeLabel(aCard[1], "", "hopLine"))))
        oLay.addStretch(1)
        return aCard[1]

    func addFormRow oForm, nRow, oParent, cText, oEdit
        oForm.addWidget(makeLabel(oParent, cText, "muted"), nRow, 0, 0)
        oForm.addWidget(oEdit, nRow, 1, 0)

    func wrap oLabel
        oLabel.setWordWrap(true)
        return oLabel

    # ===============================================================
    # center : network view + tables
    # ===============================================================

    func buildCenter
        oSplit = new qSplitter(oRoot)
        oSplit.setOrientation(2)                       # vertical
        oSplit.setChildrenCollapsible(false)
        oSplit.setHandleWidth(16)

        # network view card
        aView = makeCard(oSplit, 16)
        oTop = new qHBoxLayout()
        oTop.addWidget(makeLabel(aView[1], "Network view", "cardTitle"))
        oTop.addStretch(1)
        oLegend = makeLabel(aView[1], legendHtml(), "small")
        oTop.addWidget(oLegend)
        aView[2].addLayout(oTop)

        oScroll = new qScrollArea(aView[1])
        oCanvas = new qLabel(oScroll)
        oCanvas.setAlignment(33)                       # top-left
        oScroll.setWidget(oCanvas)
        oScroll.setWidgetResizable(false)
        aView[2].addWidget(oScroll)

        oFilter = new qAllEvents(oCanvas)
        oFilter.setMouseButtonPressEvent("gMain.canvasPress()")
        oFilter.setMouseMoveEvent("gMain.canvasMove()")
        oFilter.setMouseButtonReleaseEvent("gMain.canvasRelease()")
        oCanvas.installEventFilter(oFilter)

        # tables card
        aTable = makeCard(oSplit, 8)
        oTabs = new qTabWidget(aTable[1])
        oGrid = buildGrid(aTable[1])
        oConnList = new qListWidget(aTable[1])
        oTabs.addTab(oGrid, "Nodes")
        oTabs.addTab(oConnList, "Connections")
        aTable[2].addWidget(oTabs)

        aTable[1].setMaximumHeight(300)
        oSplit.addWidget(aView[1])
        oSplit.addWidget(aTable[1])
        oSplit.setStretchFactor(0, 3)
        oSplit.setStretchFactor(1, 2)
        return oSplit

    func legendHtml
        return '<span style="color:' + cColCritical + '">&#9679;</span> Critical &nbsp;&nbsp; ' +
               '<span style="color:' + cColNormal   + '">&#9679;</span> Intermediate &nbsp;&nbsp; ' +
               '<span style="color:' + cColLeaf     + '">&#9679;</span> Leaf &nbsp;&nbsp; ' +
               '<span style="color:' + cColIsolated + '">&#9679;</span> Isolated'

    func buildGrid oParent
        oTable = new qTableWidget(oParent)
        oTable.setColumnCount(10)
        oHeaders = new qStringList()
        for cHead in aHeader
            oHeaders.append(cHead)
        next
        oTable.setHorizontalHeaderLabels(oHeaders)
        oTable.verticalHeader().hide()
        oTable.horizontalHeader().setStretchLastSection(true)
        oTable.horizontalHeader().setDefaultAlignment(129)       # left + vcenter
        oTable.setAlternatingRowColors(true)
        oTable.setShowGrid(false)
        oTable.setSelectionBehavior(1)                 # whole rows
        oTable.setSelectionMode(1)                     # one row
        aColWidths = [60, 80, 80, 90, 110, 80, 90, 80, 80]
        for c = 1 to 9
            oTable.setColumnWidth(c-1, aColWidths[c])
        next
        oTable.setCellChangedEvent("gMain.gridChange()")
        oTable.setCurrentCellChangedEvent("gMain.tableSelect()")
        return oTable

    # ===============================================================
    # right column : numbers
    # ===============================================================

    func buildRight
        oRight = new qWidget()
        oRight.setFixedWidth(330)
        oLay = new qVBoxLayout()
        oLay.setContentsMargins(0, 0, 0, 0)
        oLay.setSpacing(16)

        oKpi = new qGridLayout()
        oKpi.setSpacing(12)
        oKpi.addWidget(makeKpi(oRight, "avg",   "Avg. node degree", cColAccent),   0, 0, 0)
        oKpi.addWidget(makeKpi(oRight, "leaf",  "Leaf nodes",          cColLeaf),     0, 1, 0)
        oKpi.addWidget(makeKpi(oRight, "crit",  "Critical nodes",      cColCritical), 1, 0, 0)
        oKpi.addWidget(makeKpi(oRight, "non",   "Non-critical nodes",  cColNormal),   1, 1, 0)
        oLay.addLayout(oKpi)

        # breakdown per detection method
        aCard = makeCard(oRight, 18)
        aCard[2].addWidget(makeLabel(aCard[1], "Breakdown by method", "cardTitle"))
        oGridLay = new qGridLayout()
        oGridLay.setHorizontalSpacing(6)
        oGridLay.setVerticalSpacing(8)
        aHeads = ["", "Global", "1-hop", "2-hop", "3-hop"]
        for c = 1 to 5
            oLbl = makeLabel(aCard[1], aHeads[c], "colHead")
            oLbl.setAlignment(130)
            oGridLay.addWidget(oLbl, 0, c - 1, 0)
        next
        aRows = [ ["crit", "Critical"], ["non", "Non-critical"], ["inter", "Intermediate"] ]
        for r = 1 to 3
            oGridLay.addWidget(makeLabel(aCard[1], aRows[r][2], "muted"), r, 0, 0)
            for c = 0 to 3
                oLbl = addW(aRows[r][1] + c, makeLabel(aCard[1], "-", "hopLine"))
                oLbl.setAlignment(130)
                oGridLay.addWidget(oLbl, r, c + 1, 0)
            next
        next
        aCard[2].addLayout(oGridLay)
        oLay.addWidget(aCard[1])

        # accuracy of the local methods against the global result
        aAcc = makeCard(oRight, 18)
        aAcc[2].addWidget(makeLabel(aAcc[1], "Detection accuracy", "cardTitle"))
        aAcc[2].addWidget(makeLabel(aAcc[1], "Compared with the global result", "small"))
        for h = 1 to 3
            oRow = new qHBoxLayout()
            oRow.setSpacing(10)
            oName = makeLabel(aAcc[1], "" + h + "-hop", "muted")
            oName.setFixedWidth(54)
            oBar = new qProgressBar(aAcc[1])
            oBar.setRange(0, 100)
            oBar.setValue(0)
            oBar.setTextVisible(false)
            addW("bar" + h, oBar)
            oPct = makeLabel(aAcc[1], "0%", "hopLine")
            oPct.setFixedWidth(56)
            oPct.setAlignment(130)
            addW("acc" + h, oPct)
            oRow.addWidget(oName)
            oRow.addWidget(oBar)
            oRow.addWidget(oPct)
            aAcc[2].addLayout(oRow)
        next
        oLay.addWidget(aAcc[1])
        oLay.addStretch(1)
        oRight.setLayout(oLay)
        return oRight

    func makeKpi oParent, cKey, cName, cColor
        oFrame = new qFrame(oParent, 0)
        oFrame.setObjectName("kpi")
        oLay = new qVBoxLayout()
        oLay.setContentsMargins(16, 12, 16, 12)
        oLay.setSpacing(0)
        oValue = addW(cKey, makeLabel(oFrame, "0", "kpiValue"))
        oValue.setStyleSheet("color: " + cColor + ";")
        oLay.addWidget(oValue)
        oLay.addWidget(makeLabel(oFrame, cName, "kpiName"))
        oFrame.setLayout(oLay)
        return oFrame

    # remember a widget under a name
    func addW cName, oWidget
        aW + [ cName, oWidget ]
        return oWidget

    func setW cName, cText
        for aItem in aW
            if aItem[1] = cName
                aItem[2].setText(cText)
                return
            ok
        next

    func getW cName
        for aItem in aW
            if aItem[1] = cName
                return aItem[2].text()
            ok
        next
        return ""

    func getWidgetByName cName
        for aItem in aW
            if aItem[1] = cName
                return aItem[2]
            ok
        next
        return 0

    # ===============================================================
    # status bar
    # ===============================================================

    func buildStatusBar
        oStatus = new qStatusBar(oWin)
        oLblStatus = new qLabel(oStatus)
        oLblDate   = new qLabel(oStatus)
        oLblClock  = new qLabel(oStatus)
        oStatus.addWidget(oLblStatus, 1)
        oStatus.addPermanentWidget(oLblDate, 0)
        oStatus.addPermanentWidget(oLblClock, 0)
        oWin.setStatusBar(oStatus)
        aKeep + oStatus
        tick()
        oTimer = new qTimer(oWin)
        oTimer.setInterval(1000)
        oTimer.setTimeoutEvent("gMain.tick()")
        oTimer.start()

    func tick
        oLblDate.setText(date())
        oLblClock.setText(time())

    func updateStatus
        nLinks = len(gNet.getAllConnections())
        oLblStatus.setText("" + gNet.nodeCount() + " nodes   |   " + nLinks + " links   |   " +
                           gNet.oSettings.nWidth + " x " + gNet.oSettings.nHeight + " area   |   range " +
                           gNet.oSettings.nRange + cNoticeText())
        cNotice = ""

    func cNoticeText
        if cNotice = ""  return "" ok
        return "   |   " + cNotice

    # ===============================================================
    # settings panel
    # ===============================================================

    func syncFields
        oWidth.setText("" + gNet.oSettings.nWidth)
        oHeight.setText("" + gNet.oSettings.nHeight)
        oNodes.setText("" + gNet.nodeCount())
        oRange.setText("" + gNet.oSettings.nRange)

    # reads the four fields and keeps them inside sane limits;
    # every value that had to be corrected is reported in the status bar
    func readFields
        aNotes = []
        nW = clampValue(toNum(oWidth.text()),  200, 5000, "Width")
        nH = clampValue(toNum(oHeight.text()), 150, 5000, "Height")
        nN = clampValue(floor(toNum(oNodes.text())), 1, 100, "Number of nodes")
        nR = clampValue(toNum(oRange.text()),    1, 5000, "Transmission range")
        showNotes()
        return [nW, nH, nN, nR]

    # returns nValue inside nMin..nMax and remembers a note when it was changed
    func clampValue nValue, nMin, nMax, cName
        if nValue < nMin
            aNotes + (cName + " set to " + nMin + " (minimum)")
            return nMin
        ok
        if nValue > nMax
            aNotes + (cName + " set to " + nMax + " (maximum)")
            return nMax
        ok
        return nValue

    # the notes of the last correction are shown at the end of the status bar text
    func showNotes
        cNotice = ""
        for x = 1 to len(aNotes)
            if x > 1  cNotice += ";  " ok
            cNotice += aNotes[x]
        next
        aNotes = []

    func generate
        aValues = readFields()
        gNet.randomLayout(aValues[3], aValues[1], aValues[2], aValues[4])
        syncFields()
        nSel = 1
        analyzeAll()

    # keeps the nodes: changes the area and every node's range, and adds or
    # removes nodes (new ones at free random places, extra ones from the end)
    func applySettings
        aValues = readFields()
        gNet.oSettings.nWidth  = aValues[1]
        gNet.oSettings.nHeight = aValues[2]
        gNet.oSettings.nRange  = aValues[4]
        for x = 1 to gNet.nodeCount()
            gNet.aNodes[x].nRange = aValues[4]
        next
        gNet.resizeNodes(aValues[3], aValues[1], aValues[2], aValues[4])
        syncFields()
        analyzeAll()

    # ===============================================================
    # analysis -> every widget
    # ===============================================================

    func analyzeAll
        fitAreaToNodes()
        oStats = gNet.analyze()
        if nSel > gNet.nodeCount()  nSel = gNet.nodeCount() ok
        fillTable()
        fillConnections()
        fillStats()
        showSelected()
        paintNetwork()
        updateStatus()

    # the drawing area always contains every node
    func fitAreaToNodes
        for x = 1 to gNet.nodeCount()
            if gNet.aNodes[x].nX + 30 > gNet.oSettings.nWidth
                gNet.oSettings.nWidth = gNet.aNodes[x].nX + 30
            ok
            if gNet.aNodes[x].nY + 30 > gNet.oSettings.nHeight
                gNet.oSettings.nHeight = gNet.aNodes[x].nY + 30
            ok
        next

    func nodeKind x
        if gNet.aNodes[x].nDegree = 0  return "Isolated" ok
        if gNet.aNodes[x].cCritical = "Yes"  return "Critical" ok
        if gNet.aNodes[x].nDegree = 1  return "Leaf" ok
        return "Intermediate"

    func kindColor cKind
        if cKind = "Critical"  return cColCritical ok
        if cKind = "Leaf"      return cColLeaf ok
        if cKind = "Isolated"  return cColIsolated ok
        return cColNormal

    # ---------------------------------------------------------------
    # table
    # ---------------------------------------------------------------

    func cellValues x
        return [ "" + gNet.aNodes[x].nID,
                 "" + gNet.aNodes[x].nX,
                 "" + gNet.aNodes[x].nY,
                 "" + gNet.aNodes[x].nRange,
                 gNet.aNodes[x].cConnected,
                 "" + gNet.aNodes[x].nDegree,
                 gNet.aNodes[x].cCritical,
                 gNet.aNodes[x].cCritical1,
                 gNet.aNodes[x].cCritical2,
                 gNet.aNodes[x].cCritical3 ]

    func cellBrush c, cText
        if c >= 7 and c <= 10
            if cText = "Yes"
                return mkBrush(hexColor(cColCritical, 255))
            ok
            return mkBrush(hexColor(cColIsolated, 255))
        ok
        if c = 5 and cText = "No"
            return mkBrush(hexColor(cColIsolated, 255))
        ok
        return mkBrush(hexColor("#0F172A", 255))

    func fillTable
        nMax = gNet.nodeCount()
        lBusy = true
        lRebuild = oGrid.rowCount() != nMax
        if lRebuild
            oGrid.setRowCount(0)
            oGrid.setRowCount(nMax)
        ok
        for x = 1 to nMax
            aCells = cellValues(x)
            for c = 1 to 10
                if lRebuild
                    oItem = new qTableWidgetItem(aCells[c])
                    if c < 2 or c > 4
                        oItem.setFlags(33)             # selectable + enabled, not editable
                    ok
                    oGrid.setItem(x-1, c-1, oItem)
                else
                    oItem = oGrid.item(x-1, c-1)
                    if oItem.text() != aCells[c]
                        oItem.setText(aCells[c])
                    ok
                ok
                oItem.setForeground(cellBrush(c, aCells[c]))
            next
        next
        if nSel > 0 and nSel <= nMax
            oGrid.setCurrentCell(nSel-1, 0)
        ok
        lBusy = false

    # user typed a new X, Y or range in the table
    func gridChange
        if lBusy  return ok
        nRow = oGrid.currentRow() + 1
        if nRow > 0 and nRow <= gNet.nodeCount()
            aNotes = []
            cNode = "Node " + nRow + " "
            gNet.aNodes[nRow].nX     = clampValue(toNum(oGrid.item(nRow-1, 1).text()), 0, 5000, cNode + "X")
            gNet.aNodes[nRow].nY     = clampValue(toNum(oGrid.item(nRow-1, 2).text()), 0, 5000, cNode + "Y")
            gNet.aNodes[nRow].nRange = clampValue(toNum(oGrid.item(nRow-1, 3).text()), 1, 5000, cNode + "range")
            showNotes()
            nSel = nRow
            analyzeAll()
        ok

    func tableSelect
        if lBusy  return ok
        nRow = oGrid.currentRow() + 1
        if nRow > 0 and nRow != nSel
            nSel = nRow
            showSelected()
            paintNetwork()
        ok

    func fillConnections
        oConnList.clear()
        for aConn in gNet.getAllConnections()
            oConnList.addItem("Node " + aConn[1] + "   <--->   Node " + aConn[2])
        next

    # ---------------------------------------------------------------
    # numbers
    # ---------------------------------------------------------------

    func fillStats
        setW("avg",   gNet.fmt(oStats.nAvgNodeDegree))
        setW("leaf",  gNet.fmt(oStats.nLeafNodes))
        setW("crit",  gNet.fmt(oStats.nCriticalGlobal))
        setW("non",   gNet.fmt(oStats.nNonCriticalGlobal))
        setW("crit0", gNet.fmt(oStats.nCriticalGlobal))
        setW("non0",  gNet.fmt(oStats.nNonCriticalGlobal))
        setW("inter0",gNet.fmt(oStats.nIntermediateGlobal))
        for h = 1 to 3
            setW("crit"  + h, gNet.fmt(oStats.aCritical[h]))
            setW("non"   + h, gNet.fmt(oStats.aNonCritical[h]))
            setW("inter" + h, gNet.fmt(oStats.aIntermediate[h]))
            setW("acc"   + h, gNet.fmt(oStats.aAccuracy[h]) + "%")
            getWidgetByName("bar" + h).setValue(floor(oStats.aAccuracy[h] + 0.5))
        next

    # ---------------------------------------------------------------
    # selected node card
    # ---------------------------------------------------------------

    func showSelected
        if nSel < 1 or nSel > gNet.nodeCount()
            setW("nodeName", "No node selected")
            getWidgetByName("chip").setText("")
            getWidgetByName("chip").setStyleSheet("")
            setW("pos", "")  setW("rng", "")  setW("deg", "")
            setW("hop1", "")  setW("hop2", "")  setW("hop3", "")
            return
        ok
        cKind = nodeKind(nSel)
        setW("nodeName", "Node " + gNet.aNodes[nSel].nID)
        oChip = getWidgetByName("chip")
        oChip.setText(cKind)
        oChip.setStyleSheet(chipStyle(cKind))
        setW("pos", "Position:  (" + gNet.aNodes[nSel].nX + ", " + gNet.aNodes[nSel].nY + ")")
        setW("rng", "Range:  " + gNet.aNodes[nSel].nRange)
        setW("deg", "Connections:  " + gNet.aNodes[nSel].nDegree)
        for h = 1 to 3
            if h = 1  aHops = uniqueSorted(gNet.aNodes[nSel].aHop1, nSel) ok
            if h = 2  aHops = uniqueSorted(gNet.aNodes[nSel].aHop2, nSel) ok
            if h = 3  aHops = uniqueSorted(gNet.aNodes[nSel].aHop3, nSel) ok
            setW("hop" + h, joinListMax(aHops, 12))          # long lists are cut, the tooltip has all
            getWidgetByName("hop" + h).setToolTip(joinList(aHops))
        next

    func chipStyle cKind
        cBack = "#D1FAE5"  cText = "#047857"
        if cKind = "Critical"  cBack = "#FEE2E2"  cText = "#B91C1C" ok
        if cKind = "Leaf"      cBack = "#FEF3C7"  cText = "#B45309" ok
        if cKind = "Isolated"  cBack = "#E2E8F0"  cText = "#475569" ok
        return "background-color: " + cBack + "; color: " + cText +
               "; border-radius: 10px; padding: 3px 12px; font-weight: 600;"

    # ===============================================================
    # network painter
    # ===============================================================

    func paintNetwork
        nW = gNet.oSettings.nWidth
        nH = gNet.oSettings.nHeight
        oCanvas.resize(nW, nH)
        oPix = new qPixMap2(nW, nH)
        oPix.fill(mkColor(255, 255, 255, 255))

        oPainter = new qPainter()
        oPainter.begin(oPix)
        oPainter.setRenderHint(1, true)

        # background grid
        oPainter.setPen(mkPen(hexColor("#EEF2F7", 255), 1))
        for nGx = 0 to nW step 50
            oPainter.drawLine(nGx, 0, nGx, nH)
        next
        for nGy = 0 to nH step 50
            oPainter.drawLine(0, nGy, nW, nGy)
        next

        # border of the working area
        oPainter.setPen(mkPen(hexColor("#CBD5E1", 255), 1))
        oPainter.setBrush(new qBrush() { setstyle(0) })
        oPainter.drawRect(0, 0, nW - 1, nH - 1)

        nCount = gNet.nodeCount()
        lSel = nSel > 0 and nSel <= nCount

        # transmission range of the selected node
        if lSel
            nR = gNet.aNodes[nSel].nRange
            oRangePen = new qPen() { setcolor(hexColor(cColAccent, 140)) setwidth(1) setstyle(2) }
            oPainter.setPen(oRangePen)
            oPainter.setBrush(mkBrush(hexColor(cColAccent, 26)))
            oPainter.drawEllipse(gNet.aNodes[nSel].nX - nR, gNet.aNodes[nSel].nY - nR, 2 * nR, 2 * nR)
        ok

        # links : normal first, links of the selected node on top
        oPainter.setPen(mkPen(hexColor("#B6C2D1", 255), 2))
        for aConn in gNet.getAllConnections()
            if not (lSel and (aConn[1] = nSel or aConn[2] = nSel))
                oPainter.drawLine(gNet.aNodes[aConn[1]].nX, gNet.aNodes[aConn[1]].nY,
                                  gNet.aNodes[aConn[2]].nX, gNet.aNodes[aConn[2]].nY)
            ok
        next
        if lSel
            oPainter.setPen(mkPen(hexColor(cColAccent, 255), 3))
            for aConn in gNet.getAllConnections()
                if aConn[1] = nSel or aConn[2] = nSel
                    oPainter.drawLine(gNet.aNodes[aConn[1]].nX, gNet.aNodes[aConn[1]].nY,
                                      gNet.aNodes[aConn[2]].nX, gNet.aNodes[aConn[2]].nY)
                ok
            next
        ok

        # nodes
        oFont = new qFont("Segoe UI", 9, 75, false)
        oPainter.setFont(oFont)
        for x = 1 to nCount
            nX = gNet.aNodes[x].nX
            nY = gNet.aNodes[x].nY
            if lSel and x = nSel
                oPainter.setPen(mkPen(hexColor(cColNavy, 255), 3))
                oPainter.setBrush(new qBrush() { setstyle(0) })
                oPainter.drawEllipse(nX - 19, nY - 19, 38, 38)
            ok
            oPainter.setPen(mkPen(mkColor(255, 255, 255, 255), 2))
            oPainter.setBrush(mkBrush(hexColor(kindColor(nodeKind(x)), 255)))
            oPainter.drawEllipse(nX - 14, nY - 14, 28, 28)
            cID = "" + gNet.aNodes[x].nID
            oPainter.setPen(mkPen(mkColor(255, 255, 255, 255), 1))
            oPainter.drawText(nX - len(cID) * 3.6, nY + 4.5, cID)
        next
        oPainter.endpaint()
        oCanvas.setPixMap(oPix)

    # ===============================================================
    # mouse : select and drag nodes on the canvas
    # ===============================================================

    func nodeAt nX, nY
        nBest = 0
        nBestDist = 20
        for x = 1 to gNet.nodeCount()
            nDist = sqrt( pow(gNet.aNodes[x].nX - nX, 2) + pow(gNet.aNodes[x].nY - nY, 2) )
            if nDist <= nBestDist
                nBestDist = nDist
                nBest = x
            ok
        next
        return nBest

    func canvasPress
        x = nodeAt(oFilter.getx(), oFilter.gety())
        if x > 0
            nSel = x
            lDrag = true
            showSelected()
            lBusy = true
            oGrid.setCurrentCell(nSel-1, 0)
            lBusy = false
            paintNetwork()
        ok

    func canvasMove
        if not lDrag  return ok
        nX = oFilter.getx()
        nY = oFilter.gety()
        if nX < 0  nX = 0 ok
        if nY < 0  nY = 0 ok
        if nX > gNet.oSettings.nWidth   nX = gNet.oSettings.nWidth ok
        if nY > gNet.oSettings.nHeight  nY = gNet.oSettings.nHeight ok
        gNet.aNodes[nSel].nX = nX
        gNet.aNodes[nSel].nY = nY
        # while dragging: only links + repaint; the full analysis waits for mouse up
        gNet.refreshLinks()
        paintNetwork()

    func canvasRelease
        if lDrag
            lDrag = false
            oLblStatus.setText("Analyzing...")
            gApp.processEvents()
            analyzeAll()
        ok

    # ===============================================================
    # files
    # ===============================================================

    func openDBF
        openNetwork("dbf")

    func openTXT
        openNetwork("txt")

    func openNetwork cKind
        if cKind = "dbf"
            cFile = askOpenFile(oWin, "Open network", "Database (*.dbf)")
        else
            cFile = askOpenFile(oWin, "Open network", "Text (*.txt)")
        ok
        if cFile = ""  return ok
        if cKind = "dbf"
            lOK = gNet.loadFromDBF(cFile)
        else
            lOK = gNet.loadFromTXT(cFile)
            if lOK
                for x = 1 to gNet.nodeCount()
                    gNet.aNodes[x].nRange = toNum(oRange.text())
                next
            ok
        ok
        if lOK
            gNet.oSettings.nRange = gNet.aNodes[1].nRange
            nSel = 1
            syncFields()
            analyzeAll()
            oLblStatus.setText("Loaded " + cFile)
        else
            msgBox(oWin, "Open network", "The file could not be read.")
        ok

    func saveDBF
        cFile = askSaveFile(oWin, "Save network", "Database (*.dbf)", ".dbf")
        if cFile = ""  return ok
        gNet.saveToDBF(cFile)
        oLblStatus.setText("Saved " + cFile)
        msgBox(oWin, "Save network", "Network data saved to file " + cFile)

    func saveTXT
        cFile = askSaveFile(oWin, "Save network", "Text (*.txt)", ".txt")
        if cFile = ""  return ok
        gNet.saveToTXT(cFile)
        oLblStatus.setText("Saved " + cFile)
        msgBox(oWin, "Save network", "Network data saved to file " + cFile)

    # The original filled an Excel template through ADODB (Windows + Excel
    # drivers only). This version writes an .xlsx file directly.
    func export2Excel
        cFile = askSaveFile(oWin, "Export to Excel", "Excel (*.xlsx)", ".xlsx")
        if cFile = ""  return ok
        aRows = [
            ["Number of nodes",                       "" + gNet.nodeCount()],
            ["Transmission range",                    "" + gNet.oSettings.nRange],
            ["Average node degree",                   getW("avg")],
            ["Leaf nodes",                            getW("leaf")],
            ["Critical nodes (global)",               getW("crit0")],
            ["Non-critical nodes (global)",           getW("non0")],
            ["Intermediate non-critical (global)",    getW("inter0")],
            ["Accuracy (global)",                     "100%"] ]
        for h = 1 to 3
            aRows + [ "Critical nodes ("              + h + "-hop)", getW("crit"  + h) ]
            aRows + [ "Non-critical nodes ("          + h + "-hop)", getW("non"   + h) ]
            aRows + [ "Intermediate non-critical ("   + h + "-hop)", getW("inter" + h) ]
            aRows + [ "Accuracy ("                    + h + "-hop)", getW("acc"   + h) ]
        next
        oBook = new ExcelWriter()
        oBook.addSheet("Sheet1")
        for r = 1 to len(aRows)
            oBook.setCell(r, 1, aRows[r][1])
            oBook.setCell(r, 2, aRows[r][2])
        next
        oBook.setColumnWidth(1, 40)
        oBook.setColumnWidth(2, 14)
        oBook.save(cFile)
        oLblStatus.setText("Exported " + cFile)
        msgBox(oWin, "Export to Excel", "Operation Done")

    # ===============================================================
    # hooks for the visual self test (main.ring --shots)
    # ===============================================================

    func selectNode x
        nSel = x
        lBusy = true
        oGrid.setCurrentCell(nSel-1, 0)
        lBusy = false
        showSelected()
        paintNetwork()

    func editCell nRow, nCol, cValue
        oGrid.setCurrentCell(nRow-1, nCol-1)
        oGrid.item(nRow-1, nCol-1).setText(cValue)

    func showTab nIndex
        oTabs.setCurrentIndex(nIndex)

    func saveCanvas cFile
        return oPix.save(cFile, "PNG", 100)


class AboutDialog

    oWin

    func showWindow
        if not isObject(oWin)
            build()
        ok
        oWin.show()
        oWin.raise()

    func build
        oWin = new qDialog(gMain.getWindow())
        oWin.setWindowTitle("About Critical Nodes")
        oWin.setFixedSize(600, 400)
        oWin.setStyleSheet(cAppStyle)

        oLay = new qVBoxLayout()
        oLay.setContentsMargins(0, 0, 0, 0)
        oLay.setSpacing(0)

        oHead = new qFrame(oWin, 0)
        oHead.setObjectName("header")
        oHead.setFixedHeight(96)
        oHeadLay = new qHBoxLayout()
        oHeadLay.setContentsMargins(28, 0, 28, 0)
        oHeadLay.setSpacing(16)
        oLogo = makeLabel(oHead, "CN", "logo")
        oLogo.setFixedSize(52, 52)
        oLogo.setAlignment(132)
        oHeadLay.addWidget(oLogo)
        oTitleLay = new qVBoxLayout()
        oTitleLay.setSpacing(0)
        oTitleLay.addWidget(makeLabel(oHead, "Critical Nodes", "title"))
        oTitleLay.addWidget(makeLabel(oHead, "Network connectivity analysis", "subtitle"))
        oHeadLay.addLayout(oTitleLay)
        oHeadLay.addStretch(1)
        oHead.setLayout(oHeadLay)
        oLay.addWidget(oHead)

        oBody = new qVBoxLayout()
        oBody.setContentsMargins(28, 22, 28, 22)
        oBody.setSpacing(10)
        oBody.addWidget(makeLabel(oWin, "Critical Nodes Application", "cardTitle"))
        oText = makeLabel(oWin, "Finds the nodes whose removal splits a wireless network, " +
                                "comparing the exact (global) answer with the 1-hop, 2-hop and 3-hop local rules.", "muted")
        oText.setWordWrap(true)
        oBody.addWidget(oText)
        oBody.addWidget(makeLabel(oWin, "By Mahmoud Samir Fayed - msfclipper@yahoo.com", "hopLine"))
        oBody.addWidget(wrap(makeLabel(oWin, "Developed using the Ring programming language", "hopLine")))
        oBody.addStretch(1)
        oBtnLay = new qHBoxLayout()
        oBtnLay.addStretch(1)
        oBtnLay.addWidget(makeButton(oWin, "Close", "primary", "gAbout.closeWindow()"))
        oBody.addLayout(oBtnLay)
        oLay.addLayout(oBody)
        oWin.setLayout(oLay)

    func wrap oLabel
        oLabel.setWordWrap(true)
        return oLabel

    func closeWindow
        oWin.close()

    func getWindow
        return oWin
