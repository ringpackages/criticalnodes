/*
    Critical Nodes Application - Using RingQt 

    A node is "critical" when removing it splits the network. Three local
    approximations are compared with the global (exact) answer:
      1-hop : look only at the node's direct neighbors
      2-hop : look at neighbors and their neighbors
      3-hop : one more ring
*/

# One node of the network.
# Lists are plain attributes; Ring objects are passed by reference, so
# the Network class can update them in place.
class Node

    nID        = 0
    nX         = 0
    nY         = 0
    nRange     = 100
    cConnected = "No"     # has at least one neighbor ?
    nDegree    = 0        # number of connections
    cCritical  = "No"     # global (exact) result
    aHop1      = []       # 1-hop neighbors (node indexes)
    cCritical1 = "No"
    aHop2      = []       # 2-hop neighborhood (may contain duplicates, like the original)
    cCritical2 = "No"
    aHop3      = []
    cCritical3 = "No"

    func init nID, nX, nY, nRange
        self.nID    = nID
        self.nX     = nX
        self.nY     = nY
        self.nRange = nRange

    func resetResults
        cConnected = "No"
        nDegree    = 0
        cCritical  = "No"
        cCritical1 = "No"
        cCritical2 = "No"
        cCritical3 = "No"
        aHop1 = []
        aHop2 = []
        aHop3 = []


# Window-independent settings (original class Settings)
class NetworkSettings
    nWidth  = 600
    nHeight = 350
    nNodes  = 3
    nRange  = 100


# Statistics shown in the "Nodes Table" window
class NetworkStats
    nAvgNodeDegree = 0
    nLeafNodes     = 0
    nCriticalGlobal = 0
    nNonCriticalGlobal = 0
    nIntermediateGlobal = 0
    # index 1..3 -> 1-hop, 2-hop, 3-hop
    aCritical     = [0,0,0]
    aNonCritical  = [0,0,0]
    aIntermediate = [0,0,0]
    aAccuracy     = [0,0,0]


# NOTE (Ring): "oNode = aNodes[x]" COPIES the object. Every update below goes
# through aNodes[x].attribute so the node inside the list is the one changed.
class Network

    aNodes   = []
    oSettings = 0
    aAdj     = []      # adjacency lists of the links (built by buildAdjacency)

    # The Network owns its settings: a Ring object stored from a parameter
    # would be a copy, and changes made elsewhere would never reach it.
    # Use  oNetwork.oSettings.nNodes = 5  to change them.
    func init
        oSettings = new NetworkSettings

    func nodeCount
        return len(aNodes)

    # ---------------------------------------------------------------
    # Create / load nodes (original LoadNodesData)
    # ---------------------------------------------------------------

    func loadNodesData
        nMax = len(aNodes)
        if nMax != oSettings.nNodes
            aNodes = []
            nMax = 0
        ok
        if nMax = 0
            for x = 1 to oSettings.nNodes
                aNodes + new Node(x, x*100, 100, oSettings.nRange)
            next
        ok
        for x = 1 to len(aNodes)
            aNodes[x].nRange = oSettings.nRange
        next

    # new random network: nodes keep a minimum distance from each other
    func randomLayout nNodes, nW, nH, nRange
        aNodes = []
        for x = 1 to nNodes
            aSpot = freeSpot(nW, nH)
            aNodes + new Node(x, aSpot[1], aSpot[2], nRange)
        next
        oSettings.nNodes = nNodes
        oSettings.nWidth = nW
        oSettings.nHeight = nH
        oSettings.nRange = nRange

    # a random place inside the area that keeps a distance from the existing nodes
    # (after 300 tries the last place tried is used)
    func freeSpot nW, nH
        nMargin = 30
        nSpanX = nW - 2 * nMargin
        nSpanY = nH - 2 * nMargin
        if nSpanX < 1  nSpanX = 1 ok
        if nSpanY < 1  nSpanY = 1 ok
        for nTry = 1 to 300
            nX = nMargin + random(nSpanX)
            nY = nMargin + random(nSpanY)
            lFree = true
            for t = 1 to len(aNodes)
                nDist = sqrt( pow(aNodes[t].nX - nX, 2) + pow(aNodes[t].nY - nY, 2) )
                if nDist < 45
                    lFree = false
                    exit
                ok
            next
            if lFree  exit ok
        next
        return [nX, nY]

    # change the number of nodes and keep the others where they are:
    # new nodes get the next IDs and a free random place, extra nodes are removed from the end
    func resizeNodes nNodes, nW, nH, nRange
        while len(aNodes) > nNodes
            del(aNodes, len(aNodes))
        end
        while len(aNodes) < nNodes
            aSpot = freeSpot(nW, nH)
            aNodes + new Node(len(aNodes) + 1, aSpot[1], aSpot[2], nRange)
        end
        oSettings.nNodes = nNodes

    # replace all nodes with a list of [x,y,range] and renumber them
    func setNodes aXYR
        aNodes = []
        for x = 1 to len(aXYR)
            aNodes + new Node(x, aXYR[x][1], aXYR[x][2], aXYR[x][3])
        next
        oSettings.nNodes = len(aNodes)

    # ---------------------------------------------------------------
    # Topology: neighbors by distance (first half of DrawNodesProcess)
    # ---------------------------------------------------------------

    func findNeighbors
        nMax = len(aNodes)
        for x = 1 to nMax
            aNodes[x].resetResults()
        next
        for x = 1 to nMax
            for t = 1 to nMax
                if t != x
                    nDist = sqrt( pow(aNodes[t].nX - aNodes[x].nX, 2) + pow(aNodes[t].nY - aNodes[x].nY, 2) )
                    if nDist <= aNodes[x].nRange
                        aNodes[x].cConnected = "Yes"
                        aNodes[x].nDegree++
                        add(aNodes[x].aHop1, t)
                    ok
                ok
            next
        next

    # fast update used while a node is dragged: only the links (1-hop lists),
    # connected flag and degree - critical flags keep their old values
    func refreshLinks
        nMax = len(aNodes)
        for x = 1 to nMax
            aNodes[x].aHop1 = []
            aNodes[x].nDegree = 0
            aNodes[x].cConnected = "No"
        next
        for x = 1 to nMax
            for t = 1 to nMax
                if t != x
                    nDist = sqrt( pow(aNodes[t].nX - aNodes[x].nX, 2) + pow(aNodes[t].nY - aNodes[x].nY, 2) )
                    if nDist <= aNodes[x].nRange
                        aNodes[x].cConnected = "Yes"
                        aNodes[x].nDegree++
                        add(aNodes[x].aHop1, t)
                    ok
                ok
            next
        next

    # all links as [a,b] with b > a  (original GetAllConnections)
    func getAllConnections
        aConnections = []
        for x = 1 to len(aNodes)
            for nNeighbor in aNodes[x].aHop1
                if nNeighbor > x
                    aConnections + [x, nNeighbor]
                ok
            next
        next
        return aConnections

    # ---------------------------------------------------------------
    # Hop neighborhoods (Determine2HopsNeighbors / Determine3HopsNeighbors)
    # ---------------------------------------------------------------

    func determine2Hops
        for x = 1 to len(aNodes)
            aNodes[x].aHop2 = []
            for nNeighbor in aNodes[x].aHop1
                add(aNodes[x].aHop2, nNeighbor)
                for n2 in aNodes[nNeighbor].aHop1
                    if n2 != x
                        add(aNodes[x].aHop2, n2)
                    ok
                next
            next
        next

    func determine3Hops
        for x = 1 to len(aNodes)
            aNodes[x].aHop3 = []
            for nNeighbor in aNodes[x].aHop2
                add(aNodes[x].aHop3, nNeighbor)
                for n2 in aNodes[nNeighbor].aHop1
                    if n2 != x
                        add(aNodes[x].aHop3, n2)
                    ok
                next
            next
        next

    # ---------------------------------------------------------------
    # Connectivity check (original CheckNodes)
    #
    # Grows a connected group of nodes from the first usable link, ignoring
    # every link that touches node nSkip. When aSub is a list, only links
    # whose two ends are both inside aSub are used.
    # Returns the list of nodes reached.
    # ---------------------------------------------------------------

    # neighbors of every node, built from the links (call before checkNodes)
    func buildAdjacency aConnections
        nMax = len(aNodes)
        aAdj = list(nMax)
        for x = 1 to nMax
            aAdj[x] = []
        next
        for aConn in aConnections
            add(aAdj[aConn[1]], aConn[2])
            add(aAdj[aConn[2]], aConn[1])
        next

    # nodes reached (flood fill) from the first usable link, ignoring nSkip.
    # With aSub, only links between nodes of aSub are usable.
    func checkNodes aConnections, nSkip, aSub
        nMax = len(aNodes)
        lSub = isList(aSub)
        aAllowed = list(nMax)
        if lSub
            for n in aSub
                aAllowed[n] = 1
            next
        ok
        nStart = 0
        for aConn in aConnections
            nA = aConn[1]
            nB = aConn[2]
            if nA != nSkip and nB != nSkip
                if not lSub or (aAllowed[nA] = 1 and aAllowed[nB] = 1)
                    nStart = nA
                    exit
                ok
            ok
        next
        if nStart = 0  return [] ok
        aSeen = list(nMax)
        aSeen[nStart] = 1
        aActive = [nStart]
        nPos = 1
        while nPos <= len(aActive)
            nCur = aActive[nPos]
            nPos++
            for nNext in aAdj[nCur]
                if nNext != nSkip and aSeen[nNext] = 0
                    if not lSub or aAllowed[nNext] = 1
                        aSeen[nNext] = 1
                        aActive + nNext
                    ok
                ok
            next
        end
        return aActive

    # ---------------------------------------------------------------
    # Critical nodes
    # ---------------------------------------------------------------

    # exact answer: does removing the node disconnect the rest of the network ?
    func findCriticalNodes
        nMax = len(aNodes)
        if nMax = 0  return ok
        aConnections = getAllConnections()
        buildAdjacency(aConnections)
        nConnectedNodes = 0
        for oNode in aNodes
            if oNode.nDegree > 0
                nConnectedNodes++
            ok
        next
        for x = 1 to nMax
            if aNodes[x].nDegree > 1
                aActive = checkNodes(aConnections, x, 0)
                if len(aActive) < (nConnectedNodes - 1)
                    aNodes[x].cCritical = "Yes"
                else
                    aNodes[x].cCritical = "No"
                ok
            ok
        next

    # 1-hop rule: are the neighbors still linked to each other without the node ?
    func find1HopUsingRules
        nMax = len(aNodes)
        if nMax = 0  return ok
        aConnections = getAllConnections()
        buildAdjacency(aConnections)
        for x = 1 to nMax
            aSub = aNodes[x].aHop1
            nSubCount = len(aSub)
            if aNodes[x].nDegree > 1
                aActive = checkNodes(aConnections, x, aSub)
                nConnectedNodes = nSubCount + 1
                if len(aActive) < (nConnectedNodes - 1)
                    aNodes[x].cCritical1 = "Yes"
                else
                    aNodes[x].cCritical1 = "No"
                ok
            ok
        next

    func find2HopUsingRules
        findHopUsingRules(2)

    func find3HopUsingRules
        findHopUsingRules(3)

    # 2 and 3 hop rules share the same code: the links are limited to the
    # wider neighborhood, but only reached nodes that are real neighbors count.
    func findHopUsingRules nHop
        nMax = len(aNodes)
        if nMax = 0  return ok
        aConnections = getAllConnections()
        buildAdjacency(aConnections)
        for x = 1 to nMax
            if nHop = 2
                aWide = aNodes[x].aHop2
            else
                aWide = aNodes[x].aHop3
            ok
            if aNodes[x].nDegree > 1
                aActive = checkNodes(aConnections, x, aWide)
                aSub = aNodes[x].aHop1
                nSubCount = len(aSub)
                nAvoid = 0
                for t = 1 to len(aActive)
                    if find(aSub, aActive[t]) = 0
                        nAvoid++
                    ok
                next
                nNetworkSize = len(aActive) - nAvoid
                nConnectedNodes = nSubCount + 1
                if nNetworkSize < (nConnectedNodes - 1)
                    cResult = "Yes"
                else
                    cResult = "No"
                ok
                if nHop = 2
                    aNodes[x].cCritical2 = cResult
                else
                    aNodes[x].cCritical3 = cResult
                ok
            ok
        next

    # run every step in the original order
    func analyze
        findNeighbors()
        findCriticalNodes()
        determine2Hops()
        determine3Hops()
        find1HopUsingRules()
        find2HopUsingRules()
        find3HopUsingRules()
        return statistics()

    # ---------------------------------------------------------------
    # Statistics
    # ---------------------------------------------------------------

    func statistics
        oStats = new NetworkStats
        nMax = len(aNodes)
        if nMax = 0  return oStats ok
        nConnections = 0
        aAccurate = [0,0,0]
        for oNode in aNodes
            if oNode.nDegree = 1
                oStats.nLeafNodes++
            ok
            if oNode.cCritical = "Yes"
                oStats.nCriticalGlobal++
            else
                oStats.nNonCriticalGlobal++
            ok
            aHopResult = [oNode.cCritical1, oNode.cCritical2, oNode.cCritical3]
            for h = 1 to 3
                if aHopResult[h] = "Yes"
                    oStats.aCritical[h]++
                else
                    oStats.aNonCritical[h]++
                ok
                if oNode.cCritical = aHopResult[h]
                    aAccurate[h]++
                ok
            next
            nConnections += oNode.nDegree
        next
        oStats.nIntermediateGlobal = oStats.nNonCriticalGlobal - oStats.nLeafNodes
        for h = 1 to 3
            oStats.aIntermediate[h] = oStats.aNonCritical[h] - oStats.nLeafNodes
            oStats.aAccuracy[h] = (aAccurate[h] / nMax) * 100
        next
        oStats.nAvgNodeDegree = nConnections / nMax
        return oStats

    # ---------------------------------------------------------------
    # Files
    # ---------------------------------------------------------------

    # TXT format: blank line, then X and Y on separate lines for each node
    func saveToTXT cFile
        cStr = ""
        for oNode in aNodes
            cStr += nl + "" + oNode.nX + nl + oNode.nY
        next
        write(cFile, cStr)

    # returns true when at least one node was read
    func loadFromTXT cFile
        if not fexists(cFile)  return false ok
        cStr = substr(read(cFile), char(13), "")
        aLines = []
        for cLine in str2list(cStr)
            cLine = trim(cLine)
            if cLine != ""
                aLines + cLine
            ok
        next
        if len(aLines) = 0  return false ok
        aXYR = []
        for x = 1 to len(aLines) step 2
            nX = 0 + aLines[x]
            nY = 0
            if x + 1 <= len(aLines)
                nY = 0 + aLines[x+1]
            ok
            aXYR + [nX, nY, 100]
        next
        setNodes(aXYR)
        return true

    # DBF files go through DBFLib; the three numeric fields are the ones the
    # original Harbour program used (Node_X, Node_Y, Node_R)
    func saveToDBF cFile
        lOK = true
        try
            oDbf = new DBFFile
            oDbf.create(cFile, [
                ["NODE_X", "N", 5, 0],
                ["NODE_Y", "N", 5, 0],
                ["NODE_R", "N", 5, 0]
            ])
            for x = 1 to len(aNodes)
                oDbf.append()
                oDbf.replace("NODE_X", floor(aNodes[x].nX))
                oDbf.replace("NODE_Y", floor(aNodes[x].nY))
                oDbf.replace("NODE_R", floor(aNodes[x].nRange))
            next
            oDbf.close()
        catch
            lOK = false
        done
        return lOK

    # returns true on success
    func loadFromDBF cFile
        if not fexists(cFile)  return false ok
        aXYR = []
        try
            oDbf = new DBFFile
            oDbf.open(cFile)
            oDbf.goTop()
            while not oDbf.isEof()
                if not oDbf.isDeleted()
                    aXYR + [ number(trim("" + oDbf.fieldGet("NODE_X"))),
                             number(trim("" + oDbf.fieldGet("NODE_Y"))),
                             number(trim("" + oDbf.fieldGet("NODE_R"))) ]
                ok
                oDbf.skip(1)
            end
            oDbf.close()
        catch
            return false
        done
        setNodes(aXYR)
        return true

    # ---------------------------------------------------------------
    # Text helper
    # ---------------------------------------------------------------

    # numbers shown like Harbour's alltrim(str(n)): no decimals for whole values
    func fmt n
        if n = floor(n)
            return "" + floor(n)
        ok
        return "" + (floor(n * 100 + 0.5) / 100)
