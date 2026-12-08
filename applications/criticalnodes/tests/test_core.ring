# Headless tests for the network core (run:  ring tests/test_core.ring)
load "../network.ring"
load "dbflib.ring"

nFail = 0

oNet = new Network()

cDir = currentdir() + "/../Networks/"

# --- original DBF file (written by Harbour) ---
check("load net0.dbf", oNet.loadFromDBF(cDir + "net0.dbf"))
check("net0 has 3 nodes", oNet.nodeCount() = 3)
check("net0 node 3 = (300,100,100)", oNet.aNodes[3].nX = 300 and oNet.aNodes[3].nY = 100 and oNet.aNodes[3].nRange = 100)
oStats = oNet.analyze()
# chain 1-2-3 : node 2 is critical, 2 leaf nodes
check("net0 critical = [No,Yes,No]", oNet.aNodes[1].cCritical = "No" and oNet.aNodes[2].cCritical = "Yes" and oNet.aNodes[3].cCritical = "No")
check("net0 leaf nodes = 2", oStats.nLeafNodes = 2)
check("net0 critical count = 1", oStats.nCriticalGlobal = 1)
check("net0 avg degree 1.33", oNet.fmt(oStats.nAvgNodeDegree) = "1.33")
check("net0 1-hop accuracy 100", oStats.aAccuracy[1] = 100)

# --- TXT files ---
check("load net1.txt", oNet.loadFromTXT(cDir + "net1.txt"))
check("net1 has 7 nodes", oNet.nodeCount() = 7)
check("EXNET1 has 14 nodes", oNet.loadFromTXT(cDir + "EXNET1.txt") and oNet.nodeCount() = 14)
check("complex1 has 5 nodes", oNet.loadFromTXT(cDir + "complex1.txt") and oNet.nodeCount() = 5)

# --- DBF round trip ---
oNet.loadFromTXT(cDir + "net1.txt")
cTmp = currentdir() + "/_tmp_test.dbf"
check("save dbf", oNet.saveToDBF(cTmp))
oNet2 = new Network()
check("reload dbf", oNet2.loadFromDBF(cTmp))
bSame = oNet2.nodeCount() = oNet.nodeCount()
for x = 1 to oNet.nodeCount()
    if oNet2.aNodes[x].nX != oNet.aNodes[x].nX or oNet2.aNodes[x].nY != oNet.aNodes[x].nY or oNet2.aNodes[x].nRange != oNet.aNodes[x].nRange
        bSame = false
    ok
next
check("dbf round trip identical", bSame)
remove(cTmp)

# --- TXT round trip ---
cTmp = currentdir() + "/_tmp_test.txt"
oNet.saveToTXT(cTmp)
oNet2.loadFromTXT(cTmp)
check("txt round trip", oNet2.nodeCount() = 7 and oNet2.aNodes[7].nX = 150 and oNet2.aNodes[7].nY = 50)
remove(cTmp)

# --- independent brute force check of the global result ---
# a node is critical when removing it leaves the remaining connected nodes in >1 group
for cFile in ["net1.txt","EXNET1.txt","complex1.txt","complex2.txt","complex3.txt"]
    oNet.loadFromTXT(cDir + cFile)
    oNet.analyze()
    bOk = true
    nN = oNet.nodeCount()
    for x = 1 to nN
        # flood fill without x, starting at the first node (other than x) that has a neighbor
        aSeen = list(nN)
        nStart = 0
        for t = 1 to nN
            if t != x and oNet.aNodes[t].nDegree > 0  nStart = t exit ok
        next
        nBrute = "No"
        if nStart > 0 and oNet.aNodes[x].nDegree > 1
            aStack = [nStart]  aSeen[nStart] = 1
            while len(aStack) > 0
                nCur = aStack[len(aStack)]  del(aStack, len(aStack))
                for nb in oNet.aNodes[nCur].aHop1
                    if nb != x and aSeen[nb] = 0  aSeen[nb] = 1  aStack + nb ok
                next
            end
            nReached = 0
            for t = 1 to nN  if t != x and oNet.aNodes[t].nDegree > 0  and aSeen[t] = 1 nReached++ ok next
            nTotal = 0
            for t = 1 to nN  if t != x and oNet.aNodes[t].nDegree > 0 nTotal++ ok next
            if nReached < nTotal  nBrute = "Yes" ok
        ok
        if nBrute != oNet.aNodes[x].cCritical  bOk = false ok
    next
    check("global critical matches brute force: " + cFile, bOk)
next

# --- resizeNodes : keeps the existing nodes, IDs stay 1..N ---
srandom(5)
oNet.randomLayout(6, 600, 350, 100)
nX3 = oNet.aNodes[3].nX
oNet.resizeNodes(9, 600, 350, 100)
check("grow keeps nodes and adds new", oNet.nodeCount() = 9 and oNet.aNodes[3].nX = nX3 and oNet.aNodes[9].nID = 9)
oNet.resizeNodes(4, 600, 350, 100)
check("shrink removes from the end", oNet.nodeCount() = 4 and oNet.aNodes[3].nX = nX3 and oNet.aNodes[4].nID = 4)
check("settings follow the node count", oNet.oSettings.nNodes = 4)
oNet.analyze()
check("analysis works after resize", oNet.nodeCount() = 4)

see nl + "Failures: " + nFail + nl

func check cName, bOk
    if bOk  see "PASS  " + cName + nl
    else    see "FAIL  " + cName + nl  nFail++ ok
