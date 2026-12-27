// Pegasus Frontend
//
// Created by BozoTheGeek - 27/12/2026
//

import "../common"
import "qrc:/qmlutils" as PegasusUtils
import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Window 2.12

FocusScope {
    id: root

    signal close
    signal openWineConfiguration
    signal openProtonConfiguration
    signal openGameConfiguration

    width: parent.width
    height: parent.height
    
//    anchors.fill: parent
    visible: 0 < (x + width) && x < Window.window.width

    enabled: focus

    property bool launchedAsDialogBox: false

    property var game
    property var system
    //to manage overloading
    property string prefix : game ? "override.oal" : "oal"
    //to manage better title in screen ScreenHeader (if we want to change it during loading)
    property string titleHeader: game ? game.title +  " > Windows Arcade Loader" :
        (system ? system.name + " > Windows Arcade Loader" :
         qsTr("Advanced emulators settings > Windows Arcade Loader") + api.tr)

    property string dumpDir: ""
    property var foundExes: [] // [{ size, relPath, fullPath }]
    property bool isScanningExes: false
    //Your findExesAsyncLike function stays here
    function findExesAsyncLike() {
        if (!dumpDir || isScanningExes) return;
        isScanningExes = true;

        var baseDir = dumpDir.replace(/\/+$/, "");

        // initial depreacted method not fully compatible with pixL
        // var scanCmd =
        //     "if [ -d \"" + baseDir + "\" ]; then " +
        //     "find \"" + baseDir + "\" -maxdepth 3 -type f -iname \"*.exe\" " +
        //     "! -iname \"*redist*\" ! -iname \"*vcredist*\" ! -iname \"*directx*\" ! -iname \"*dxsetup*\" " +
        //     "-printf \"%s|%P\\n\" 2>/dev/null; " +
        //     "fi";

        // Portable command for both GNU/Ubuntu and BusyBox/pixL using POSIX find -exec ... {} + and wc -c
        var scanCmd =
            "if [ -d \"" + baseDir + "\" ]; then " +
            "find \"" + baseDir + "\" -maxdepth 3 -type f -iname \"*.exe\" " +
            "! -iname \"*redist*\" ! -iname \"*vcredist*\" ! -iname \"*directx*\" ! -iname \"*dxsetup*\" " +
            "-exec sh -c 'base=\"$1\"; shift; for f do sz=$(wc -c < \"$f\" 2>/dev/null); rel=${f#\"$base\"/}; printf \"%s|%s\\n\" \"$sz\" \"$rel\"; done' _ \"" + baseDir + "\" {} + 2>/dev/null; " +
            "fi";
        //console.log("scanCmd : " + scanCmd)
        var scanOut = api.internal.system.run(scanCmd);
        //console.log("scanCmd : " + scanOut)
        var list = [];

        if (scanOut && scanOut.trim() !== "") {
            var lines = scanOut.trim().split(/\r?\n/);
            for (var i = 0; i < lines.length; i++) {
                var line = lines[i].trim();
                if (!line) continue;
                var pipeIdx = line.indexOf("|");
                if (pipeIdx === -1) continue;

                var sz = parseInt(line.slice(0, pipeIdx), 10);
                var rel = line.slice(pipeIdx + 1).replace(/\\/g, "/").replace(/^\/+/, "");
                if (!isNaN(sz) && rel) {
                    var item = {
                        size: sz,
                        relPath: rel,
                        fullPath: baseDir + "/" + rel
                    };
                    list.push(item);
                    console.log("  -> [" + (i + 1) + "] " + item.relPath + " (" + item.size + " bytes)");
                }
            }
        }

        foundExes = list;
        isScanningExes = false;
        console.log("EXE found:", foundExes.length);
    }

    Keys.onPressed: {
        if (api.keys.isCancel(event) && !event.isAutoRepeat) {
            event.accepted = true;
            root.close();
        }
    }
    PegasusUtils.HorizontalSwipeArea {
        anchors.fill: parent
        onSwipeRight: root.close()
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: root.close()
    }
    ScreenHeader {
        id: header
        text: titleHeader
        z: 2
    }

    clip: launchedAsDialogBox

    Flickable {
        id: container

        width: content.width
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: header.bottom
        anchors.bottom: parent.bottom

        contentWidth: content.width
        contentHeight: content.height

        Behavior on contentY { PropertyAnimation { duration: 100 } }
        boundsBehavior: Flickable.StopAtBounds
        boundsMovement: Flickable.StopAtBounds

        readonly property int yBreakpoint: height * 0.7
        readonly property int maxContentY: contentHeight - height

        function onFocus(item) {
            if (item.focus)
                contentY = Math.min(Math.max(0, item.y - yBreakpoint), maxContentY);
        }

        Timer {
            id: visibilityThrottle
            interval: 50 // Run check every 50ms during scroll
            repeat: false
            triggeredOnStart: false
            onTriggered: {
                for (var i = 0; i < contentColumn.children.length; i++) {
                    var child = contentColumn.children[i];
                    if (child.hasOwnProperty("parameterName") && child.hasOwnProperty("visibleInFlickable")) {
                        contentColumn.checkVisibility(child);
                    }
                }
            }
        }

        // Trigger check whenever the user scrolls
        onContentYChanged: {
            if(!visibilityThrottle.running)
                visibilityThrottle.start();
        }

        FocusScope {
            id: content

            focus: true
            enabled: focus

            width: contentColumn.width
            height: contentColumn.height

            Column {
                id: contentColumn
                spacing: vpx(5)

                width: launchedAsDialogBox ? root.width * 0.9 : root.width * 0.7
                height: implicitHeight

                Item {
                    width: parent.width
                    height: implicitHeight + vpx(30)
                }

                // Your checkVisibility function stays here
                function checkVisibility(item) {
                    if (!item || !item.visible) return;
                    //console.log("item.parameterName: ",item.parameterName);
                    // mapToItem(container, ...) works because 'container' is
                    // the visual viewport. This returns the position relative
                    // to the top-left of the visible area on screen.
                    var rectInFlickable = item.mapToItem(container, 0, 0);
                    //console.log("rectInFlickable.x : ",rectInFlickable.x);
                    //console.log("rectInFlickable.y : ",rectInFlickable.y);
                    //console.log("container.width : ",container.width);
                    //console.log("container.height : ",container.height);
                    //console.log("item.width : ",item.width);
                    //console.log("item.height : ",item.height);

                    var intersects =
                        rectInFlickable.x < container.width &&
                        rectInFlickable.x + item.width > 0 &&
                        rectInFlickable.y < container.height &&
                        rectInFlickable.y + item.height > 0;

                    //console.log("intersects : ",intersects);

                    if (item.visibleInFlickable !== intersects) {
                        if (intersects) {
                            // Load data only when entering the screen
                            if(item.isMultivalueOption){
                                item.value = api.internal.recalbox.parameterslist.currentName(item.parameterName);
                            }
                            else if(item.isMulticheckOption){
                                item.value = api.internal.recalbox.parameterslist.currentNameChecked(item.parameterName);
                            }
                            item.internalvalue = api.internal.recalbox.parameterslist.currentInternalName(item.parameterName);
                            item.currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                            item.count = api.internal.recalbox.parameterslist.count;
                        }
                        item.visibleInFlickable = intersects;
                    }
                }

                //to display info on selected wine bottle
                SimpleButton {
                    id: optGameInfo
                    visible: game ? true : false
                    width: parseInt(parent.width/4)*3
                    showFocus: false
                    wrapMode: Text.NoWrap
                    launchedAsDialogBox: root.launchedAsDialogBox
                    property string game_path: game ? game.files.get(0).path : ""
                    property string rom_name: {
                        if(optGameInfo.game_path !== ""){
                            var words = optGameInfo.game_path.split('/')
                            //add management of "-" to manage several versions of the same game in the same system
                            //examples naming in this case:
                            //DO6.tp or DO6-1.tp or DO6-proto.tp or DO6-v25.1.tp
                            return words[words.length-1].split('.')[0].split('-')[0];
                        }
                        else return ""
                    }
                    property string game_genre: ""
                    property string exe_path: ""
                    property string exe_md5: ""
                    property string exe_size: ""
                    property string game_id: ""
                    property string exe_arch : "" // 32 or 64 bits
                    property string description: "<br><br><br><br><br>"
                    labelFormat: Text.RichText
                    label: "<u>" + qsTr("Windows Arcade Loader Information for this game:") + "</u>"
                    // Set the format to RichText
                    noteFormat: Text.RichText
                    note:  "<i>" + qsTr("Rom Name:") + "</i>: " + api.tr + "<b>" + rom_name + "</b>" + "<br>" +
                           "<i>" + qsTr("OAL Game ID:") + "</i>: " + api.tr + "<b>" + game_id + "</b>" + "<br>" +
                           //removed to limit number of lines/info already from previous screen in fact
                           //"<i>" + qsTr("Game path:") + "</i>: " + api.tr + "<b>" + game_path + "</b>" + "<br>" +
                           "<i>" + qsTr("Executable Path") + "</i>: " + api.tr + "<b>" + exe_path + "</b>" + "<br>" +
                           "<i>" + qsTr("Executable Size") + "</i>: " + api.tr + "<b>" + exe_size + " " + qsTr("Bytes") + api.tr + "</b>" + "<br>" +
                           "<i>" + qsTr("Executable MD5 HASH") + "</i>: " + api.tr + "<b>" + exe_md5 + "</b>" + "<br>" +
                           "<i>" + qsTr("Executable architecture") + "</i>: " + api.tr + "<b>" + exe_arch
                           //+ "</b>" + "<br>" + description

                    pointerIcon: false

                    Component.onCompleted: {
                        if(optGameInfo){
                            if(optGameInfo.game_path !== ""){
                                dumpDir = optGameInfo.game_path
                                scanTimer.start()
                            }
                        }
                    }

                    //timer to find .exe to identify the game selected
                    Timer {
                        id: scanTimer
                        interval: 100 // Run the timer after 100 ms
                        repeat: false
                        onTriggered: {
                            findExesAsyncLike()
                            isScanningExes = false;
                            var entries = loadOalIndex();
                            var matched = matchOalGameByRelPath(dumpDir, foundExes, entries)
                            if (matched) {
                                console.log("OAL match -> game:", matched.game, "| exe:", matched.exeRelPath);
                                optGameInfo.game_id = matched.game;
                                optGameInfo.exe_path = matched.exeRelPath;
                                optGameInfo.exe_size = matched.size;
                                optGameInfo.exe_md5 = matched.md5;
                                gameInfoTimer.start();
                            } else {
                                console.log("OAL match -> none found");
                            }
                        }
                    }

                    //timer to update game information
                    Timer {
                        id: gameInfoTimer
                        interval: 100 // Run the timer after 100 ms
                        repeat: false
                        running: false
                        triggeredOnStart: false
                        onTriggered: {

                            //System Profiles YAML file format:
                            // # BlazBlue Calamity Trigger (Arc System Works, Taito Type X2) - template,
                            // # override values in userprofiles/typex/blazblue-calamity-trigger.yaml.
                            // system: typex
                            // name: BlazBlue Calamity Trigger

                            // # 4 buttons (b1-b4 -> btn1-b4, default mapping).
                            // env:
                            //   # BlazBlue patch (CRC 0xf9297ecb, Calamity Trigger only -
                            //   # Continuum Shift is the generic build and needs no patches): returns true.
                            //   OAL_PATCHES: "0xECFD0:B801000000C3"
                            //   # The game wants 1280x768 fullscreen, not a mode Wine emulates: use 1280x800
                            //   # (16:10, scaled to the screen by Wine's fullscreen hack).
                            //   OAL_D3D9_FULLSCREEN_SIZE: 1280x800

                            // # Control names (the GUI's mapping rows).
                            // controls:
                            //   b1: A
                            //   b2: B
                            //   b3: C
                            //   b4: D

                            //RFU but to convert from json to yaml
                            // var JSONpath = "/usr/bin/windows-arcade-loader/systemprofiles/" + optGameInfo.game_id + ".yaml";
                            // const fileContent = api.internal.system.run("cat \"" + JSONpath + "\"");
                            // const oalData = JSON.parse(fileContent);

                            // optGameInfo.description = "Platform: <b>" + oalData.platform + "</b><br>" +
                            //               "Known compatibilities:<br>" +
                            //               "+ AMD : " + oalData.amd +
                            //               ((oalData.amd_issues !== null) ? " - issues : " + oalData.amd_issues + "<br>" : "<br>") +
                            //               "+ Intel : " + oalData.intel +
                            //               ((oalData.intel_issues !== null) ? " - issues : " + oalData.intel_issues + "<br>" : "<br>") +
                            //               "+ Nvidia : " + oalData.nvidia +
                            //               ((oalData.nvidia_issues !== null) ? " - issues : " + oalData.nvidia_issues + "<br>" : "<br>") +
                            //               ((oalData.general_issues !== null) ? "General issues : " + oalData.general_issues : "")

                            //console.log("sed -n 's/.*<GameExecutableLocation>\\(.*\\)<\\/GameExecutableLocation>.*/\\1/p' /usr/bin/oal/GameSetup/" + optGameInfo.rom_name + ".xml | tr -d '\\n' | tr -d '\\r'");
                            //optGameInfo.exe_path = api.internal.system.run("sed -n 's/.*<GameExecutableLocation>\\(.*\\)<\\/GameExecutableLocation>.*/\\1/p' /usr/bin/oal/GameSetup/" + optGameInfo.rom_name + ".xml | tr -d '\\n' | tr -d '\\r'");
                            //optGameInfo.exe_path = optGameInfo.exe_path.replace(/\\/g, "/");
                            //check if missing or not
                            if(api.internal.system.run("test -f \"" + optGameInfo.game_path + "/" + optGameInfo.exe_path + "\" && echo \"true\" | tr -d '\\n' | tr -d '\\r'") === "true"){
                                var checkArchCmd = "sh /recalbox/scripts/pixl-arch-exe.sh \"" + optGameInfo.game_path + "/" + optGameInfo.exe_path + "\" | tr -d '\\n' | tr -d '\\r'";
                                //console.log("checkArchCmd : " + checkArchCmd)
                                optGameInfo.exe_arch = api.internal.system.run(checkArchCmd);
                                optGameInfo.exe_path = optGameInfo.exe_path + "<font color='#2ECC71'> (" + qsTr("Found") + api.tr + ")" + "</font>";
                            }
                            else{
                                optGameInfo.exe_path = "<font color='#FF0000'>" + optGameInfo.exe_path + " (" + qsTr("Missing") + api.tr + ")" + "</font>";
                                optGameInfo.exe_arch = qsTr("N/A") + api.tr;
                            }
                        }
                    }

                    Rectangle {
                        color: "transparent"
                        height: parseInt(parent.width/4) + vpx(15)
                        width: parseInt(parent.width/4)
                        anchors.top: parent.top
                        anchors.topMargin: vpx(15)
                        anchors.left: parent.right
                        //anchors.leftMargin: vpx(15)
                        //anchors.right: optWineBottle.right
                        //anchors.rightMargin: vpx(15)

                        visible: true

                        // Image {
                        //     id: oalGameLogo
                        //     asynchronous: true
                        //     height: parent.height
                        //     width: parent.width
                        //     source: {
                        //         if(game){
                        //             var path = game.files.get(0).path;
                        //             var words = path.split('/')
                        //             //add management of "-" to manage several versions of the same game in the same system
                        //             //examples naming in this case:
                        //             //DO6.tp or DO6-1.tp or DO6-proto.tp or DO6-v25.1.tp
                        //             var romname = words[words.length-1].split('.')[0].split('-')[0];
                        //             return "file:///usr/bin/oal/Icons/" + romname + ".png";
                        //         }
                        //         else return "";
                        //     }

                        //     // Centering is still fine, it will center the "natural" sized image
                        //     fillMode: Image.PreserveAspectFit
                        //     smooth: true
                        //     visible: true
                        // }
                    }
                }

                SectionTitle {
                    text: qsTr("Game screen") + api.tr
                    first: true
                    symbol: "\uf17f"
                }
                MultivalueOption {
                    id: optOALOption7

                    // set focus only on first item
                    focus: true

                    //property to manage parameter name
                    property string parameterName : prefix + ".screen.resolution"

                    label: qsTr("Screen/Window resolution") + api.tr
                    note: qsTr("To adpat resolution in full screen/windowed") + api.tr

                    // Logic to update visibleInFlickable based on scroll position
                    // This is less efficient as it's checked for ALL items
                    property bool visibleInFlickable: false // Custom property to track visibility
                    // Initial check
                    Component.onCompleted: parent.checkVisibility(this)
                    // check if visibility changed
                    onVisibleChanged: parent.checkVisibility(this)

                    onActivate: {
                        //for callback by parameterslistBox
                        parameterslistBox.parameterName = parameterName;
                        parameterslistBox.callerid = optOALOption7;
                        //to force update of list of parameters
                        api.internal.recalbox.parameterslist.currentName(parameterName);
                        parameterslistBox.model = api.internal.recalbox.parameterslist;
                        parameterslistBox.index = api.internal.recalbox.parameterslist.currentIndex;
                        //to transfer focus to parameterslistBox
                        parameterslistBox.focus = true;
                    }

                    onSelect: {
                        //to force to be on the good parameter selected
                        api.internal.recalbox.parameterslist.currentName(parameterName);
                        //to update index of parameterlist QAbstractList
                        api.internal.recalbox.parameterslist.currentIndex = index;
                        //to force update of display of selected value
                        value = api.internal.recalbox.parameterslist.currentName(parameterName);
                    }

                    onFocusChanged:{
                        if(focus){
                            api.internal.recalbox.parameterslist.currentName(parameterName);
                            currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                            count = api.internal.recalbox.parameterslist.count;
                        }
                        container.onFocus(this)
                    }

                    KeyNavigation.down: optOALOption71
                }
                MultivalueOption {
                    id: optOALOption71

                    //property to manage parameter name
                    property string parameterName : prefix + ".game.resolution"

                    label: qsTr("Internal game resolution") + api.tr
                    note: qsTr("To scale to internal game resolution (for specific case)") + api.tr

                    // Logic to update visibleInFlickable based on scroll position
                    // This is less efficient as it's checked for ALL items
                    property bool visibleInFlickable: false // Custom property to track visibility
                    // Initial check
                    Component.onCompleted: parent.checkVisibility(this)
                    // check if visibility changed
                    onVisibleChanged: parent.checkVisibility(this)

                    onActivate: {
                        //for callback by parameterslistBox
                        parameterslistBox.parameterName = parameterName;
                        parameterslistBox.callerid = optOALOption71;
                        //to force update of list of parameters
                        api.internal.recalbox.parameterslist.currentName(parameterName);
                        parameterslistBox.model = api.internal.recalbox.parameterslist;
                        parameterslistBox.index = api.internal.recalbox.parameterslist.currentIndex;
                        //to transfer focus to parameterslistBox
                        parameterslistBox.focus = true;
                    }

                    onSelect: {
                        //to force to be on the good parameter selected
                        api.internal.recalbox.parameterslist.currentName(parameterName);
                        //to update index of parameterlist QAbstractList
                        api.internal.recalbox.parameterslist.currentIndex = index;
                        //to force update of display of selected value
                        value = api.internal.recalbox.parameterslist.currentName(parameterName);
                    }

                    onFocusChanged:{
                        if(focus){
                            api.internal.recalbox.parameterslist.currentName(parameterName);
                            currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                            count = api.internal.recalbox.parameterslist.count;
                        }
                        container.onFocus(this)
                    }

                    KeyNavigation.down: optOALOption2
                }
                MultivalueOption {
                    id: optOALOption2

                    //property to manage parameter name
                    property string parameterName : prefix + ".windowed"

                    label: qsTr("Windowed") + api.tr
                    note: qsTr("Start as 'windowed' is adviced for some GPU/Game") + api.tr

                    // Logic to update visibleInFlickable based on scroll position
                    // This is less efficient as it's checked for ALL items
                    property bool visibleInFlickable: false // Custom property to track visibility
                    // Initial check
                    Component.onCompleted: parent.checkVisibility(this)
                    // check if visibility changed
                    onVisibleChanged: parent.checkVisibility(this)

                    onActivate: {
                        //for callback by parameterslistBox
                        parameterslistBox.parameterName = parameterName;
                        parameterslistBox.callerid = optOALOption2;
                        //to force update of list of parameters
                        api.internal.recalbox.parameterslist.currentName(parameterName);
                        parameterslistBox.model = api.internal.recalbox.parameterslist;
                        parameterslistBox.index = api.internal.recalbox.parameterslist.currentIndex;
                        //to transfer focus to parameterslistBox
                        parameterslistBox.focus = true;
                    }

                    onSelect: {
                        //to force to be on the good parameter selected
                        api.internal.recalbox.parameterslist.currentName(parameterName);
                        //to update index of parameterlist QAbstractList
                        api.internal.recalbox.parameterslist.currentIndex = index;
                        //to force update of display of selected value
                        value = api.internal.recalbox.parameterslist.currentName(parameterName);
                    }

                    onFocusChanged:{
                        if(focus){
                            api.internal.recalbox.parameterslist.currentName(parameterName);
                            currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                            count = api.internal.recalbox.parameterslist.count;
                        }
                        container.onFocus(this)
                    }

                    KeyNavigation.down: optOALOption6
                }
                ToggleOption {
                    id: optOALOption6
                    label: qsTr("Rotate 'Tate' Game") + api.tr
                    note: qsTr("To rotate gamez from Open Parrot") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".rotate.tate", false)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".rotate.tate",false)){
                            api.internal.recalbox.setBoolParameter(prefix + ".rotate.tate",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optOALOption1
                }

                SectionTitle {
                    text: qsTr("Controllers") + api.tr
                    first: true
                    symbol: "\uf181"
                    symbolFontFamily: globalFonts.ion
                }

                ListModel {
                    id: xinputModel
                    ListElement { name: qsTr("No");   internal: "0"} // as false
                    ListElement { name: qsTr("Yes");  internal: "1"} // as true
                    ListElement { name: qsTr("Auto"); internal: "2"} // as auto mode
                }

                MultivalueOption {
                    id: optOALOption1

                    //property to manage parameter name
                    property string parameterName: prefix + ".xinput";

                    label: qsTr("Xinput") + api.tr
                    note: qsTr("Enable Xinput mode for controllers (auto mapping forced and manage vibration) \nelse Dinput will be used.") + api.tr

                    internalvalue: api.internal.recalbox.getStringParameter(parameterName, "2")

                    property var model: xinputModel //used to store model used
                    property var refid: optOALOption1 //used to provide if to MultivalueBox using generic way

                    /***** begin of replicable part for reuse ********/
                    count: model.count

                    font: globalFonts.awesome

                    onActivate: {
                        if(visible){
                            //for callback by parameterslistBox
                            listModelBox.parameterName = parameterName;
                            listModelBox.callerid = refid;
                            //to force update of list of parameters
                            listModelBox.model = model;
                            listModelBox.index = currentIndex;
                            //to transfer focus to parameterslistBox
                            listModelBox.focus = true;
                        }
                    }

                    onSelect: {
                        if(visible){
                            value = model.get(index).name;
                            internalvalue = model.get(index).internal;
                        }
                    }

                    onInternalvalueChanged: {
                        //console.log("onInternalvalueChanged visible : ",visible);
                        if(visible){
                            if((api.internal.recalbox.getStringParameter(parameterName) !==  internalvalue) || !value){
                                //console.log("internalvalue : ",internalvalue);
                                //only write override .conf file if any value change
                                api.internal.recalbox.setStringParameter(parameterName, internalvalue)
                                for(var i=0; i < model.count; i++){
                                    //console.log("MultivalueOption currentIndex : ",i);
                                    //console.log("modelData.options.get(i).name : ",model.get(i).name);
                                    //console.log("modelData.options.get(i).internal : ",model.get(i).internal);
                                    if(model.get(i).internal === internalvalue){
                                        value = model.get(i).name;
                                        //console.log("value : ",value);
                                        currentIndex = i;
                                    }
                                }
                            }
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    /***** end of replicable part for reuse ********/
                    KeyNavigation.down: optOALDeadZone
                }

                SliderOption {
                    id: optOALDeadZone

                    //property to manage parameter name
                    property string parameterName : prefix + ".deadzone"

                    //property of SliderOption to set
                    label: qsTr("Set dead zone Controller") + api.tr
                    note: qsTr("the default value is 2% (min: 0% - max 30%).") + api.tr
                    // in slider object
                    max : 30
                    min : 0
                    slidervalue : api.internal.recalbox.getIntParameter(parameterName,2)
                    // in text object
                    value: api.internal.recalbox.getIntParameter(parameterName,2) + "%"
                    onActivate: {
                        focus = true;
                    }
                    Keys.onLeftPressed: {
                        api.internal.recalbox.setIntParameter(parameterName,slidervalue);
                        value = slidervalue + "%";
                        sfxNav.play();
                    }
                    Keys.onRightPressed: {
                        api.internal.recalbox.setIntParameter(parameterName,slidervalue);
                        value = slidervalue + "%";
                        sfxNav.play();
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optOALOption32
                }
                MultivalueOption {
                    id: optOALOption32

                    //property to manage parameter name
                    property string parameterName : prefix + ".versus.controller.mapping"

                    label: qsTr("'Versus' games controller mapping") + api.tr
                    note: qsTr("To adapt mappings to your habit/controller/panel") + api.tr

                    // Logic to update visibleInFlickable based on scroll position
                    // This is less efficient as it's checked for ALL items
                    property bool visibleInFlickable: false // Custom property to track visibility
                    // Initial check
                    Component.onCompleted: parent.checkVisibility(this)
                    // check if visibility changed
                    onVisibleChanged: parent.checkVisibility(this)

                    onActivate: {
                        //to force update of list of parameters
                        api.internal.recalbox.parameterslist.currentName(parameterName);
                        parameterslistBox.parameterName = parameterName;

                        //to customize Box display
                        parameterslistBox.has_picture = true;
                        parameterslistBox.firstlist_minimum_width_purcentage = 0.55;
                        parameterslistBox.firstlist_maximum_width_purcentage = 0.55;
                        parameterslistBox.box_maximum_width = 800;
                        parameterslistBox.box_minimum_width = 800;
                        parameterslistBox.has_picture = true;
                        parameterslistBox.max_listitem_displayed = 5;

                        //to force update of list of parameters
                        parameterslistBox.callerid = optOALOption32;
                        parameterslistBox.model = api.internal.recalbox.parameterslist;
                        parameterslistBox.index = api.internal.recalbox.parameterslist.currentIndex;
                        //to transfer focus to parameterslistBox
                        parameterslistBox.focus = true;
                    }

                    onSelect: {
                        //to force to be on the good parameter selected
                        api.internal.recalbox.parameterslist.currentName(parameterName);
                        //to update index of parameterlist QAbstractList
                        api.internal.recalbox.parameterslist.currentIndex = index;
                        //to force update of display of selected value
                        value = api.internal.recalbox.parameterslist.currentName(parameterName);
                    }

                    onFocusChanged:{
                        if(focus){
                            api.internal.recalbox.parameterslist.currentName(parameterName);
                            currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                            count = api.internal.recalbox.parameterslist.count;
                        }
                        container.onFocus(this)
                    }

                    KeyNavigation.down: optOALOption33
                }
                ToggleOption {
                    id: optOALOption33

                    property string parameterName: prefix + ".switch.dpad.leftstick"

                    label: qsTr("Switch D-PAD/Left Stick") + api.tr
                    note: qsTr("Enable possibility to switch to left stick if we prefer") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(parameterName,false) //deactivated by default to use DPAD in priority for versus game
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(parameterName,false)){
                            api.internal.recalbox.setBoolParameter(parameterName,checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optOALMenuService
                }
                ToggleOption {
                    id: optOALMenuService

                    property string parameterName: prefix + ".menu.service"
                    label: qsTr("Activate Test/Service menu access") + api.tr
                    note: qsTr("Enable accces to Test/Service menu using usually L3/R3 buttons") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(parameterName,false) //deactivated by default
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(parameterName,false)){
                            api.internal.recalbox.setBoolParameter(parameterName,checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optOALAdvancedConf
                }

                // SectionTitle {
                //     text: qsTr("'Game' configuration") + api.tr
                //     first: true
                //     symbol: "\uf179"
                // }

                // ToggleOption {
                //     id: optOALOption3
                //     label: qsTr("Frame limiter") + api.tr
                //     note: qsTr("Activated to prevent games running too fast") + api.tr

                //     checked: api.internal.recalbox.getBoolParameter(prefix + ".framelimiter", true)
                //     onCheckedChanged: {
                //        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".framelimiter",true)){
                //            api.internal.recalbox.setBoolParameter(prefix + ".framelimiter",checked);
                //        }
                //     }
                //     onFocusChanged: container.onFocus(this)
                //     KeyNavigation.down: optOALOption6
                // }
                // ToggleOption {
                //     id: optOALOption31
                //     label: qsTr("Force Free Play") + api.tr
                //     note: qsTr("Activate Free Play automatically if manageable by emulator") + api.tr

                //     checked: api.internal.recalbox.getBoolParameter(prefix + ".force.freeplay", true)
                //     onCheckedChanged: {
                //         if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".force.freeplay",true)){
                //             api.internal.recalbox.setBoolParameter(prefix + ".force.freeplay",checked);
                //         }
                //     }
                //     onFocusChanged: container.onFocus(this)
                //     KeyNavigation.down: optOALAdvancedConf
                // }

                ToggleOption {
                    id: optOALAdvancedConf
                    SectionTitle {
                        text: qsTr("'Advanced' configuration") + api.tr
                        first: true
                        symbol: "\uf412"
                    }
                    checked: api.internal.recalbox.getBoolParameter(prefix + ".advanced.configuration", false)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".advanced.configuration",false)){
                            api.internal.recalbox.setBoolParameter(prefix + ".advanced.configuration",checked);

                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optGameConfiguration
                }
                SimpleButton {
                    id: optGameConfiguration
                    visible: (game && optOALAdvancedConf.checked) ? true : false
                    label: qsTr("OAL 'Game' configuration") + api.tr
                    note: qsTr("To customize directly configuration especially for this game\n(only applied if 'Advanced' configuration activated)") + api.tr
                    onActivate: {
                        focus = true;
                        root.openGameConfiguration();
                    }
                    onFocusChanged: container.onFocus(this)
                    //pointer moved in SimpleButton desactived on default
                    pointerIcon: true
                    KeyNavigation.down: optOALOption4
                }
                ToggleOption {
                    id: optOALOption4
                    label: qsTr("Launch UI first") + api.tr
                    note: qsTr("Start UI first to be able to change/verify conf if needed.\n(only applied if 'Advanced' configuration activated and need mouse/keyboard to navigate)") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".launch.ui", false)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".launch.ui",false)){
                            api.internal.recalbox.setBoolParameter(prefix + ".launch.ui",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optOALOption8
                    visible: optOALAdvancedConf.checked
                }
                ToggleOption {
                    id: optOALOption8
                    label: qsTr("Use UI Game Profile(s) if exists") + api.tr
                    note: qsTr("To let you use your own Game/Controller Settings.\n(only applied if 'Advanced' configuration activated and for testing usually)") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".keep.userprofile.from.ui", false)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".keep.userprofile.from.ui",false)){
                            api.internal.recalbox.setBoolParameter(prefix + ".keep.userprofile.from.ui",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optOALOption81
                    visible: optOALAdvancedConf.checked
                }
                ToggleOption {
                    id: optOALOption81
                    visible: optOALAdvancedConf.checked ? (optOALOption8.checked === true ? false : true) : false
                    label: qsTr("Overwrite UI Game Profile(s) by pixL") + api.tr
                    note: qsTr("To have generated Game/Controller Settings from UI\n(as default)") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".save.userprofile.for.ui", true)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".save.userprofile.for.ui",true)){
                            api.internal.recalbox.setBoolParameter(prefix + ".save.userprofile.for.ui",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optOALOption5
                }
                ToggleOption {
                    id: optOALOption5
                    label: qsTr("Show launcher") + api.tr
                    note: qsTr("To show launcher console from Open Parrot\n(only applied if 'Advanced' configuration activated)") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".show.launcher", false)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".show.launcher",false)){
                            api.internal.recalbox.setBoolParameter(prefix + ".show.launcher",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optOALRunnerConf
                    visible: optOALAdvancedConf.checked
                }

                ToggleOption {
                    id: optOALRunnerConf
                    SectionTitle {
                        text: qsTr("'Runner' configuration") + api.tr
                        first: true
                        symbol: "\uf26f" //TO DO: fusee ?!
                        symbolFontFamily: globalFonts.ion
                    }
                    checked: api.internal.recalbox.getBoolParameter(prefix + ".runner.configuration", false)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".runner.configuration",false)){
                            api.internal.recalbox.setBoolParameter(prefix + ".runner.configuration",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optOALRunnerType
                }
                MultivalueOption {
                    id: optOALRunnerType

                    //property to manage parameter name
                    property string parameterName : prefix + ".runner.type"

                    label: qsTr("'Runner' type used to launch Windows Arcade Loader") + api.tr
                    note: qsTr("To manage different cases (if needed)") + api.tr

                    // Logic to update visibleInFlickable based on scroll position
                    // This is less efficient as it's checked for ALL items
                    property bool visibleInFlickable: false // Custom property to track visibility
                    // Initial check
                    Component.onCompleted: parent.checkVisibility(this)
                    // check if visibility changed
                    onVisibleChanged: parent.checkVisibility(this)

                    onActivate: {
                        //for callback by parameterslistBox
                        parameterslistBox.parameterName = parameterName;
                        parameterslistBox.callerid = optOALRunnerType;
                        //to force update of list of parameters
                        api.internal.recalbox.parameterslist.currentName(parameterName);
                        parameterslistBox.model = api.internal.recalbox.parameterslist;
                        parameterslistBox.index = api.internal.recalbox.parameterslist.currentIndex;
                        //to transfer focus to parameterslistBox
                        parameterslistBox.focus = true;
                    }

                    onSelect: {
                        //to force to be on the good parameter selected
                        api.internal.recalbox.parameterslist.currentName(parameterName);
                        //to update index of parameterlist QAbstractList
                        api.internal.recalbox.parameterslist.currentIndex = index;
                        //to force update of display of selected value
                        value = api.internal.recalbox.parameterslist.currentName(parameterName);
                    }

                    onFocusChanged:{
                        if(focus){
                            api.internal.recalbox.parameterslist.currentName(parameterName);
                            currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                            count = api.internal.recalbox.parameterslist.count;
                        }
                        container.onFocus(this)
                    }

                    KeyNavigation.down: optWineConfiguration
                    visible: optOALRunnerConf.checked
                }
                SimpleButton {
                    id: optWineConfiguration
                    visible: optOALRunnerConf.checked && (optOALRunnerType.value === "Wine") ? true : false
                    label: qsTr("'Wine' configuration") + api.tr
                    onActivate: {
                        focus = true;
                        root.openWineConfiguration();
                    }
                    onFocusChanged: container.onFocus(this)
                    //pointer moved in SimpleButton desactived on default
                    pointerIcon: true
                    KeyNavigation.down: optProtonConfiguration
                }
                SimpleButton {
                    id: optProtonConfiguration
                    visible: optOALRunnerConf.checked && (optOALRunnerType.value === "Proton") ? true : false
                    label: qsTr("'Proton' configuration") + api.tr
                    onActivate: {
                        focus = true;
                        root.openProtonConfiguration();
                    }
                    onFocusChanged: container.onFocus(this)
                    //pointer moved in SimpleButton desactived on default
                    pointerIcon: true
                }

                Item {
                    width: parent.width
                    height: launchedAsDialogBox ? implicitHeight + vpx(50) : implicitHeight + vpx(30)
                }
            }
        }
    }

    MultivalueBox {
        id: listModelBox
        z: 3

        //properties to manage parameter
        property string parameterName
        property MultivalueOption callerid

        //to use index from parameterlist QAbstractList
        //index: callerid.currentIndex
        //reuse same model
        //model: callerid.modelData.options
        onClose: content.focus = true
        onSelect: {
            callerid.keypressed = true;
            callerid.currentIndex = index;
            callerid.value = model.get(index).name;
            callerid.internalvalue = model.get(index).internal;
        }
    }

    MultivalueBox {
        id: parameterslistBox
        z: 3

        //properties to manage parameter
        property string parameterName
        property MultivalueOption callerid

        //to use index from parameterlist QAbstractList
        index: api.internal.recalbox.parameterslist.currentIndex
        //reuse same model
        model: api.internal.recalbox.parameterslist
        onClose: content.focus = true
        onSelect: {
          //console.log("onSelect - callerid.parameterName : " + callerid.parameterName);
          //console.log("onSelect - index : " + index.toString());
            callerid.keypressed = true;
            //to use the good parameter
            api.internal.recalbox.parameterslist.currentName(callerid.parameterName);
            //to update index of parameterlist QAbstractList
            api.internal.recalbox.parameterslist.currentIndex = index;
            //to force update of display of selected value
            callerid.value = api.internal.recalbox.parameterslist.currentName(callerid.parameterName);
          //console.log("onSelect - callerid.value : " + callerid.value);
            callerid.currentIndex = api.internal.recalbox.parameterslist.currentIndex;
          //console.log("onSelect - callerid.currentIndex : " + callerid.currentIndex.toString());
            callerid.count = api.internal.recalbox.parameterslist.count;
        }
    }
    Item {
        id: footer
        width: parent.width
        height: vpx(50)
        anchors.bottom: parent.bottom
        z:2
        visible: launchedAsDialogBox

        //Rectangle for the transparent background
        Rectangle {
            anchors.fill: parent
            color: themeColor.screenHeader
            opacity: 0.75
        }

        //rectangle for the gray line
        Rectangle {
            width: parent.width * 0.97
            height: vpx(1)
            color: "#777"
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
        }

        //for the help to exit
        Rectangle {
            id: backButtonIcon
            height: labelB.height
            width: height
            radius: width * 0.5
            border { color: "#777"; width: vpx(1) }
            color: "transparent"
            visible: {
                return true;
            }

            anchors {
                right: labelB.left
                verticalCenter: parent.verticalCenter
                verticalCenterOffset: vpx(1)
                margins: vpx(10)
            }
            Text {
                text: "B"
                color: "#777"
                font {
                    family: global.fonts.sans
                    pixelSize: parent.height * 0.7
                }
                anchors.centerIn: parent
            }
        }

        Text {
            id: labelB
            text: qsTr("Back") + api.tr
            verticalAlignment: Text.AlignTop
            visible: {
                return true;
            }

            color: "#777"
            font {
                family: global.fonts.sans
                pixelSize: vpx(22)
                capitalization: Font.SmallCaps
            }
            anchors {
                verticalCenter: parent.verticalCenter
                verticalCenterOffset: vpx(-1)
                right: parent.right; rightMargin: parent.width * 0.015
            }
        }
    }
}
