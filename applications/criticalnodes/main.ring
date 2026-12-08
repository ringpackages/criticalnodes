/*
    Critical Nodes Application - Using RingQt 

    Run:   ring main.ring        (from this folder, the files are loaded relative to it)
    RingPM: ringpm install criticalnodes ,  ringpm run criticalnodes
    Test:  ring main.ring --shots <folder>   (opens the app, saves pictures, quits)
*/

load "guilib.ring"
load "xlsxlib.ring"
load "network.ring"
load "dbflib.ring"
load "helpers.ring"
load "gui.ring"

# --- application state (globals start with "g", see gui.ring) ---
gNet   = new Network()
gMain  = new MainWindow
gAbout = new AboutDialog

# start with a small demo network (same random network every time)
srandom(59)
gNet.randomLayout(16, 1000, 420, 175)

cShotsDir = ""
for x = 1 to len(sysargv)
    if sysargv[x] = "--shots" and x < len(sysargv)
        cShotsDir = sysargv[x+1]
    ok
next

gApp = new qApp {
    gMain.showWindow()
    if cShotsDir != ""
        selfTest(cShotsDir)
    else
        exec()
    ok
}

# Visual self test: saves a picture of each state, then quits.
func selfTest cDir
    gApp.processEvents()
    snap(gMain.getWindow(), cDir + "/1_main.png")
    gMain.selectNode(5)
    gApp.processEvents()
    snap(gMain.getWindow(), cDir + "/2_selected.png")
    gMain.showTab(1)
    gApp.processEvents()
    snap(gMain.getWindow(), cDir + "/3_connections.png")
    gMain.showTab(0)

    # edit a cell -> everything is analyzed again
    gMain.editCell(2, 2, "700")
    see "node 2 X after edit: " + gNet.aNodes[2].nX + " (expected 700)" + nl

    # settings panel: generate 6 nodes
    gMain.oNodes.setText("6")
    gMain.generate()
    see "nodes after generate: " + gNet.nodeCount() + " (expected 6)" + nl

    # Apply settings with a bigger and then a smaller count: nodes are added / removed
    nX2 = gNet.aNodes[2].nX
    gMain.oNodes.setText("9")
    gMain.applySettings()
    see "apply 6 -> 9 nodes: " + gNet.nodeCount() + ", node 2 kept: " + (gNet.aNodes[2].nX = nX2) + nl
    gMain.oNodes.setText("3")
    gMain.applySettings()
    see "apply 9 -> 3 nodes: " + gNet.nodeCount() + ", field shows: " + gMain.oNodes.text() + nl

    # invalid input is corrected and reported
    gMain.oNodes.setText("-4")
    gMain.oWidth.setText("20")
    gMain.oRange.setText("abc")
    gMain.applySettings()
    see "after bad input: nodes=" + gNet.nodeCount() + " width=" + gNet.oSettings.nWidth + " range=" + gNet.oSettings.nRange + nl
    see "status: " + gMain.oLblStatus.text() + nl
    gMain.oNodes.setText("5000")
    gMain.oRange.setText("100")
    gMain.oWidth.setText("1000")
    gMain.applySettings()
    see "nodes for 5000: " + gNet.nodeCount() + " (expected 100)" + nl
    gMain.oNodes.setText("5.7")
    gMain.applySettings()
    see "nodes for 5.7: " + gNet.nodeCount() + " (expected 5)" + nl
    gMain.editCell(2, 2, "-30")
    see "node 2 X typed -30: " + gNet.aNodes[2].nX + " (expected 0)" + nl
    gMain.oNodes.setText("3")
    gMain.applySettings()

    # a known network : the 7 node sample
    gNet.loadFromTXT(currentdir() + "/Networks/net1.txt")
    gMain.syncFields()
    gMain.selectNode(1)
    gMain.analyzeAll()
    gApp.processEvents()
    snap(gMain.getWindow(), cDir + "/4_net1.png")

    gAbout.showWindow()
    gApp.processEvents()
    snap(gAbout.getWindow(), cDir + "/5_about.png")
    see "shots saved to " + cDir + nl
    gMain.quit()

func snap oWin, cFile
    oRect = new qRect()
    oRect.setRect(0, 0, oWin.width(), oWin.height())
    oWin.grab(oRect).save(cFile, "PNG", 100)
