// Pegasus Frontend
//
// Created by BozoTheGeek 01/08/2025
//

import "common"
import "qrc:/qmlutils" as PegasusUtils
import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Window 2.12

FocusScope {
    id: root

    signal close

    width: parent.width
    height: parent.height
    
    //anchors.fill: parent
    visible: 0 < (x + width) && x < Window.window.width

    enabled: focus

    property string emulator;
    property bool launchedAsDialogBox: false

    property var game
    property var system
    //to manage overloading
    property string prefix : game ? ("override." + emulator) : emulator
    //to manage better title in screen ScreenHeader (if we want to change it during loading)
    property string titleHeader: game ? game.title +  " > " + emulator + " > " + qsTr("Proton configuration") + api.tr :
        (system ? system.name + " > " + emulator + " > " + qsTr("Proton configuration") + api.tr :
         emulator + " > " + qsTr("Proton configuration") + api.tr)
    //function to elide text string from right
    function elideStringFromRight(text, maxLength) {
      if (text.length > maxLength) {
        return text.substring(0, maxLength - 3) + '...';
      }
      return text;
    }

    //function to elide text string from left
    function elideStringFromLeft(text, maxLength) {
      if (text.length > maxLength) {
        return '...' + text.substring(text.length - (maxLength - 3));
      }
      return text;
    }

    function startsWithDigit(str) {
            return typeof str === "string" && /^\d/.test(str);
    }

    /**
     * Generates an 8-digit ID based on a CRC32 hash of three values.
     * Mirroring the logic of Python's zlib.crc32(combined) % 100_000_000.
     */
    function generate8DigitId(val1, val2, val3) {
        var combined = val1 + "|" + val2 + "|" + val3;
        console.log("combined : " + combined);

        // 1. Create the table locally if it doesn't exist
        // Using a static-like pattern in JS
        if (typeof generate8DigitId.crcTable === 'undefined') {
            generate8DigitId.crcTable = [];
            for (var n = 0; n < 256; n++) {
                var c = n;
                for (var k = 0; k < 8; k++) {
                    c = ((c & 1) ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1));
                }
                generate8DigitId.crcTable[n] = c;
            }
        }

        var table = generate8DigitId.crcTable;
        var crc = 0 ^ (-1); // Equivalent to 0xFFFFFFFF

        // 2. Process characters
        for (var i = 0; i < combined.length; i++) {
            var code = combined.charCodeAt(i);

            // Handling UTF-8 encoding for multi-byte characters
            if (code < 0x80) {
                crc = (crc >>> 8) ^ table[(crc ^ code) & 0xFF];
            } else if (code < 0x800) {
                crc = (crc >>> 8) ^ table[(crc ^ (192 | (code >> 6))) & 0xFF];
                crc = (crc >>> 8) ^ table[(crc ^ (128 | (code & 63))) & 0xFF];
            } else {
                crc = (crc >>> 8) ^ table[(crc ^ (224 | (code >> 12))) & 0xFF];
                crc = (crc >>> 8) ^ table[(crc ^ (128 | ((code >> 6) & 63))) & 0xFF];
                crc = (crc >>> 8) ^ table[(crc ^ (128 | (code & 63))) & 0xFF];
            }
        }

        // 3. Finalize and force unsigned 32-bit
        var finalCrc = (crc ^ (-1)) >>> 0;
        console.log("finalCrc : " + finalCrc);

        console.log("finalCrc % 100000000 : " + finalCrc % 100000000);
        return (finalCrc % 100000000).toString().padStart(8, '0');
    }

    function removeExistingValues(firstString, secondString) {
        // 1. Convert the first string into an array of words
        // The regex /\s+/ splits by any whitespace (space, tabs, or newlines)
        let firstArray = firstString.split(/\s+/);
        //console.log("firstArray : " + firstArray)
        // 2. Convert the second string into an array
        let secondArray = secondString.split(/\s+/);
        //console.log("secondArray : " + secondArray)

        // 3. Filter the first array: Keep item ONLY if it's NOT in the second array
        let filteredArray = firstArray.filter(item => {
            return secondArray.indexOf(item) === -1;
        });
        //console.log("filteredArray : " + filteredArray)
        // 4. Join the result back into a space-separated string
        return filteredArray.join(" ");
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

                //put from here options
                //****************************** section to manage wine version of this emulator*****************************************
                SectionTitle {
                    text: qsTr("Proton 'Bottle' configuration") + api.tr
                    first: true
                    symbol: "\uf2f2"
                    symbolFontFamily: globalFonts.ion
                }
                MultivalueOption {
                    id: optProtonBottle

                    //property to manage parameter name
                    property string parameterName : {
                        if(optProtonCommonPrefixBase.checked == true){
                            prefix + ".protonbottle"
                        }
                        else {
                            prefix + "." + emulator + ".protonbottle"
                        }
                    }
                    // set focus only on first item
                    focus: true

                    label: qsTr("Proton 'bottle' to use") + api.tr
                    note: qsTr("Select existing one or 'New bottle' to create one") + api.tr

                    //keep usual method of loading for this first list to force to be check as first one
                    //because impact a lot the display of other parameter lists ;-)
                    value: api.internal.recalbox.parameterslist.currentName(parameterName)
                    internalvalue: api.internal.recalbox.parameterslist.currentInternalName(parameterName)
                    currentIndex: api.internal.recalbox.parameterslist.currentIndex
                    count: api.internal.recalbox.parameterslist.count

                    // // Logic to update visibleInFlickable based on scroll position
                    // // This is less efficient as it's checked for ALL items
                    // property bool visibleInFlickable: false // Custom property to track visibility
                    // // Initial check
                    // Component.onCompleted: parent.checkVisibility(this)
                    // // check if visibility changed
                    // onVisibleChanged: parent.checkVisibility(this)

                    onActivate: {
                        //for callback by parameterslistBox
                        parameterslistBox.parameterName = parameterName;
                        parameterslistBox.callerid = optProtonBottle;
                        //to force update of list of parameters
                        api.internal.recalbox.parameterslist.currentName(parameterName);
                        parameterslistBox.model = api.internal.recalbox.parameterslist;
                        parameterslistBox.index = api.internal.recalbox.parameterslist.currentIndex;
                        //to transfer focus to parameterslistBox
                        parameterslistBox.focus = true;
                    }

                    onInternalvalueChanged: {
                        //console.log("onSelect - internalvalue: '", internalvalue, "'");
                        if(internalvalue !== ""){
                            optBottleInfo.visible = true;
                            wineInfoTimer.triggeredOnStart = true;
                            wineInfoTimer.start();
                        }
                        else{
                            optBottleInfo.visible = false;
                            //reset color
                            optProtonBottle.color = themeColor.textValue;
                            //in addition, we are writing empty value to force update of override if needed
                            //when bottle is deleted for example and from an other game/system for proton
                            api.internal.recalbox.setStringParameter(parameterName, "")
                        }
                    }

                    onSelect: {
                        //to force to be on the good parameter selected
                        api.internal.recalbox.parameterslist.currentName(parameterName);
                        //to update index of parameterlist QAbstractList
                        api.internal.recalbox.parameterslist.currentIndex = index;
                        //to force update of display of selected value
                        value = api.internal.recalbox.parameterslist.currentName(parameterName);
                        internalvalue = api.internal.recalbox.parameterslist.currentInternalName(parameterName);
                    }

                    onFocusChanged:{
                        if(focus){
                            api.internal.recalbox.parameterslist.currentName(parameterName);
                            currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                            count = api.internal.recalbox.parameterslist.count;
                        }
                        container.onFocus(this)
                    }
                    KeyNavigation.down: btnCleanSelectedBottle
                }

                //to display info on selected wine bottle
                SimpleButton {
                    id: optBottleInfo
                    visible: false
                    width: parseInt(parent.width/5)*4
                    showFocus: false
                    wrapMode: Text.NoWrap
                    launchedAsDialogBox: root.launchedAsDialogBox
		    //from base installation
                    property string bottle_name: ""
                    property string bottle_path: ""
                    property string bottle_size : ""
                    property string bottle_engine : ""
                    property string bottle_appimage : ""
                    property string bottle_arch : "" //win32/win64/wow64 (usually always to 64 bits with proton)
                    property string bottle_winver : "" //win95 to win11
                    property string bottle_env : ""
                    //from renderer installation
                    property string renderer_layer_size : ""
                    property string renderer_layer_name : ""
                    property string renderer_layer_path : ""
                    property string renderer_env : ""
                    //from emulatorfix
                    property string emulator_layer_size : ""
                    property string emulator_layer_name : ""
                    property string emulator_layer_path : ""
                    property string emulator_env : ""
                    //from systemfix
                    property string system_layer_size : ""
                    property string system_layer_name : ""
                    property string system_layer_path : ""
                    property string system_env : ""
                    //from gamefix
                    property string game_layer_size : ""
                    property string game_layer_name : ""
                    property string game_layer_path : ""
                    property string game_env : ""

                    labelFormat: Text.RichText
                    label: "<u>" + qsTr("Information about selected bottle:") + "</u>"
                    // Set the format to RichText
                    noteFormat: Text.RichText
                    //note:  "<i>" + qsTr("Size") + "</i>: " + api.tr + "<b>" + bottle_size + "</b>" + "<br>" +
                    note:  ((bottle_engine !== "" && bottle_appimage === "") ?   ("<i>" + qsTr("Engine used") + "</i>: " + api.tr + "<b>" + bottle_engine + "</b>" + "<br>") : "") +
                           (bottle_appimage !== "" ? ("<i>" + qsTr("AppImage used") + "</i>: " + api.tr + "<b>" + bottle_appimage + "</b>" + "<br>") : "")  +
                           "<i>" + qsTr("Architecture") + "</i>: " + api.tr + "<b>" + bottle_arch + "</b>" + "<br>" +
                           "<i>" + qsTr("Windows version") + "</i>: " + api.tr + "<b>" + bottle_winver + "</b>" + "<br>" +
                           "<i>" + (optProtonPrefixWithLayers.checked ? qsTr("Env(base)") :  qsTr("Env"))  + "</i>" + " - " + bottle_size + " : " + api.tr + "<b>" + bottle_env + "</b>" + "<br>" +
                           ((renderer_env && optProtonPrefixWithLayers.checked) ? ("<i>" + qsTr("Env (renderer)") + "</i>" + " - " + renderer_layer_size + " : " + api.tr + "<b>" + renderer_env + "</b>" + "<br>")  : "") +
                           ((emulator_env && optProtonPrefixWithLayers.checked && optProtonPrefixWithEmulatorfixes.checked) ? ("<i>" + qsTr("Env (emulator tricks)") + "</i>" + " - " + emulator_layer_size + " : " + api.tr + "<b>'" + emulator_env + "'</b>" + "<br>") : "") +
                           ((system_env && optProtonPrefixWithLayers.checked && optProtonPrefixWithSystemfixes.checked) ? ("<i>" + qsTr("Env (system tricks)") + "</i>" + " - " + system_layer_size + " : " + api.tr + "<b>" + system_env + "</b>" + "<br>")  : "") +
                           ((game_env && optProtonPrefixWithLayers.checked && optProtonPrefixWithGamefixes.checked) ? ("<i>" + qsTr("Env (game tricks)") + "</i>" + " - " + game_layer_size + " : " + api.tr + "<b>" + game_env + "</b>" + "<br>") : "")

                    Component.onCompleted: {
                        wineInfoTimer.triggeredOnStart = false;
                        wineInfoTimer.start();
                    }
                    pointerIcon: false

                    //timer to update game information
                    Timer {
                        id: wineInfoTimer
                        interval: 600 // Run the timer after 600 ms
                        repeat: false
                        running: false
                        triggeredOnStart: false
                        onTriggered: {
                            //Bottle info
                            optBottleInfo.bottle_name = optProtonBottle.internalvalue.split('/').pop();
                            optBottleInfo.bottle_path = optProtonBottle.internalvalue;
                            //Calculate 8 digit id
                            var dxvk = api.internal.recalbox.getStringParameter(prefix + ".dxvk", "auto")
                            if(dxvk === "") dxvk = "auto";
                            console.log("dxvk : " + dxvk)
                            var vkd3d = api.internal.recalbox.getStringParameter(prefix + ".vkd3d", "auto")
                            if(vkd3d === "") vkd3d = "auto";
                            console.log("vkd3d : " + vkd3d)
                            var dxvknvapi = "none"
                            if(api.internal.recalbox.getBoolParameter(prefix + ".winenvapi", false)){
                                dxvknvapi = api.internal.recalbox.getStringParameter(prefix + ".dxvknvapi", "auto")
                                if(dxvknvapi === "") dxvknvapi = "auto";
                            }
                            console.log("dxvknvapi : " + dxvknvapi)
                            var newId = root.generate8DigitId(dxvk, dxvknvapi, vkd3d);
                            console.log("graphics ID generated : " + newId)
                            //Renderer info (if exists)
                            //-> RFU: not used in proton for the moment DXVK/VKD3D/DXVKNVAPI are already installed in base
                            optBottleInfo.renderer_layer_name = optProtonBottle.internalvalue.split('/').pop() + "@graphics_" + newId;
                            optBottleInfo.renderer_layer_path = optProtonBottle.internalvalue + "@graphics_" + newId;
                            console.log("optBottleInfo.renderer_layer_path: " + optBottleInfo.renderer_layer_path);
                            //Emulator info (if exists)
                            optBottleInfo.emulator_layer_name = optProtonBottle.internalvalue.split('/').pop() + "@" + (emulator ? emulator : "");
                            optBottleInfo.emulator_layer_path = optProtonBottle.internalvalue + "@" + (emulator ? emulator : "");
                            console.log("optBottleInfo.emulator_layer_path: " + optBottleInfo.emulator_layer_path);
                            //System info (if exists)
                            optBottleInfo.system_layer_name = optProtonBottle.internalvalue.split('/').pop() + "@" + (system ? system.name : (game ? game.collections.get(0).shortName : ""));
                            optBottleInfo.system_layer_path = optProtonBottle.internalvalue + "@" + (system ? system.name : (game ? game.collections.get(0).shortName : ""));
                            console.log("optBottleInfo.system_layer_path: " + optBottleInfo.system_layer_path);
                            //Game info (if exists)
                            if(game){
                                var path = game.files.get(0).path; // full path of rom
                                var word = path.split('/'); // to split by /
                                var rom = word[word.length-1].split('.')[0]; // to keep rom name without extension
                                optBottleInfo.game_layer_name = optProtonBottle.internalvalue.split('/').pop() + "@" + rom;
                                optBottleInfo.game_layer_path = optProtonBottle.internalvalue  + "@" + rom;
                            }
                            else{
                                //NA
                                optBottleInfo.game_layer_name = "";
                                optBottleInfo.game_layer_path = "";
                            }
                            console.log("optBottleInfo.game_layer_path: " + optBottleInfo.game_layer_path);

                            //RFU: if wine info is used in the future
                            /*var parts = optBottleInfo.bottle_name.replace(/^\.[^_]*_/, "").split("__")
                            optBottleInfo.bottle_engine = parts[0];
                            if(parts.length > 1){
                                optBottleInfo.bottle_wine = parts[1];
                            }
                            else{
                                optBottleInfo.bottle_wine = "";
                            }*/

                            //to calculate size
                            optBottleInfo.bottle_size = "";
                            api.internal.system.runAsync("du -sh \"" + optBottleInfo.bottle_path + "\" | awk '{print $1}' | tr -d '\\n' | tr -d '\\r' > \"/tmp/" + optBottleInfo.bottle_name + ".size\"", "thread");
                            //to get architecture
                            //example: sed -n 's/^#arch=//p' user.reg
                            optBottleInfo.bottle_arch = api.internal.system.run("sed -n 's/^#arch=//p' \"" + optBottleInfo.bottle_path + "/pfx/user.reg\" | tr -d '\\n' | tr -d '\\r'");
                            //to get winver
                            optBottleInfo.bottle_winver = api.internal.system.run("grep '\"ProductName\"' " + optBottleInfo.bottle_path + "/pfx/system.reg | grep 'Windows [0-9]' | uniq | cut -d'\"' -f4 | tr -d '\\n' | tr -d '\\r'");
                            optBottleInfo.bottle_winver = optBottleInfo.bottle_winver + " / " + api.internal.system.run("grep '\"ProductName\"=\"Windows' " + optBottleInfo.bottle_path + "/pfx/system.reg -B10 | grep -i '\"DisplayVersion\"' | uniq | cut -d'\"' -f4 | tr -d '\\n' | tr -d '\\r'");
                            optBottleInfo.bottle_winver = optBottleInfo.bottle_winver + " / " + api.internal.system.run("grep '\"ProductName\"=\"Windows' " + optBottleInfo.bottle_path + "/pfx/system.reg -B10 | grep -i '\"CurrentVersion\"' | uniq | cut -d'\"' -f4 | tr -d '\\n' | tr -d '\\r'");
                            //to get env details
                            //xargs -n 10 < winetricks.log
                            //keep only 1/2 lines max for the moment (keep 8 verbs max)
                            //"cat " + optBottleInfo.bottle_path + "/pfx/winetricks.log " + optBottleInfo.bottle_path + "/pfx/winetricks.log.forced 2>/dev/null | xargs -n 8 | head -n 4"

                            //get version of proton from bottle selected
                            var protonEngine = optProtonBottle.value.split('(')[0].trim();

                            //get version of dxvk from proton itself
                            optBottleInfo.bottle_env = "dxvk " + api.internal.system.run("cat /usr/proton/" + protonEngine + "/files/lib/wine/dxvk/version").split(' ')[3];
                            //get version of vkd3d from proton itself
                            optBottleInfo.bottle_env = optBottleInfo.bottle_env + " vkd3d-proton " + api.internal.system.run("cat /usr/proton/" + protonEngine + "/files/lib/wine/vkd3d-proton/version").split(' ')[3];
                            //get version of nvapi from proton itself
                            optBottleInfo.bottle_env = optBottleInfo.bottle_env + " nvapi " + api.internal.system.run("cat /usr/proton/" + protonEngine + "/files/lib/wine/nvapi/version").split(' ')[3];

                            optBottleInfo.bottle_env = optBottleInfo.bottle_env + " " + api.internal.system.run("cat " + optBottleInfo.bottle_path + "/pfx/winetricks.log " + optBottleInfo.bottle_path + "/pfx/winetricks.log.forced 2>/dev/null | xargs -n 8 | head -n 6 | tr '\\n' ' ' | tr -d '\\r'").trim();
                            optBottleInfo.renderer_env = api.internal.system.run("cat " + optBottleInfo.renderer_layer_path + "/pfx/winetricks.log " + optBottleInfo.renderer_layer_path + "/pfx/winetricks.log.forced 2>/dev/null | xargs -n 8 | head -n 6 | tr '\\n' ' ' | tr -d '\\r'").trim();
                            optBottleInfo.emulator_env = api.internal.system.run("cat " + optBottleInfo.emulator_layer_path + "/pfx/winetricks.log " + optBottleInfo.emulator_layer_path + "/pfx/winetricks.log.forced 2>/dev/null | xargs -n 8 | head -n 6 | tr '\\n' ' ' | tr -d '\\r'").trim();
                            optBottleInfo.system_env = api.internal.system.run("cat " + optBottleInfo.system_layer_path + "/pfx/winetricks.log " + optBottleInfo.system_layer_path + "/pfx/winetricks.log.forced 2>/dev/null | xargs -n 8 | head -n 6 | tr '\\n' ' ' | tr -d '\\r'").trim();
                            optBottleInfo.game_env = api.internal.system.run("cat " + optBottleInfo.game_layer_path + "/pfx/winetricks.log " + optBottleInfo.game_layer_path + "/pfx/winetricks.log.forced 2>/dev/null | xargs -n 8 | head -n 6 | tr '\\n' ' ' | tr -d '\\r'").trim();

                            //remove "env" info from lower layers and prepare size
                            if(optBottleInfo.renderer_env !==""){
                                optBottleInfo.renderer_env = removeExistingValues(optBottleInfo.renderer_env,optBottleInfo.bottle_env).trim()
                                optBottleInfo.renderer_layer_size = "";
                                api.internal.system.runAsync("du -sh \"" + optBottleInfo.renderer_layer_path + "\" | awk '{print $1}' | tr -d '\\n' | tr -d '\\r' > \"/tmp/" + optBottleInfo.renderer_layer_name + ".size\"", "thread");
                            }
                            if(optBottleInfo.emulator_env !==""){
                                optBottleInfo.emulator_env = removeExistingValues(optBottleInfo.emulator_env,optBottleInfo.bottle_env + " " + optBottleInfo.renderer_env).trim()
                                optBottleInfo.emulator_layer_size = "";
                                api.internal.system.runAsync("du -sh \"" + optBottleInfo.emulator_layer_path + "\" | awk '{print $1}' | tr -d '\\n' | tr -d '\\r' > \"/tmp/" + optBottleInfo.emulator_layer_name + ".size\"", "thread");
                            }
                            if(optBottleInfo.system_env !==""){
                                optBottleInfo.system_env = removeExistingValues(optBottleInfo.system_env,optBottleInfo.bottle_env + " " + optBottleInfo.renderer_env + " " + optBottleInfo.emulator_env).trim()
                                optBottleInfo.system_layer_size = "";
                                api.internal.system.runAsync("du -sh \"" + optBottleInfo.system_layer_path + "\" | awk '{print $1}' | tr -d '\\n' | tr -d '\\r' > \"/tmp/" + optBottleInfo.system_layer_name + ".size\"", "thread");
                            }
                            if(optBottleInfo.game_env !==""){
                                optBottleInfo.game_env = removeExistingValues(optBottleInfo.game_env,optBottleInfo.bottle_env + " " + optBottleInfo.renderer_env + " " + optBottleInfo.emulator_env + " " + optBottleInfo.system_env).trim()
                                optBottleInfo.game_layer_size = "";
                                api.internal.system.runAsync("du -sh \"" + optBottleInfo.game_layer_path + "\" | awk '{print $1}' | tr -d '\\n' | tr -d '\\r' > \"/tmp/" + optBottleInfo.game_layer_name + ".size\"", "thread");
                            }
                            directorySizeTimer.start();

                            console.log("optBottleInfo.bottle_env : '" + optBottleInfo.bottle_env + "'")
                            console.log("optBottleInfo.renderer_env : '" + optBottleInfo.renderer_env + "'")
                            console.log("optBottleInfo.emulator_env : '" + optBottleInfo.emulator_env + "'")
                            console.log("optBottleInfo.system_env : '" + optBottleInfo.system_env + "'")
                            console.log("optBottleInfo.game_env : '" + optBottleInfo.game_env + "'")

                            //reset color
                            optProtonBottle.color = themeColor.textValue;
                            //check if AppImage file exists
                            if(api.internal.system.run("test -f \"/usr/proton/" + optBottleInfo.bottle_engine + ".AppImage\" && echo \"true\" | tr -d '\\n' | tr -d '\\r'") === "true"){
                                optBottleInfo.bottle_appimage = optBottleInfo.bottle_engine + ".AppImage";
                            }
                            else{
                                optBottleInfo.bottle_appimage = "";
                                //check if engine "directory" exists
                                console.log("test -d \"/usr/wine/" + optBottleInfo.bottle_engine + "\" && echo \"true\" | tr -d '\\n' | tr -d '\\r'")
                                if(api.internal.system.run("test -d \"/usr/proton/" + optBottleInfo.bottle_engine + "\" && echo \"true\" | tr -d '\\n' | tr -d '\\r'") !== "true"){
                                    optBottleInfo.bottle_engine = optBottleInfo.bottle_engine + " " + "<font color='#FF0000'>" + qsTr("(missing - need to re-install before to use this prefix)") + api.tr + "</font>";
                                    optProtonBottle.color = "red";
                                }
                            }
                        }
                    }

                    //timer to update game information
                    Timer {
                        id: directorySizeTimer
                        interval: 500 // Run the timer every 500 ms
                        repeat: true
                        running: false
                        triggeredOnStart: true
                        onTriggered: {
                            if(optBottleInfo.renderer_env !==""){
                                optBottleInfo.renderer_layer_size = api.internal.system.run("cat \"/tmp/" + optBottleInfo.renderer_layer_name + ".size\"");
                                optBottleInfo.renderer_layer_size = optBottleInfo.renderer_layer_size + qsTr("B") + api.tr;
                            }
                            if(optBottleInfo.game_env !==""){
                                optBottleInfo.game_layer_size = api.internal.system.run("cat \"/tmp/" + optBottleInfo.game_layer_name + ".size\"");
                                optBottleInfo.game_layer_size = optBottleInfo.game_layer_size + qsTr("B") + api.tr;
                            }
                            else if(optBottleInfo.emulator_env !==""){
                                optBottleInfo.emulator_layer_size = api.internal.system.run("cat \"/tmp/" + optBottleInfo.emulator_layer_name + ".size\"");
                                optBottleInfo.emulator_layer_size = optBottleInfo.emulator_layer_size + qsTr("B") + api.tr;
                            }
                            else if(optBottleInfo.system_env !==""){
                                optBottleInfo.system_layer_size = api.internal.system.run("cat \"/tmp/" + optBottleInfo.system_layer_name + ".size\"");
                                optBottleInfo.system_layer_size = optBottleInfo.system_layer_size + qsTr("B") + api.tr;
                            }
                            optBottleInfo.bottle_size = api.internal.system.run("cat \"/tmp/" + optBottleInfo.bottle_name + ".size\"");
                            if(startsWithDigit(optBottleInfo.bottle_size)) {
                                optBottleInfo.bottle_size = optBottleInfo.bottle_size + qsTr("B") + api.tr;
                            }
                            else optBottleInfo.bottle_size = qsTr("no valid size detected") + api.tr;
                            running = false; //to stop the timer
                        }
                    }

                    Rectangle {
                        color: "transparent"
                        height: vpx(150)
                        width: parseInt(parent.width/5)
                        anchors.top: parent.top
                        anchors.topMargin: vpx(15)
                        anchors.left: parent.right
                        //anchors.leftMargin: vpx(15)
                        //anchors.right: optProtonBottle.right
                        //anchors.rightMargin: vpx(15)


                        visible: true

                        Image {
                            id: enginelogo
                            asynchronous: true
                            height: parent.height
                            width: parent.width
                            source: {
                                // Store it in a temporary variable to avoid calling toLowerCase() multiple times
                                let name = optBottleInfo.bottle_name.toLowerCase();
                                if(name.includes("ge") && name.includes("proton"))
                                    return "qrc:/frontend/assets/ge-proton-short.png"
                                if(name.includes("umu") && name.includes("proton"))
                                    return "qrc:/frontend/assets/owc.png" // umu-proton come from "Open Wine Components" repo
                                return "";
                            }
                            //anchors.verticalCenter: parent.verticalCenter
                            //anchors.horizontalCenter: parent.horizontalCenter

                            // Centering is still fine, it will center the "natural" sized image
                            //anchors.centerIn: parent
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            visible: true
                        }

                        /*Image {
                            id: emulatorlogo
                            asynchronous: true
                            height: vpx(40)
                            source: {
                                return "qrc:/frontend/assets/" + emulator + ".png"
                            }
                            //anchors.centerIn: parent

                            anchors.verticalCenter: enginelogo.bottom
                            anchors.horizontalCenter: enginelogo.right
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            visible: true
                        }*/
                    }
                }

                // to clean/delete "bottle" selected
                SimpleButton {
                    id: btnCleanSelectedBottle
                    showFocus: false
                    Rectangle {
                        id: containerValidateSelectedEmulatorBottles
                        width: parent.width
                        height: parent.height
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: parent.focus ? themeColor.underline : themeColor.secondary
                        opacity : parent.focus ? 1 : 0.3
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: themeColor.textValue
                            font.pixelSize: vpx(30)
                            font.family: globalFonts.ion
                            text : "\uf4c5  " + qsTr("Remove selected Wine bottle (and its layers)") + api.tr
                        }
                    }
                    onActivate: {
                        //to force change of focus
                        confirmDialog.callerid = "btnCleanSelectedBottle"
                        confirmDialog.focus = false;
                        confirmDialog.setSource("../../dialogs/Generic3ChoicesDialog.qml",
                                                { "title": qsTr("Wine Bottle") + api.tr,
                                                  "message": qsTr("Are you sure to delete this bottle ?\n (" + optProtonBottle.value + ")") + api.tr,
                                                  "symbol": "\uf431",
                                                  "symbolfont" : global.fonts.ion,
                                                  "firstchoice": qsTr("Yes") + api.tr,
                                                  "secondchoice": "",
                                                  "thirdchoice": qsTr("No") + api.tr});
                        //to force change of focus
                        confirmDialog.focus = true;
                    }
                    onFocusChanged: container.onFocus(this)
                    visible: optProtonBottle.internalvalue !== "" ? true : false
                    KeyNavigation.down: optProtonEngine
                }

                MultivalueOption {
                    id: optProtonEngine

                    //property to manage parameter name
                    property string parameterName : prefix + ".proton"

                    label: qsTr("Proton 'engine'") + api.tr
                    note: qsTr("Select the one to use, keep 'AUTO' if you don't know") + api.tr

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
                        parameterslistBox.callerid = optProtonEngine;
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
                        internalvalue = api.internal.recalbox.parameterslist.currentInternalName(parameterName);
                    }

                    onFocusChanged:{
                        if(focus){
                            api.internal.recalbox.parameterslist.currentName(parameterName);
                            currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                            count = api.internal.recalbox.parameterslist.count;
                        }
                        container.onFocus(this)
                    }
                    visible: optProtonBottle.internalvalue === "" ? true : false
                    KeyNavigation.down: optProtonPrefixWithLayers
                }
                //RFU
                /*MultivalueOption {
                    id: optProtonAppImage

                    //property to manage parameter name
                    property string parameterName : prefix + ".wineappimage"

                    label: qsTr("Wine AppImage") + api.tr
                    note: qsTr("Select the one to use, keep 'AUTO' if you don't know") + api.tr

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
                        parameterslistBox.callerid = optProtonAppImage;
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
                        internalvalue = api.internal.recalbox.parameterslist.currentInternalName(parameterName);
                    }

                    onFocusChanged:{
                        if(focus){
                            api.internal.recalbox.parameterslist.currentName(parameterName);
                            currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                            count = api.internal.recalbox.parameterslist.count;
                        }
                        container.onFocus(this)
                    }
                    visible: optProtonBottle.internalvalue === "" ? true : false
                    KeyNavigation.down: optProtonArch
                }*/
                //NOT USED, PROTON WILL ALWAYS FORCE ARCHITECTURE TO 64 BITS
                /*MultivalueOption {
                    id: optProtonArch

                    //property to manage parameter name
                    property string parameterName : prefix + ".proton.winearch"

                    label: qsTr("Proton architecture") + api.tr
                    note: qsTr("Select the one to use, keep 'AUTO' if you don't know") + api.tr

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
                        parameterslistBox.callerid = optProtonArch;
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
                        internalvalue = api.internal.recalbox.parameterslist.currentInternalName(parameterName);
                    }

                    onFocusChanged:{
                        if(focus){
                            api.internal.recalbox.parameterslist.currentName(parameterName);
                            currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                            count = api.internal.recalbox.parameterslist.count;
                        }
                        container.onFocus(this)
                    }
                    visible: optProtonBottle.internalvalue === "" ? true : false
                    //RFU: KeyNavigation.down: optWindowsVersion
                    KeyNavigation.down: optProtonSoftRenderer
                }*/
                //RFU
                /*MultivalueOption {
                    id: optWindowsVersion

                    //property to manage parameter name
                    property string parameterName : prefix + ".winver"

                    label: qsTr("Windows version") + api.tr
                    note: qsTr("Select the one to use, keep 'AUTO' if you don't know") + api.tr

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
                        parameterslistBox.callerid = optWindowsVersion;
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
            visible: optProtonBottle.internalvalue === "" ? true : false
                    KeyNavigation.down: optProtonSoftRenderer
                }*/
                //NOT USED: better to use overrides from proton fixes
                /*MulticheckOption {
                    id: optProtonDllOverrides

                    //property to manage parameter name
                    property string parameterName : prefix + ".winedlloverrides"

                    label: qsTr("DLL overrides") + api.tr
                    note: qsTr("Select DLL overrides to apply (all selected by default)") + api.tr

                    // Logic to update visibleInFlickable based on scroll position
                    // This is less efficient as it's checked for ALL items
                    property bool visibleInFlickable: false // Custom property to track visibility
                    // Initial check
                    Component.onCompleted: parent.checkVisibility(this)
                    // check if visibility changed
                    onVisibleChanged: parent.checkVisibility(this)

                    onActivate: {
                        //for callback by parameterslistBox
                        parameterscheckBox.parameterName = parameterName;
                        parameterscheckBox.callerid = optProtonDllOverrides;
                        parameterscheckBox.isChecked = api.internal.recalbox.parameterslist.isChecked();
                        //to force update of list of parameters
                        api.internal.recalbox.parameterslist.currentNameChecked(parameterName);
                        parameterscheckBox.model = api.internal.recalbox.parameterslist;
                        parameterscheckBox.index = api.internal.recalbox.parameterslist.currentIndex;
                        //to transfer focus to parameterscheckBox
                        parameterscheckBox.focus = true;
                        //to save previous value and know if we need restart or not finally
                        parameterscheckBox.previousValue = api.internal.recalbox.getStringParameter(parameterName)
                    }

                    onFocusChanged:{
                        if(focus){
                            api.internal.recalbox.parameterslist.currentNameChecked(parameterName);
                            currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                            count = api.internal.recalbox.parameterslist.count;
                            parameterscheckBox.isChecked = api.internal.recalbox.parameterslist.isChecked();
                        }
                        container.onFocus(this)
                    }
                    visible: optProtonBottle.internalvalue === "" && devModeActivated ? true : false
                    KeyNavigation.down: optProtonCommonPrefixBase
                }*/
                //****************************** section to manage Wine layer/fixes of this emulator/system/game *******************************
                SectionTitle {
                    text: qsTr("Wine 'Layer' and 'Fixes' configuration") + api.tr
                    first: true
                    visible: devModeActivated
                    symbol: "\uf22d"
                    symbolFontFamily: globalFonts.ion
                }
                ToggleOption {
                    id: optProtonCommonPrefixBase
                    label: qsTr("Bottle 'Base' common to all emulators") + api.tr
                    note: qsTr("To use a common base and limit number of setups, downloads and sizes (adviced)") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.commonprefixbase", true)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".proton.commonprefixbase", true)){
                            api.internal.recalbox.setBoolParameter(prefix + ".proton.commonprefixbase",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    visible: devModeActivated
                    KeyNavigation.down: optProtonPrefixWithLayers
                }
                ToggleOption {
                    id: optProtonPrefixWithLayers
                    label: qsTr("Bottle with layers") + api.tr
                    note: qsTr("Install dependencies and execute Wine Prefix/Bottle layers\n(per emulator, system or game using a common bottle base)") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.prefixwithlayer", true)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".proton.prefixwithlayer", true)){
                            api.internal.recalbox.setBoolParameter(prefix + ".proton.prefixwithlayer",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    visible: devModeActivated
                    KeyNavigation.down: optProtonPrefixWithEmulatorfixes
                }
                ToggleOption {
                    id: optProtonPrefixWithEmulatorfixes
                    label: qsTr("Bottle with emulator fix") + api.tr
                    note: qsTr("Install emulator fix if exists in Wine Prefix/Bottle layers") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.prefixwithemulatorfix", true)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".proton.prefixwithemulatorfix", true)){
                            api.internal.recalbox.setBoolParameter(prefix + ".proton.prefixwithemulatorfix",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    visible: devModeActivated
                    KeyNavigation.down: optProtonPrefixWithSystemfixes
                }
                ToggleOption {
                    id: optProtonPrefixWithSystemfixes
                    label: qsTr("Bottle with system fix") + api.tr
                    note: qsTr("Install system fix if exists in Wine Prefix/Bottle layers") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.prefixwithsystemfix", true)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".proton.prefixwithsystemfix", true)){
                            api.internal.recalbox.setBoolParameter(prefix + ".proton.prefixwithsystemfix",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    visible: devModeActivated
                    KeyNavigation.down: optProtonPrefixWithGamefixes
                }
                ToggleOption {
                    id: optProtonPrefixWithGamefixes
                    label: qsTr("Bottle with game fix") + api.tr
                    note: qsTr("Install game fix if exists in Wine Prefix/Bottle layers") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.prefixwithgamefix", true)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".proton.prefixwithgamefix", true)){
                            api.internal.recalbox.setBoolParameter(prefix + ".proton.prefixwithgamefix",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    visible: devModeActivated
                    KeyNavigation.down: optProtonSoftRenderer
                }

                //****************************** section to manage wine version of this emulator*****************************************
                SectionTitle {
                    text: qsTr("Proton 'Renderer' configuration") + api.tr
                    first: true
                    symbol: "\uf2dd"
                    symbolFontFamily: globalFonts.ion
                }
                ToggleOption {
                    id: optProtonSoftRenderer
                    label: qsTr("Proton Software renderer") + api.tr
                    note: qsTr("Enable software renderer for wine") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.winesoftrenderer")
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".proton.winesoftrenderer",false)){
                        	api.internal.recalbox.setBoolParameter(prefix + ".proton.winesoftrenderer",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optProtonRenderer
                }
                MultivalueOption {
                    id: optProtonRenderer

                    //property to manage parameter name
                    property string parameterName : prefix + ".proton.winerenderer"

                    label: qsTr("Proton renderer") + api.tr
                    note: qsTr("Select the one to use, keep 'auto' if you don't know") + "\n" +
                          qsTr("('auto' let emulator to select the best renderer itself)") + api.tr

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
                        parameterslistBox.callerid = optProtonRenderer;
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
                        internalvalue = api.internal.recalbox.parameterslist.currentInternalName(parameterName);
                    }

                    onFocusChanged:{
                        if(focus){
                            api.internal.recalbox.parameterslist.currentName(parameterName);
                            count = api.internal.recalbox.parameterslist.count;
                            currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                        }
                        container.onFocus(this)
                    }
                    visible: !optProtonSoftRenderer.checked
                    KeyNavigation.down: optProtonNVapi
                }
                /*MultivalueOption {
                    id: optProtonDxvkVersion
                    //property to manage parameter name
                    property string parameterName : prefix + ".proton.dxvk"

                    label: qsTr("DXVK version (for DirectX 9, 10 et 11)") + api.tr
                    note: qsTr("Select the one to use, keep 'auto' if you don't know") + "\n" +
                          qsTr("('auto' let engine to use default version)") + api.tr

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
                        parameterslistBox.callerid = optProtonDxvkVersion;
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
                    visible: !optProtonSoftRenderer.checked && devModeActivated
                    KeyNavigation.down: optProtonVkd3dVersion
                }
                MultivalueOption {
                    id: optProtonVkd3dVersion
                    //property to manage parameter name
                    property string parameterName : prefix + ".proton.vkd3d"

                    label: qsTr("VKD3D version (for DirectX 12)") + api.tr
                    note: qsTr("Select the one to use, keep 'auto' if you don't know") + "\n" +
                          qsTr("('auto' let engine to use default version)") + api.tr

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
                        parameterslistBox.callerid = optProtonVkd3dVersion;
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
                    visible: !optProtonSoftRenderer.checked && devModeActivated
                    KeyNavigation.down: optProtonNVapi
                }*/
                //to enable Nvidia-specific features (like DLSS, Ray Tracing, or Reflex)
                ToggleOption {
                    id: optProtonNVapi
                    label: qsTr("Wine NVAPI for Nvidia-specific features)") + api.tr
                    note: qsTr("like DLSS, Ray Tracing, or Reflex running via DXVK/VKD3D") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.winenvapi", false)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".proton.winenvapi",false)){
                            api.internal.recalbox.setBoolParameter(prefix + ".proton.winenvapi",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    visible: !optProtonSoftRenderer.checked && devModeActivated
                    KeyNavigation.down: optProtonDxvkFramerate
                }
                /*MultivalueOption {
                    id: optProtonDxvkNapiVersion
                    //property to manage parameter name
                    property string parameterName : prefix + ".proton.dxvknvapi"

                    label: qsTr("DXVK-NVAPI version") + api.tr
                    note: qsTr("Select the one to use, keep 'auto' if you don't know") + "\n" +
                          qsTr("('auto' let engine to use default version)") + api.tr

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
                        parameterslistBox.callerid = optProtonDxvkNapiVersion;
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
                    visible: !optProtonSoftRenderer.checked && optProtonNVapi.checked && devModeActivated
                    KeyNavigation.down: optProtonDxvkFramerate
                }*/
                MultivalueOption {
                    id: optProtonDxvkFramerate
                    visible: ((optProtonRenderer.internalvalue !== "gl") && devModeActivated && !optProtonSoftRenderer.checked)  ? true : false
                    //property to manage parameter name
                    property string parameterName : prefix + ".proton.winedxvkframerate"

                    label: qsTr("Proton DXVK framerate") + api.tr
                    note: qsTr("DXVK Framerate (FPS Limit especially for vulkan/DXVK (DirectX 9 to 11))") + api.tr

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
                        parameterslistBox.callerid = optProtonDxvkFramerate;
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
                    //KeyNavigation.down: optProtonDxvkMethod
                    KeyNavigation.down: optProtonAudioDriver
                }
		//RFU
                /*MultivalueOption {
                    id: optProtonDxvkMethod
                    visible: optProtonRenderer.internalvalue !== "gl" ? true : false
                    //property to manage parameter name
                    property string parameterName : prefix + ".winedxvkmethod"

                    label: qsTr("Wine DXVK/VKD8D method") + api.tr
                    note: qsTr("this 'DLLs' installation methodoloy can impact game behaviors") + api.tr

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
                        parameterslistBox.callerid = optProtonDxvkMethod;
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
                    KeyNavigation.down: optProtonAudioDriver
                }*/
                SectionTitle {
                    text: qsTr("Wine 'Software' configuration") + api.tr
                    first: true
                    symbol: "\uf22d"
                    symbolFontFamily: globalFonts.ion
                }
                MultivalueOption {
                    id: optProtonAudioDriver

                    //property to manage parameter name
                    property string parameterName : prefix + ".proton.wineaudiodriver"

                    label: qsTr("Proton audio driver") + api.tr
                    note: qsTr("Select the one to use, keep 'AUTO' if you don't know") + api.tr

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
                        parameterslistBox.callerid = optProtonAudioDriver;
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
                    //RFU
                    //KeyNavigation.down: optProtonVirtualDesktop
                    KeyNavigation.down: optProtonPrefixFromRAM
                }                
		//RFU
                /*ToggleOption {
                    id: optProtonVirtualDesktop
                    label: qsTr("Proton Virtual Desktop") + api.tr
                    note: qsTr("Enable software launching in desktop for wine") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.winevirtualdesktop", false)
                    onCheckedChanged: {
                        api.internal.recalbox.setBoolParameter(prefix + ".proton.winevirtualdesktop",checked);
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optProtonPrefixFromRAM
                }*/
                SectionTitle {
                    text: qsTr("Proton 'Performance' configuration") + api.tr
                    first: true
                    symbol: "\uf37f"
                    symbolFontFamily: globalFonts.ion
                }
                ToggleOption {
                    id: optProtonPrefixFromRAM
                    label: qsTr("Bottle from RAM") + api.tr
                    note: qsTr("Run the Wine prefix/bottle from RAM.\n(Improve significantly in-game I/O performance)") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.prefixfromram", true)
                    onCheckedChanged: {
                        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".proton.prefixfromram", true)){
                            api.internal.recalbox.setBoolParameter(prefix + ".proton.prefixfromram",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    visible: optProtonPrefixWithLayers.checked && devModeActivated
                    KeyNavigation.down: optProtonFullScreenFSR
                }
                ToggleOption {
                    id: optProtonFullScreenFSR
                    label: qsTr("Proton Fullscreen FSR") + api.tr
                    note: qsTr("Enables AMD FidelityFX Super Resolution (FSR).\n(globally for fullscreen games)") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.winefullscreenfsr", false)
                    onCheckedChanged: {
		                if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".proton.winefullscreenfsr",false)){
                        	api.internal.recalbox.setBoolParameter(prefix + ".proton.winefullscreenfsr",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optProtonFullScreenIntegerScaling
                }
                ToggleOption {
                    id: optProtonFullScreenIntegerScaling
                    label: qsTr("Proton Fullscreen Integer Scaling") + api.tr
                    note: qsTr("Enables integer scaling for fullscreen games.\n(Useful for pixel-perfect scaling on high-DPI displays)") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.winefullscreenintegerscaling", false)
                    onCheckedChanged: {
		                if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".proton.winefullscreenintegerscaling",false)){
                        	api.internal.recalbox.setBoolParameter(prefix + ".proton.winefullscreenintegerscaling",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optProtonDisableFullScreenHack
                }
                ToggleOption {
                    id: optProtonDisableFullScreenHack
                    label: qsTr("Proton Disable Fullscreen Hack") + api.tr
                    note: qsTr("Disables Wine's fullscreen hack.\n(which sometimes causes issues with certain games)") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.winedisablefullscreenhack", true)
                    onCheckedChanged: {
		        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".proton.winedisablefullscreenhack",true)){
                        	api.internal.recalbox.setBoolParameter(prefix + ".proton.winedisablefullscreenhack",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optProtonESync
                }
                ToggleOption {
                    id: optProtonESync
                    label: qsTr("Proton Esync") + api.tr
                    note: qsTr("Enables Esync (Eventfd Synchronization).\n(Can improve performance in multi-threaded games)") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.wineesync", true)
                    onCheckedChanged: {
		                if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".proton.wineesync",true)){
                        	api.internal.recalbox.setBoolParameter(prefix + ".proton.wineesync",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optProtonFSync
                    visible: devModeActivated
                }
                ToggleOption {
                    id: optProtonFSync
                    label: qsTr("Proton Fsync") + api.tr
                    note: qsTr("Enables Fsync (Futex Synchronization).\n(A newer, more performant alternative to Esync)") + api.tr

                    checked: api.internal.recalbox.getBoolParameter(prefix + ".proton.winefsync", true)
                    onCheckedChanged: {
		        if(checked !== api.internal.recalbox.getBoolParameter(prefix + ".proton.winefsync",true)){
                        	api.internal.recalbox.setBoolParameter(prefix + ".proton.winefsync",checked);
                        }
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: btnCleanEmulatorBottles
                    visible: devModeActivated
                }
                //****************************** section to manage all proton version and bottles *****************************************
                SectionTitle {
                    text: qsTr("Proton 'Advanced' functions") + api.tr
                    first: true
                    symbol: "\uf35d"
                    symbolFontFamily: globalFonts.ion
                }

                // to clean/delete "bottle" before re-installation
                SimpleButton {
                    id: btnCleanEmulatorBottles
                    showFocus: false
                    Rectangle {
                        id: containerValidateCleanEmulatorBottles
                        width: parent.width
                        height: parent.height
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: parent.focus ? "red" : themeColor.secondary
                        opacity : parent.focus ? 1 : 0.3
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: themeColor.textValue
                            font.pixelSize: vpx(30)
                            font.family: globalFonts.ion
                            text : {
                                if(optProtonCommonPrefixBase.checked == false){
                                    return "\uf4c5  " + qsTr("Clean All") + " " + emulator + " " + qsTr("Proton bottle(s)") + api.tr
                                }
                                else{
                                    return "\uf4c5  " + qsTr("Clean All") + " " + qsTr("Proton bottle(s)") + api.tr
                                }
                            }
                        }
                    }
                    onActivate: {
                        //to force change of focus
                        confirmDialog.callerid = "btnCleanEmulatorBottles"
                        confirmDialog.focus = false;
                        confirmDialog.setSource("../../dialogs/Generic3ChoicesDialog.qml",
                                                { "title": emulator + " " + qsTr("Proton Bottles") + api.tr,
                                                  "message": qsTr("Are you sure to delete existing bottles ?") + api.tr,
                                                  "symbol": "\uf431",
                                                  "symbolfont" : global.fonts.ion,
                                                  "firstchoice": qsTr("Yes") + api.tr,
                                                  "secondchoice": "",
                                                  "thirdchoice": qsTr("No") + api.tr});
                        //to force change of focus
                        confirmDialog.focus = true;
                    }
                    onFocusChanged: container.onFocus(this)
                    //keep visible all times now if any bottle is not well name and need to remove alls
                    //visible: optProtonBottle.count > 1 ? true : false
                    KeyNavigation.down: btnManageProtonEmbedded
                }

                // to install/uninstall wine/proton versions
                SimpleButton {
                    id: btnManageProtonEmbedded
                    showFocus: false
                    Rectangle {
                        id: containerValidateManageProtonEmbedded
                        width: parent.width
                        height: parent.height
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: parent.focus ? themeColor.underline : themeColor.secondary
                        opacity : parent.focus ? 1 : 0.3
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: themeColor.textValue
                            font.pixelSize: vpx(30)
                            font.family: globalFonts.ion
                            text : "\uf2ba  " + qsTr("Manage") + " " + qsTr("Proton engine(s)") + api.tr
                        }
                    }
                    onActivate: {
                        //to force change of focus
                        confirmDialog.callerid = "btnManageProtonEmbedded"
                        confirmDialog.focus = false;
                        confirmDialog.setSource("../../dialogs/Generic3ChoicesDialog.qml",
                                                { "title": qsTr("pixL ProtonUp-Qt") + api.tr,
                                                  "message": qsTr("Ready to manage your Proton engine(s) ?") + api.tr,
                                                  "symbol": "\uf431",
                                                  "symbolfont" : global.fonts.ion,
                                                  "firstchoice": qsTr("Yes") + api.tr,
                                                  "secondchoice": "",
                                                  "thirdchoice": qsTr("No") + api.tr});
                        //to force change of focus
                        confirmDialog.focus = true;
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: optProtonDebug
                    visible: devModeActivated
                }
                SectionTitle {
                    text: qsTr("Proton 'Developer' configuration") + api.tr
                    first: true
                    symbol: "\uf2ce"
                    symbolFontFamily: globalFonts.ion
                }
                MulticheckOption {
                    id: optProtonDebug

                    //property to manage parameter name
                    property string parameterName : prefix + ".proton.winedebug"

                    label: qsTr("Proton Debug") + api.tr
                    note: qsTr("Especially for developer/beta testers to help analysis from debug logs") + api.tr

                    // Logic to update visibleInFlickable based on scroll position
                    // This is less efficient as it's checked for ALL items
                    property bool visibleInFlickable: false // Custom property to track visibility
                    // Initial check
                    Component.onCompleted: parent.checkVisibility(this)
                    // check if visibility changed
                    onVisibleChanged: parent.checkVisibility(this)

                    onActivate: {
                        //for callback by parameterslistBox
                        parameterscheckBox.parameterName = parameterName;
                        parameterscheckBox.callerid = optProtonDebug;
                        parameterscheckBox.isChecked = api.internal.recalbox.parameterslist.isChecked();
                        //to force update of list of parameters
                        api.internal.recalbox.parameterslist.currentNameChecked(parameterName);
                        parameterscheckBox.model = api.internal.recalbox.parameterslist;
                        parameterscheckBox.index = api.internal.recalbox.parameterslist.currentIndex;
                        //to transfer focus to parameterscheckBox
                        parameterscheckBox.focus = true;
                        //to save previous value and know if we need restart or not finally
                        parameterscheckBox.previousValue = api.internal.recalbox.getStringParameter(parameterName)
                    }

                    onFocusChanged:{
                        if(focus){
                            api.internal.recalbox.parameterslist.currentNameChecked(parameterName);
                            currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                            count = api.internal.recalbox.parameterslist.count;
                            parameterscheckBox.isChecked = api.internal.recalbox.parameterslist.isChecked();
                        }
                        container.onFocus(this)
                    }

                    KeyNavigation.down: optProtonHUD
                }
                MultivalueOption {
                    id: optProtonHUD
                    visible: optProtonRenderer.internalvalue !== "gl" ? true : false
                    //property to manage parameter name
                    property string parameterName : prefix + ".proton.winehud"

                    label: qsTr("Proton DXVK/VKD3D HUD") + api.tr
                    note: qsTr("Especially for vulkan/DXVK (DirectX 9 to 11) or VKD3D (Direct 12) features") + api.tr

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
                        parameterslistBox.callerid = optProtonHUD;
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
                    //RFU
                    //KeyNavigation.down: btnLaunchWineCfg
                }

                //RFU
		//to launch wine cfg from bottle clearly defined (could create wineprefix if missing)
		/*SimpleButton {
                    id: btnLaunchWineCfg
                    visible: (optProtonBottle.internalvalue !== "") ? true : false
                    Rectangle {
                        id: containerValidateLaunchWineCfg
                        width: parent.width
                        height: parent.height
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: parent.focus ? themeColor.underline : themeColor.secondary
                        opacity : parent.focus ? 1 : 0.3
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: themeColor.textValue
                            font.pixelSize: vpx(30)
                            font.family: globalFonts.ion
                            text : "\uf2ba  " + qsTr("Launch Winecfg from Proton bottle") + api.tr
                        }
                    }
                    onActivate: {
                        //to force change of focus
                        confirmDialog.callerid = "btnLaunchWineCfg"
                        confirmDialog.focus = false;
                        confirmDialog.setSource("../../dialogs/Generic3ChoicesDialog.qml",
                                                { "title": emulator + " " + qsTr("Winecfg") + api.tr,
                                                  "message": qsTr("Are you sure to launch Winecfg ?") + api.tr,
                                                  "symbol": "\uf431",
                                                  "symbolfont" : global.fonts.ion,
                                                  "firstchoice": qsTr("Yes") + api.tr,
                                                  "secondchoice": "",
                                                  "thirdchoice": qsTr("No") + api.tr});
                        //to force change of focus
                        confirmDialog.focus = true;
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: btnLaunchRegedit
                }

                //to launch wine regedit from bottle clearly defined (could create wineprefix if missing)
                SimpleButton {
                    id: btnLaunchRegedit
                    visible: (optProtonBottle.internalvalue !== "") ? true : false
                    Rectangle {
                        id: containerValidateLaunchRegedit
                        width: parent.width
                        height: parent.height
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: parent.focus ? themeColor.underline : themeColor.secondary
                        opacity : parent.focus ? 1 : 0.3
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: themeColor.textValue
                            font.pixelSize: vpx(30)
                            font.family: globalFonts.ion
                            text : "\uf2ba  " + qsTr("Launch regedit from wine bottle") + api.tr
                        }
                    }
                    onActivate: {
                        //to force change of focus
                        confirmDialog.callerid = "btnLaunchRegedit"
                        confirmDialog.focus = false;
                        confirmDialog.setSource("../../dialogs/Generic3ChoicesDialog.qml",
                                                { "title": emulator + " " + qsTr("Regedit") + api.tr,
                                                  "message": qsTr("Are you sure to launch regedit ?") + api.tr,
                                                  "symbol": "\uf431",
                                                  "symbolfont" : global.fonts.ion,
                                                  "firstchoice": qsTr("Yes") + api.tr,
                                                  "secondchoice": "",
                                                  "thirdchoice": qsTr("No") + api.tr});
                        //to force change of focus
                        confirmDialog.focus = true;
                    }
                    onFocusChanged: container.onFocus(this)
                    KeyNavigation.down: btnLaunchControllerSettings
                }

                //to launch wine control joy.cpl from bottle clearly defined (could create wineprefix if missing)
                SimpleButton {
                    id: btnLaunchControllerSettings
                    visible: (optProtonBottle.internalvalue !== "") ? true : false
                    Rectangle {
                        id: containerValidateControllerSettings
                        width: parent.width
                        height: parent.height
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: parent.focus ? themeColor.underline : themeColor.secondary
                        opacity : parent.focus ? 1 : 0.3
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: themeColor.textValue
                            font.pixelSize: vpx(30)
                            font.family: globalFonts.ion
                            text : "\uf2ba  " + qsTr("Launch Controller panel from wine bottle") + api.tr
                        }
                    }
                    onActivate: {
                        //to force change of focus
                        confirmDialog.callerid = "btnLaunchControllerSettings"
                        confirmDialog.focus = false;
                        confirmDialog.setSource("../../dialogs/Generic3ChoicesDialog.qml",
                                                { "title": emulator + " " + qsTr("Controller panel") + api.tr,
                                                  "message": qsTr("Are you sure to launch 'control joy.cpl' ?") + api.tr,
                                                  "symbol": "\uf431",
                                                  "symbolfont" : global.fonts.ion,
                                                  "firstchoice": qsTr("Yes") + api.tr,
                                                  "secondchoice": "",
                                                  "thirdchoice": qsTr("No") + api.tr});
                        //to force change of focus
                        confirmDialog.focus = true;
                    }
                    onFocusChanged: container.onFocus(this)
                }*/

                Item {
                    width: parent.width
                    height: launchedAsDialogBox ? implicitHeight + vpx(50) : implicitHeight + vpx(30)
                }
            }
        }
    }

    //loader to load confirm dialog
    Loader {
        id: confirmDialog
        anchors.fill: parent
        z:10
        property string callerid: ""
    }

    Connections {
        target: confirmDialog.item
        function onAccept() {
            //to remove only selected bottle
            if (confirmDialog.callerid === "btnCleanSelectedBottle"){
                if (!isDebugEnv()){
                    //unlock file system and delete
                    api.internal.system.run("mount -o remount,rw /");
                    //kill wine/exe in memory that could block deletion
                    api.internal.system.run('pkill -9 "/.exe"');
                    api.internal.system.run('pkill -9 wine');
                    api.internal.system.run("sleep 1.0");
                    api.internal.system.run("rm -rf " + optProtonBottle.internalvalue);
                    api.internal.system.run("rm -rf " + optProtonBottle.internalvalue + "@*");
                }
                else{//for dev testing
                    api.internal.system.run("sleep 1.0");
                    api.internal.system.run("rm -rf " + optProtonBottle.internalvalue);
                    console.log("rm -rf " + optProtonBottle.internalvalue);
                }

                //set to new bottle after removing one
                api.internal.recalbox.setStringParameter(optProtonBottle.parameterName,"");

                //reset parameterlist cache
                optProtonBottle.value = api.internal.recalbox.parameterslist.currentName(optProtonBottle.parameterName + ".resetcache");

                //to force update of display of selected value
                optProtonBottle.internalvalue = api.internal.recalbox.parameterslist.currentInternalName(optProtonBottle.parameterName);
                optProtonBottle.currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                optProtonBottle.count = api.internal.recalbox.parameterslist.count;

                //to manage focus
                content.focus = true;
                optProtonBottle.focus = false;
                optProtonBottle.focus = true;
                optProtonBottle.forceActiveFocus();
                optProtonBottle.underline.visible = true;
            }
            //remove emulator bottles
            else if (confirmDialog.callerid === "btnCleanEmulatorBottles"){
                if (!isDebugEnv()){
                    //unlock file system and delete
                    api.internal.system.run("mount -o remount,rw /");
                    //kill wine/exe in memory that could block deletion
                    api.internal.system.run('pkill -9 "/.exe"');
                    api.internal.system.run('pkill -9 wine');
                    api.internal.system.run("sleep 1.0");
                    var bottleType = "all"
                    if(optProtonCommonPrefixBase.checked == false){
                            bottleType = emulator;
                    }
                    api.internal.system.run("rm -r /recalbox/." + bottleType + "*proton*");
                    api.internal.system.run("rm -r /recalbox/." + bottleType + "*Proton*");
                    api.internal.system.run("rm -r /recalbox/share/saves/usersettings/." + bottleType + "*proton*");
                    api.internal.system.run("rm -r /recalbox/share/saves/usersettings/." + bottleType + "*Proton*");
                }
                else{//for simulate and see more the spinner
                    api.internal.system.run("sleep 5");
                }
                //set to new bottle after removing all
                api.internal.recalbox.setStringParameter(optProtonBottle.parameterName,"");

                //reset parameterlist cache
                optProtonBottle.value = api.internal.recalbox.parameterslist.currentName(optProtonBottle.parameterName + ".resetcache");

                //to force update of display of selected value
                optProtonBottle.internalvalue = api.internal.recalbox.parameterslist.currentInternalName(optProtonBottle.parameterName);
                optProtonBottle.currentIndex = api.internal.recalbox.parameterslist.currentIndex;
                optProtonBottle.count = api.internal.recalbox.parameterslist.count;

                //to manage focus
                content.focus = true;
            }
            else if (confirmDialog.callerid === "btnManageProtonEmbedded"){
                var userDirectory = "";
                var initUserDirectory = "";
                if (!isDebugEnv()){
                    //provide write access
                    api.internal.system.run("mount -o remount,rw /");
                    userDirectory = "/recalbox/share/system/";
                    initUserDirectory = "/recalbox/share_init/system/";
                }
                else{
                    userDirectory = "~/";
                    initUserDirectory = "/recalbox/share_init/system/";
                }
                //always reset configuration file from share_init to be well configured
                //console.log("cp " + initUserDirectory + ".config/pupgui/config.ini" + " " + userDirectory + ".config/pupgui/config.ini");
                api.internal.system.run("cp " + initUserDirectory + ".config/pupgui/config.ini" + " " + userDirectory + ".config/pupgui/config.ini")

                //update ProtonUp-Qt conf to select the good installation (proton or wine)
                api.internal.system.run("sed -i 's|^installdir = .*|installdir = /usr/proton/|' /recalbox/share/system/.config/pupgui/config.ini");
                //update color for pixL Theme
                // main:               background,
                api.internal.system.run("sed -i 's|^background = .*|background = " + themeColor.main + "|' " + userDirectory + ".config/pupgui/config.ini");
                // secondary:          _secondary,
                api.internal.system.run("sed -i 's|^_secondary = .*|_secondary = " + themeColor.secondary + "|' " + userDirectory + ".config/pupgui/config.ini");
                // textTitle:          _textTitle,
                api.internal.system.run("sed -i 's|^_texttitle = .*|_texttitle = " + themeColor.textTitle + "|' " + userDirectory + ".config/pupgui/config.ini");
                // textLabel:          _textLabel,
                api.internal.system.run("sed -i 's|^_textlabel = .*|_textlabel = " + themeColor.textLabel + "|' " + userDirectory + ".config/pupgui/config.ini");
                // textSublabel:       _textSublabel,
                api.internal.system.run("sed -i 's|^_textsublabel = .*|_textsublabel = " + themeColor.textSublabel + "|' " + userDirectory + ".config/pupgui/config.ini");
                // textSectionTitle:   accent,
                api.internal.system.run("sed -i 's|^accent = .*|accent = " + themeColor.textSectionTitle + "|' " + userDirectory + ".config/pupgui/config.ini");
                if (!isDebugEnv()){
                    //Launch protonUp-QT AppImage
                    api.internal.system.run("/usr/bin/ProtonUp-Qt.AppImage");
                }
                else{
                    //Launch protonUp-QT AppImage from dev project / or from home specific directory
                    api.internal.system.run("~/ProtonUp-Qt-pixL/ProtonUp-Qt-2.14.0-x86_64.AppImage");
                }
                //force refreash of list of WINE engine/appimage if needed
                //reset parameterlist cache
                optProtonEngine.value = api.internal.recalbox.parameterslist.currentName(optProtonEngine.parameterName + ".resetcache");
                //optProtonDxvkVersion.value = api.internal.recalbox.parameterslist.currentName(optProtonDxvkVersion.parameterName + ".resetcache");
                //optProtonVkd3dVersion.value = api.internal.recalbox.parameterslist.currentName(optProtonVkd3dVersion.parameterName + ".resetcache");

                //to manage focus
                content.focus = true;
            }
	    //RFU
            /*else{
                if (!isDebugEnv()){
                    //LIMIT: if everything is set in "auto" we can't determine the prefix to select
                    var env = ""
                    var wine = ""
                    var command = ""
                    var prefixroot = api.internal.recalbox.getStringParameter(prefix + ".wineprefixroot","/recalbox")
                    if(optProtonEngine.internalvalue !== ""){
                        env = "WINEPREFIX=" + prefixroot + "/." + emulator + "_" + optProtonEngine.value.replace(" (32 bit)","").replace(" (64 bit)","").trim().replace(" ","_")
                        wine = optProtonEngine.internalvalue
                    }
                    else if(optProtonAppImage.internalvalue !== ""){
                        env = "WINEPREFIX=" + prefixroot + "/." + emulator + "_" + optProtonAppImage.value.replace(" (embedded)","")
                        wine = "/usr/wine/wine"
                    }
                    if(env !== ""){
                        if(optProtonArch.internalvalue !== "" ){
                            env = env + "_" + optProtonArch.internalvalue;
                            if (confirmDialog.callerid === "btnLaunchWineCfg"){
                                command = env + " " + wine + " winecfg";
                            }
                            else if (confirmDialog.callerid === "btnLaunchRegedit"){
                                command = env + " " + wine + " regedit";
                            }
                            else if (confirmDialog.callerid === "btnLaunchControllerSettings"){
                                command = env + " " + wine + " control joy.cpl";
                            }
                            console.log("winecfg command: " + command);
                            api.internal.system.run(command);
                        }
                        else {//we can't determine the prefix to use from pegasus-fe
                            console.log("wine prefix can't be determine to execute winecfg");
                        }
                    }
                }
                else{//for simulate and see more the spinner
                    api.internal.system.run("sleep 5");
                }
            }*/
        }
        function onCancel() {
            //do nothing
            content.focus = true;
        }
    }

    MulticheckBox {
        id: parameterscheckBox
        z: 3

        //properties to manage parameter
        property string parameterName
        property string previousValue
        property MulticheckOption callerid

        //reuse same model
        model: api.internal.recalbox.parameterslist.model
        //to use index from parameterlist QAbstractList
        index: api.internal.recalbox.parameterslist.currentIndex
        //to load "checked" status for each indexes
        isChecked: api.internal.recalbox.parameterslist.isChecked()

        onClose: {
            content.focus = true
        }

        onCheck: {
            //console.log("parameterscheckBox::onCheck index : ", index, " checked : ", checked, " callerid.parameterName : ", callerid.parameterName);
            callerid.keypressed = true;
            //to use the good parameter
            api.internal.recalbox.parameterslist.currentNameChecked(callerid.parameterName);
            //to update index of parameterlist QAbstractList
            api.internal.recalbox.parameterslist.currentIndex = index;
            api.internal.recalbox.parameterslist.currentIndexChecked = checked;
            //to force update of display of selected value
            callerid.value = api.internal.recalbox.parameterslist.currentNameChecked(callerid.parameterName);
            callerid.currentIndex = api.internal.recalbox.parameterslist.currentIndex;
            callerid.count = api.internal.recalbox.parameterslist.count;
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
            /*console.log(callerid.label," onSelect count : ", callerid.count);
            console.log(callerid.label," onSelect currentindex : ", callerid.currentIndex);
            console.log(callerid.label," onSelect newindex : ", index);
            console.log(callerid.label," onSelect value : ", callerid.value);
            console.log(callerid.label," onSelect internalvalue : ", callerid.internalvalue);*/
            //to use the good parameter

            if(typeof(callerid.command) === "undefined") api.internal.recalbox.parameterslist.currentName(callerid.parameterName);
            else api.internal.recalbox.parameterslist.currentNameFromSystem(callerid.parameterName,callerid.command,callerid.optionsList);

            callerid.keypressed = true;
            //to update index of parameterlist QAbstractList
            api.internal.recalbox.parameterslist.currentIndex = index;
            callerid.count = api.internal.recalbox.parameterslist.count;
            callerid.currentIndex = index;

            //to force update of display of selected value
            if(typeof(callerid.command) === "undefined"){
                callerid.value = api.internal.recalbox.parameterslist.currentName(callerid.parameterName);
                callerid.internalvalue = api.internal.recalbox.parameterslist.currentInternalName(parameterName);
            }
            else {
                callerid.value = api.internal.recalbox.parameterslist.currentNameFromSystem(callerid.parameterName,callerid.command,callerid.optionsList);
            }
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
