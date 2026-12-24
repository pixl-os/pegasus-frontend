# Change Log
All notable changes to this project will be documented in this file (focus on change done on recalbox-integration branch).

## [pixL-master] - 2026-12-XX - v0.1.12
- Fixes:
	- game parsing:
		- be able to select directory as game and avoid to parse inside this type of directory in this case (quicker parsing)
		- feature to be able to flag game for lightguns without scraps
		- code optimization/performance for lightgun games parsing
	- add cache management using QMap to browse quicker in some menu (not yet perfect)
	- optimize code to well display editbox "pointers" (not yet perfecy)
	- add filtering about warnings about libpng
	- quick fix to force bluetooth scan in all cases now
	- add "note" label for section if needed
	- remove unused parameters and add comments for understanding
	- manage better multivalueoption display and speed loading
	- fix to add more tag/directory to be compatible with default recalbox conf from Skraper 1.4.X
	- fix to reduce number of directories scanned for skraper media.xml
	- fix to manage QSSG logs from QT3D to avoid too verbose logs
	- remove useless "warning: unknown emulator" message from retroachievements badge
	- New Focus & Color management:
		- start by changing "ToggleOption" using new way to focus in menu (GlossyFocusCard)
		- keeping previous way to focus in menu (ClassicUnderline)
		- using multiple style from interface menu
		- add underline or glossybox style in "MultipleValueOption" also
		- introduce focus style loader for maintenance
		- improve interface colors management and be able to use colors "From Theme"
		- fix "colors" to well display background/main color in case of modal window
		- add underline or glossybox style in "all" options
		- fix "TextFieldOption" to be an element independant as other options

- Features:
	- introduction of dedicaced view for wine and proton configuration (to share with all emulators using wine):
		- add management of DLL overrides
		- remove also bottles from saves/usersettings stored in a NAS for example
		- add wine version for wine engines
		- add more parameters and env variables management for wine
		- add parameter to manage DXVK/VKD8D dlls installations
		- add "dev" area for winedebug/hud management + display version/arch for each engines now
		- improve winengine/appimage usage and add winecfg launching
		- add more parameters for wine and introduce proton management
		- fixes to well display wine/proton menu in dialog boxes for model2emu and teknoparrot
		- to add regedit and control joy.cpl as tools
		- clean now engine prefix by type of engine (wine or proton)
		- set condition to set parameter in case of boolean option (for proton also)
		- fix proton prefix deletion
		- New engine(s) management for wine/proton:
			- protonUp-QT to be launched from "wine/proton" menu
			- add runner selection to use wine or proton for model2emu
			- reactivate audio driver configuration for proton
			- fix nocase commands for bottles deletion
			- manage 32/64-bit layer independently
			- rewrite bottles deletions
			- add color management for ProtonUp-QT
			- kill .exe/wine process before bottle deletion tentative
			- add selection of existing bottles
			- add details and deletion of selected bottle
			- add icon/logo/size for selected bottle
			- add free space display when we create new bottle
			- put in "red" prefix with missing engine + update icons
			- rework QML code to reuse wine improvements and RFU
			- add management of proton bottles parameterslist
			- stop to add wineversion in displayed name (already in the name itself usually)
			- add umu-proton repo icon
			- resize logos and improve names matching
			- add copy of config file from share_init systematically before launching
			- speed up multi-value/check options using dynamic loading from scroling and visibility
			- to reload list of bottles from menu (in all cases to update after installation)
			- add wine binary management in bottle directory naming
			- reduce naming and just add date/time to distinguigh bottles
			- remove emulator logo for the moment to focus on engine logo
			- add "short"  ge-proton logo for best display
			- fix to read registry from /pfx
			- reset cache for wine/proton engines after ProtonUp-Qt launch
			- fix copy of ProtonUp-Qt config file
			- fix to well reset after bottle(s) deletion
			- finally keep button visible everytime to delete all bottles if needed
			- force "empty" set when bottle are missing from bottle list due to a previous deletion
			- add display of game info from teknoparrot metadata (json/xml)
			- manage better visibility of buttons/lists and commands launch from "bottle" selected
			- rework launch of windows tools (winecfg, regedit, control joy.cpl)
			- fix to have common behavior for bottle deletion menu
			- manage layer and loading in ram for prefix/bottle
			- add options to manage versions of DXVK/VKD3D/NVAPI (for wine only for the moment)
			- add display of dependencies environement for all layers (proton/wine)
			- fix to change game title by game rom name without extension to manage layers info display
			- display layers option only in dev mode
			- wine dll override only configurable from dev mode activated
			- manage new id using crc32 for graphics layer
			- manage size for all layers  and env display
			- simplify menu for non-dev users
			- fix to well display tricks installed
			- add options to activate/deactivate Gamefixes
			- remove dxvk/vkd3d/nvapi version management for proton
			- fix to avoid to display missing layers due to "space" in strings
			- add info on dxvk/vkd3d/nvapi versions from "proton" bottle (base)
			- remove unused cache now about dxvk/vkd3d
			- update ProtonUp-Qt to call last dev version if exists/possible

	- introduction of teknoparrot advance emulator settings:
		- add arcade panel previews for tp controls mappings
		- add alternate panel mapping preview image for tp in 6 buttons
		- add test/service menu option
		- set condition to set parameter in case of boolean option (for teknoparrot)
		- manage some specific "internal" game resolution for teknoparrot
		- introduction of gameConfiguration for Teknoparrot games:
			- generate configuration menu  from xml (just for boolean option first)
			- with section and 4 types
			- xml game profile file loading management
			- add emulator info for Game Configuration / Proton & Wine Configuration pages
			- add sorting by category/name
			- put "game" configuration in "advanced configuration" 
			- manage more parameters from xml and especially for SliderOptions
			- feature to manage options also as an array from xmlModel
			- feature to manage name with space and to replace by underscore for .conf file
			- to load quicker from menu: only do actions if visible
			- convert array to model for ParameterListBox/MultiValueOptions
			- adapt MultiValueOption used for xmlModel options
			- add ".gameconfig" suffix for override conf
			- feature to update override only for values changes especially for MultiValueOption and TextFieldOption
			- add "type" in game config names
			- fix to add management of game with "-" to  use different versions of the same game
		- introduce the xinput "auto" mode able to detect type of controllers from driver type
		- update to propose more internal game resolution
		- add overlay support from menu in case of teknoparrot
		- add more resolutions for 16/9, 32/9 & 21/9
		- add feature to display better "multiple gamefixes" management using layers for proton/wine
		- feature to support of 448i CRT 4/3 format
		- add parameters to activate "fixes" to emulator, system and/or game level (wine and proton)
		- add details how to use "auto" for wow64 as a 32/64 bits way

	- introduce possibility to display an image from list selection:
		- add splitted listview with title/tab management
		- add title for "Predefined shader" also
		- add picture for "Predefined shader" also
		- add management of "none" preview for shader set
	
	- introduction to have access to emulator configuration from system/game menu:
		- rename QML files for emulator settings to automate QML file call/detection
		- add launch of advanced emulator settings from game/system settings
		- activate clipping to use it as dialog box for Netplay Rooms
		- add feature to call a qml file content as dialog box
		- add api.internal.system for QML side to notify Action
		- add events to manage notify for group, collection, system, grid, vertical list and gameview
		- add way for theme to call game/system settings
		- new management of menu triggering for themes
		- add unlock of root for share_init file writing for override files
		- add info/size about rom/override/pad2key/keys from emulator configuration per game
		- add parameters to change size/scale of dialogbox for user interface
		- add 2 interface options to manage behaviors for game/system/main menu in themes
		- modify to have a shade behind dialog boxes
		- manage settings by game using overrides of recalbox.conf
		- using singleton also for recalbox-boot.conf and override files as {rom].recalbox.conf
		- parametersList adapted for recalbox.conf overrides
		- feature to load/save recalbox.conf "override" from "game"  settings
		- add help if "system/game" settings launched as dialogbox
		- add game/rom/override information
		- add override file deletion feature
		- add capacity for override to take into account empty  keys from override if exists
		- restore icon display also in menu as modal dialog box
	
	- introduction to controller led management:
		- add nrainbowslider component to be able to manage RGB color settings
		- add menu to manage RGB Color for Dualshock 4 controller led for 4 players
		- change color of players during controllers swapping
		- introduce player index vs pad index for ds4 controllers management
		- add capacity to change led color/luminosity in gamepad preview also
		- add picture/parameters to manage led area for ps4 controllers
		- modify to be more generic for parameters for next controller using led
		- fix ps4 led management due to "fresh" skin management
		- add support of "dualsense" color led management
		- use finally a "common" script for all controller leds
	
	- introduce feature to manage skins:
		- propose more xbox series visuals
		- add access to "guid" property at qml level
		- add missing xbox series "doom" parts + improvements
		- add 2 others visual with same resolutions to manage skins matching for sboxs series 20 years
		- add xbox one design for this layout
		- fix gamepad view in case of skins selection to unfocus controls
		- add xbox one controller "white" skin
		- add xbox series controller "robot white" skin
		- add xbox one controller "elite 2" skin
		- using qml as conf of specific skin if needed
		- fix to restore "undefined" skin/layout
		- controllers assets to move in OS finally:
			- remove xbox one/series layout/skins assets to move in OS finally
			- remove snes layout assets
			- remove sn30 pro plus layout assets
			- remove sn30 pro layout assets
			- remove nes layout assets
			- remove arcadestick layout assets
			- remove xbox360 layout assets
			- remove luna layout assets
			- remove ps4 layout assets
			- remove ps5 layout assets
			- remove n64 layout assets
			- remove switchpro layout assets
			- remove stadia layout assets
			- remove wiimote layout assets
		- fix wiimote case layout assets/detection
		- fix display of "left back/right back" groups
		- fix skin finding/management
		- add dynamic parsing of skins from share_init and share (usefull for testing new ones)
		- add skin preview in parameters list
		- fix assets path to use share/share_init at the same time
		- fix parameterName not well completed
		- rework advanced menu and add deadzone management
		- add capacity to switch between dpad and left stick as prefered
		- fix assets path for gamepad layout/skin
		- fix loading of layout when we have several controllers connected
		- skin "human readable" naming management + fix assets loading
		- skin "name" management + some fixes
		- add "human readable name" to initial layout also from QML
	
	- introduce support of Epilogie GB Operator dumper/reader:
		- add section for "actions" linked to this reader/dumper
		- introduction timer for gboperator rom/save management
		- add settings menu for this dumper/reader
		- add capacity to hide some usual verbose debug logs
		- add systemName in "Singleplay" notifications
		- stable and tested for launch/dump of GB/GBC cartridge
		- update dumper logs for debug logs
		- keep header info in romlist csv file
		- fix sublabel about gboperator.romlist.csv
		- remove some singleplay debug log
		- add management of saves
		- fix extension of dump files
		- fix to manage game with ' in file name
		- fix management of saves
		- add management of dedicated libretro core directory for saves
		- finally add save writing in cartridge using binding for gb operator and retrode
		- stop to use "extractions" directory for retrode/gb operator
		- improve bind/cp for saves writing

	- introduce internal scrapping system:
		- add more media tags from gamelist due to future internal pixL scrap

	- for dev ;-):
		- introduction log viewer - first iteration
		- show logs hidding only in dev mode now
		- improve logviewer resizing
		- add miliseconds for debug

	- display Advanced Emulator Settings if emulator present for some cases.
	- add capacity to manage some "exclusion" to select layout/icon
	- add capacity to call script/command/bin in background using "Qprocess" or "popen"
	- first iteration to have a thead to shell command and to improve performance
	- add 2 "interface" parameters to manage splash videos
	- add QTQuick3D for nice animations ;-)
	- add support of skylanders portal for wii games from dolphin
	- feat to add more parameters that will be use by PCSX2,Retroarch and more...	

	- hardware:
		- Sinden fixes ands improvements:
			- change name of the config file now
			- rewrite configuration file, just before restart
			- restart asychronously service from pegasus to unlink process
			- fix to have the crossair/whiteborder easily displayed
			- refactor to activate crosshairs and sinden borders on moves or clicks
	- introduction of windows arcade loader advance emulator settings:
		- introduce first menu
		- void timer loading when we check if component exists for menu
		- add finding of .exe file(s) and its size to identify game
		- reuse parameterlists from teknoparrot for wal
		- add wal exe index, exe finding and matching
		- add display of info from exe indexes
		- add size and md5 hash as info of this game in menu
		- update "find" of .exe file to be compatible pixL and ubuntu dev env
		- to use now common prefix "base" for all emulators
		- add wine engine from proton installation also
		- improve display of size for "base" prefix
		- manage any "common" or "emulator" prefix base cases
		- change icon in case of removing/deletion of bottles/prefixes/layers
		- add check of wal tricks also
		- change "auto" mode for wine renderer, to let emulator manage graphical layer in this case now

## [pixL-master] - 2025-05-16 - v0.1.11
- Fixes:
	- open(write/append)file directly in classes for robustness of updates/downloads
	- deactivate some debug logs
	- fix to manage one level of directory for shaders (opengl/vulkan) and display it for sorting of shaders

- Features:
	- add overlay support for xemu + fix for dolphin
	- add vsync, scanlines and dsp emulation parameters in XEMU advanced emulator settings
	- add information on "rom extensions" available by core/emulator in menu
	- introduce new "auto emulator/core selection" using rom extensions and priorities
	- add "auto selection" menu navigation and menu visibility management
	- add feature to find gamelist xml files for a root system and first level of subdirectory
	- add parameter to activate gamelist(s) search in first level of subdirectories
	- add parameter in "model2emu" menu for wine renderer
	- add feature to manage "plugin" from share/plugin directory:
		- manage decompression of .plugin zip file
		- new simpler way using unzip thread using QuaZip
	- add icon/label/fs of storage devices for each directories and shorter in advanced directories configurations

## [pixL-master] - 2025-03-18 - v0.1.10
- Features:
	- add Amazon Luna controller layout
	- update ratio Google Stadia
    - add "pixL patches" repository for updates
	- add usage of MegaBezel shaders using our overlays (reflections, glass ...) by system/custom overlays
	- fix to add possibility to use SSID in parts separated with spaces (until 6)
	- second/virtual screen feature (Beta feature):
		- add feature to take into account also disconnected screens with resolutions/frequences
		- fix to add more tmp file generation during changes to improve refresh of info in UI
		- for virtual, return now only virtual (for intel) or disconnected ones (for nvidia/amd) in case of virtual outputs
		- fix to reboot only for nvidia GPU to setup virtual screens for the moment 
		- fix to propose to reboot only for nvidia GPU to setup virtual screens for the moment
		- filter better NVIDIA vs INTEL/AMD outputs
	- PS2 features:
		- add overlay support option in menu for Sony PS2 including libretro core and PCSX2 sandalone emulator 
		- add crosshairs option in menu for PCSX2 standalone emulator
		- add split screen hack/fullstretch options in menu for PCSX2 standalone emulator
		- add "GUI at start", "fast boot" and "inject system language in BIOS" from PCSX2 menu
		- add possibility to launch PS2 BIOS from Pegasus menu
		- clarify asia BIOS usage + add more comments
		- add more comment/warning about "fast boot" feature

## [pixL-master] - 2024-12-24 - v0.1.9
- Features:
	- add auto change disc option on dolphin
	- add 8bitdo sn30 pro+ controller layout
	- add 8bitdo arcade stick controller layout and icon
	- add Google stadia controller layout and icon
	- add 8bitdo sn30 pro controller layout and icon
	- add xbox series s/x controller layout
	- bump xbox series s/x 20 years controller layout
	- add Nintendo wiimote controller layout (not yet activated, because not completed finally)
	- add auto change disc option in menu advanced settings emulator for dolphin
	- add crt colors, upscale mode and supersampling options in menu advanced settings emulator for supermodel
	- add new options in menu advanced settings emulator for RCPS3 as: 
		- Resolution Scale, Output Scaling Mode, CurrentStylesheet (themes setting emulator)
		- VSync, UPNP, Network Statut, RPCN Statut, Username, Password and Token
	- add capacity to have a multi-usage of same stick as DPAD/LSTICK/RSTICK in 8bitdo arcade stick
	- "Second Screen" in game features (Beta):
		- add parameter to select virtual screen(s)
		- add script called after configuration change to prepare conf before reboot
		- alert for more than one virtual screen
		- finalize parameters to manage layout/second display
		- add menu for remote display and weylus service (re)start
		- add "(Beta)" annotations for some advanced features for the moment 
		- For cemu:
			- add parameters to manage wii u gamepad display
			- add advanced parameter to manage mapping using SDL Button labels
			- add rumble power to manage rumble for controllers compatible
			- add rumble simulation from menu using a script
		- For Citra:
			- add parameters to manage 3ds bottom screen display
			- finalize parameters to manage layout/second display
- Fixes:
	- fix brightness/contrast during dpad rotations
	- fix to navigate between left/right x/y axis in gamepad editor
	- fix to change theme loading way
	- fix to update "previous value" after each changes/saves in video settings

## [pixL-master] - 2025-03-18 - v0.1.8.5
- Fixes:
    - fix download directories for pixL-OS updates (mandatory to upgrade to pixL-OS v1.38)
    - wait now download asynchronously and launch install script only after
    - manage dynamically network reply/sender for updates
    - adding fileIOWriter thread to avoid to be stuck during download/saving of files + cleaning/refactoring

## [pixL-master] - 2025-01-20 - v0.1.8.4
- Features:
    - add "pixL patches" repository for updates

## [pixL-master] - 2024-12-02 - v0.1.8.3
- Quick fixes:
	- add CHD support for retroachievements display
	- add 7zip and libz for CHD decompression 
	- remove "buggy" RA debug logs part
    - generate a crc for RA cache if crc32 is missing/not scrapped

## [pixL-master] - 2024-11-02 - v0.1.8.2
- Quick fixes:
    - clarify log tags for ESInput "controllers" functions
    - fix to change way to detect "triggers" configuration using signs changing (for issue with some steam deck and some new controller firmwares) 

## [pixL-master] - 2024-11-02 - v0.1.8.1
- Quick fixes:
    - add new log for last  game launch useful for debug (from /recalbox/share/system/logs/lastgamelaunch.log)
    - add restart button for bluetooth stack from menu
    - fix media.xml paths of media/game when games are moved or using other ways (share vs directory)

## [pixL-master] - 2024-10-19 - v0.1.8
- Features:
	- add new asset for media folder and tag
	- add "fullmedia" for obtain many media with multi-resultat-scrape
	- move directory <-> assets lists to be used for import but also generation of media.xml
	- new method to add skraper media metadata and generate media.xml file
	- add a solution to use image or images media directory as asset
	- bump rcheevos in v11.4.0
	- copy controllers parameters in Dolphin Advanced Menu (wii & gamecube system) for wiimote/gamecube controllers emulation
	- add buttons mapping/nunchuk activation in Dolphin Advanced Menu (wii)
	- french translations for new features and advanced emulator settings
	- "mount" devices features:
		- add externals usb and internals drive
		- add info about on "share" sizes in settings menu
		- add details/purcentages on INTERNAL/EXFAT/NTFS
		- display storage/label for internal "share" also
		- to display size for device not mount also (no free size in this case)
		- using tmp files now to be quicker and refresh quickly in menu
		- add usb/ssd/hdd/sd/nvme/network icons and manage icons about types of storage
		- add show popup from http api from Pegasus
		- add optional parameterList for 'action' request
		- add usbmount-add/remove interaction and to parse new ROMS directories if needed
		- add features for list using check boxes
		- add themes directories configuration including internal/external devices
		- move in specific menu/qml the advanced directories configuration
		- manage restart if needed for themes/roms directories
		- reduce number of roms/themes directories check now
		- add "exeternals" directories mount also from "network" using ROMS0 to ROMS3
		- add management of the 10 paths targeted now ;-)
		- introduce "bind" mounts of BIOS directory
		- propose reboot now if share configuration changed
		- add alert message for ext4 partition
		- for paths possibility now to force refresh of dirs especially for parametersList
		- single play (cd-rom):
			- fix game loading and parameters (tested with psx cd-rom ;-)
			- use dynamic shortname setting now and not only psx case
			- add additional notifications (mount,eject) for cd-rom
			- improve way to display/close cdrom dialog box
			- to manage several cdrom drive when retroatch is called
		- dumper/reader cartridge roms/saves:
			- retrode rom dumper introduction/detection
			- usb-nes rom dumper introduction/detection
			- improve cardridge switch/change + remove md5sum for the moment
			- add sha1 calculation for NES 2.0 xml DB usage + extraction of info
			- detect/identify/search and animate cartridge picture from sha-1/naming
			- stable implementation to manage reload, unplugged, unknown, identified and disconnected states
			- add crc32 search for retrode cases
			- add a first menu and configuration for Game Reader/Dumper
			- add possibility to save info about rom identified by pixL in .csv file
			- start to manage save usage for usbnes
			- manage usb-nes dumps of rom + sync name for rom/save launched
			- add crc32 in name to insure unicity (but not similar to screenscaper or no-intro)
			- add icons for supported systems in dialog box
			- add significant retrode parameters in dumper/reader settings
			- add management of RETRODE.CFG update for 'advanced' parameters
			- introduction of Wait Dialog in case of retrode rom loading that block UI

- Fixes:
	- remove debug logs that could generate issues
	- fix to avoid overload of logo/wheel for existing themes
	- fix rcheevos to have "Gamecube" in iso format for RA (https://github.com/RetroAchievements/rcheevos/pull/353)
	- add tmp files generation if missing to improve performance
	- set as INTERNAL value for Internal SHARE
	- fix on save of value for system.video.screens.mode
	- fix on save of value using previous values in some cases
	- find the best compromising for popup resize depending of content
	- add deadzone for pegasus + manage better sign detection during configuration of controllers
	- add more checks and exceptions management to avoid crash at start during parsing of information about partitions
	- move pegasus-frontend window to well reasign current applications on primary screen when it's needed
	- fix video mode internalvalue not well set in some times
	- remove initial tag line from pixL background (used for "updates" list)

## [pixL-master] - 2024-07-07 - v0.1.7
- Fixes:
	- fix ip display in settings menu
	- reduce size of navigation.wav file sound effect to win in velocity during scrollling of sound bar

- Features:
	- add new menu for emulators configuration
	- add dedicated qml(menu) for suyu
	- add vsync option for suyu
	- pixL upgrade/update improvements:
	    - in scriptmanager, add dedicated thread to execute script as install.sh and without UI blocking
	    - use "shutdown -r now" command to do a full reboot now
	    - change to well display status immediately when we load Updates view
	    - add popup at start when full upgrade is done or failed
	    - add management to resume download if file already exists in download directory
	    - fix display using 'long qint64' and not just 'int' for assets size
	    - add feature to be able to change download directory for update including size & raw format management
	    - not count file not well downloaded now (to detect better issues)
	    - add feature to be able to test updates from personal repo for dev purposes (using updates.devuser parameter)
	- add Cemu update online
	- add Standalone Mame online update (mamedev-mame) + Change repo naming for libretro mame (libretro-mame) (should be change in pixL repo after pixL Beta 36 deployement)

## [pixL-master] - 2024-03-05 - v0.1.6
- Features:
	- add possibility to use 'dev' updates to help testing of OS update by developers
	- use recalbox.conf "updates." parameters now
	- add docked mode options in advanced emulator settings for Yuzu
	- add more log at start for QT Library Information about version and paths
	- add token saving also in recalbox.conf parameters now for configgen/emulators
	- use hash of login+password now to discriminate cache and change about retroachievement token
	- add "overlay" option for 3 systems:   model2/3 and triforce + fixes
	- get default "overlays" value of system option from global one
	- add menu advanced emulator settings for Duckstation
	- add Vsync options in advanced emulator settings for Pcsx2
	- add 8bitdo sfc30 and snes30 as snes controller layout/icon
	- add details on "bluetooth autopairing" in menu to confirm that pairing is lost after reboot
	- add management of "embedded" pixL games from share_init (could be hide from "interface/games library loading" menu)
	- gamecontrollerdb updated with a 24th Feb 2024 version
	- to select connnected/available audio output in priority to first boot or when previous output selected is missing
	- use new MultivalueOption/MultivalueBox design for all menus using parameters list
	- lang submodule updated to have last translations for last features
	- 'embedded' games management:
		- to have the games from share_init visible also
		- add option from menu to hide embedded pixL games
		- fix to be able to generate media.xml from "share_init" games also
	- support of sinden lightgun:
		- management of border in pegasus
		- manage display of crosshair
		- add sinden lightgun icon font
		- rework border and way to resize theme/menu
		- manage recoil mode and colors from xml .config file
		- quick rework border/crosshair management
		- spinner/dialog box to restart sinden lightgun service
	- lightguns feature:
		- add way to read lightgun.cfg as metadata
		- add and manage "lightgungame" property setting to game model for usage by theme
		- able to to manage several systems regrouped in 'lightgun.cfg'
		- able to manage "<roms>" tag from "lightgun.cfg"
	- new screens management:
		- add activation/deactivation primary screen
		- replace 'marquee' word by 'secondary' word to be consistent
		- screen modes setting as 'switch', 'clone' or 'extended'
		- fix to really set all parameters when we apply settings before to launch 'externalscreen' script
		- fix to improve update of parameters from lists with translation
		- add binding/api for screens enabled
		- add possibility to accept/cancel changes and restore previous configuration/values
		- add possibility to change audio output/device from script and http api depending of screen activated
		- pass to 15 seconds now before to restore settings if issue
	- steamdeck/handheld pc features:
		- management of brightness in pegasus
		- introduce HTTP API to interact between scripts and pegasus-frontend (for volume first)
		- add action from HTTP api to be able to restart, reboot and shutdown
		- pegasus adapted to accept external command using hotkeys with BTN_MODE or BTN_SELECT
		- fix slider display/visibility in menu
		- vertical sliders display when volume/brightness change
		- add icon using symbol in vertical slider
		- for battery/power management:
			- remove android code to activate sdl power
			- change batterycheck to 5 seconds (it was 30 s before) to detect plug/unplug quicker
	- model2emu menu:
		- add scanlines option from model2emu menu
		- add first "wine" parameters for model2emu settings
		- add more details for wine/appimage options
		- have left/right selection of options for model2emu
		- add wine parameters for model2emu about audio driver and soft renderer
		- display wine/wine64 now and add button/icons/dialog box to confirm clean of bottles
		- model2emu parameters for wine set as beta feature for the moment

- Fixes:
	- add support of "-v" and "v" tags in updates versions in upper case also now
	- use recalbox.conf to store last check time for updates
	- start to change some QML import for QT 5.15 (tested with new buildroot version also)
	- quick fix for retroachievement display to restore previous behavior due to issue with hashlibrary parsing and when 'mass' hash calculation/check is deactivated.
	- fix warning libpng ICCP bad profile
	- restore RetroAchievements features by adding valid "user-agent", "accept" and "host" header data
	- fix S40bluetooth to S40bluetoothd since buildroot 2023.08
	- fix bluetoothctl to use new command syntax to check devices already paired in pixL
	- improve robustness on checking of bluetooth paired devices
	- remove dooblons of paired bluetooth device if exists
	- fix sdl2 by "Assert" replacing by "If" to avoid de/connection/mapping crash
	- fix sdl2 by removing from list on disconnect in all cases
	- to really select wifi to "connect" and not from priority finally
	- manage now CRC in GUID with re-use of existing mappings
	- remove orientation that impact "vertical" screen
	- 2 interceptions of crash added to avoid issues and linked to logs
	- remove some debug logs to avoid border effects
	- remove too logs set from Info to Debug now for PulseAudio Controller
	- remove depreacated i915 tip from menu
	- fix to improve volume update from menu
	- cleaning unused codes about multivalueboxes
	- quick fix to replace multivalueoption by simplebutton for account part
	- fix to align better label and parameter value
	- remove/block multi-connect as steam deck (in case of wine)
	- fix to reboot/restart using 'system' c++ command as more stable
	- recenter label for slideroption in menu to have more space for note
	- use a tip to pre-load shaders list from storage and avoid bad effect when we load shader list in menu

## [pixL-master] - 2023-11-13 - v0.1.5
- Features:
	- bump libretro-common using commit 01c612 - 18-08-2023
	- bump rcheevos v10.7.1 - using commit 3af1e2f - 02-07-2023
	- management of flags (pad,keyboard,mouse,lightgun,retroarchievements) from systemlist.xml
	- new retroachievements management:
		- prepare to have a retroachievements provider and hasmap to store lists of games
		- set a provider of RA hashlibrary using download/cache from metadata
		- using hash library to check retroachievements info (gameid/hash)
		- get game id from hashlibrary with getter using thread
		- rework RA check function and function to fill details on retroachievements using hash library
		- set Retroachievements helper as static from Game class
		- update hooks for rc_hash library from rcheevos and working for all systems including also Arcade for RA in version 10.7.1
		- load RA hashes library by the provider at launch/restart
		- manage new cache now for MD5 RA hash using CRC32 hash as reference
		- optimization for token, hash generation and api calling
		- option in menu to search/identify games with retroachievements (in Beta for the moment)

- Fixes:
	- fix warning url reference when we check retroarch netplay lobby
	- fix warning url reference when we check retroachievement api
	- fix warning url reference when we check any "update" repo
	- fix to bump easily rcheevos in pegasus-frontend project
	- fix to bump easily libretro-common in pegasus-frontend project
	- fix to rework logs to have recalbox.log/lastrun.log and common formats
	- fix to have lastrun.log in /recalbox/share/system/logs
	- quick fix for naming and icons bugs of display in controllers list

## [pixL-master] - 2023-07-28 - v0.1.4
- Build:
	- upgrade c++ to 17 in pegasus-front build
	- upgrade gcc on 12.2.0 in pegasus-front build

- Features:
	- set visible only if vulkan is compatible
	- add new menu for emulators configuration :
		- add dedicated qml(menu) for model2emu
		- add dedicated qml(menu) for dolphin
		- add dedicated qml(menu) for pcsx2
		- add dedicated qml(menu) for citra
		- add dedicated qml(menu) for cemu
		- add dedicated qml(menu) for xemu
		- add dedicated qml(menu) for supermodel
		- add dedicated qml(menu) for ppsspp
		- add dedicated qml(menu) for yuzu
		- add dedicated qml(menu) for retroarch
		- add dedicated qml(menu) for dolphin-triforce
		- fix missing crosshairs option in menu for supermodel
		- refactoring configgen and user options
		- add vsync option for yuzu and cemu

- Fixes:
	- new way to have local ip for wifi/ethernet and to manage more cases of ethernet/wifi adapter naming #[50]

## [pixL-master] - 2023-05-26 - v0.1.3
- Fixes:
	- Asset map folder loading
- Fixes:
	- fix rename hostname RECALBOX to PIXL

- Features:
	- change settings for "share" path from "/.emulationstation/" to "/.config/pegasus-frontend/"
	- change settings for "dev" path from "/etc/emulationstation" to "/etc/pegasus-frontend"
	- change name/path from  es_bios.xml to bios.xml
	- change paremeter for debug logs from "emulationstation.debuglogs" to "frontend.debuglogs" (same for warn and info)
	- change parameter from "emulationstation.gamelistonly" to "pegasus.gamelistonly" (same for gamelistfirst also)
	- change name/path from es_input.cfg to input.cfg
	- replace usage of es_log.txt by recalbox.log now

## [pixL-master] - 2023-04-29 - v0.1.2
- Fixes:
	- check more regularly json from temp and change delay from timer (check after 20s)
	- fix gamepadManager to avoid to trim controller name that generate missmatching
	- fix on emulator configuration to well display emulator and core names
	- fix to accept core/emulator without version and to well display it in menu
	- remove 'sortfilterproxymodel' submodule as remote one to have it locally and simplify maintenance
	- remove recopy of data from collections to games for optimization
	- improvement of caches for qml and js
	- menu section deactivated from removing xow
	- improve methods to check battery capacity since xone/xpadneo integration
	- fix to display better the icon used for xbox one/series controllers
	- fix to change way to detect dualsense ps5 controller using new firmware to have a best display of icon in bluetooth menu
	- fix shaders list and retro/scanline option
	- fix cheevos option auto-screenshot and unlock sound

- Features:
	- add display in GB for online update >= than 1024 Mo + translate in french
	- add new way to have "system manufacturer" from game object (as from collections)
	- add filtering by array of indexes from 'sortfilterproxymodel' to help filtering/caching for 'MyCollections' from gameOS-pixL
	- manage 'deviceLayout' parameter from es_input.cfg to force layout usage by GUID but also for icons (except in bluetooth interface where it's not yet possible)
	- add icon for ps5 controllers
	- refine icons affectation for xbox360, ps5 and xbox
	- add redshift option + translate in french
	- add autopair option for bluetooth controllers + translate in french
	- request reboot if bluetooth/autopair parameters changed + translate in french
	- add cheevos option challenge indicators + translate in french
	- show vulkan option for all intel/nvidia + translate in french

## [pixL-master] - 2023-01-21 - v0.1.1
- Features:
	- add generic functions to be able to manage theme reloading itself
	- reorganize "interface" menu and add section "Games loading"
	- add annotation "(Beta)" in few menu to clarify state of new menu to test
		- set 'multi-windows' and 'keep theme loaded' options as 'Beta' paremeters/features for interface
	- new 'Beta' parameters/features for interface:
		- "Gamelist First" : to well manage systems with and without gamelist in the same scan.
		- "Medialist" : to create media.xml and use this list for media not present in gamelists (improve loading after first boot or changes)
		- "Media 'on Demand'" to load media dynamically when it's requested, to avoid initial Games loading
	- new link in assets to know game (same tip as done for game with collection)
	- management of media.xml regenration using gamelists size/date changes
	- hide media list option if skraper media is deactivated
	- new FR translation for new parameters/section in menu
	- best display in menu when we return to line in notes and improved translations
	- add systemShortName as property fro QML usage in collections filtering

- Fixes:
	- now check updates only at start/reboot/restart and every 30 minutes (no check just after game session as it was done before)
	- move bluetooth menu to avoid bad behaviors to have optional menu in first position

## [pixL-master] - 2022-12-09 - v0.1.0
- Fixes:
	- fix x/y config field selection for default controller layout in gamepad editor 
	- fix to ignore updates without entries to well manage navigation in list
	- fix to put every seconds for refresh to avoid error at launch of the update list also 
	- fix to manage parenthesis from component name
	- fixes for updates robustness and debug/error logs

- Features:
	- add version display in theme selection
	- add switch pro controller layout
	- add popup when 'update' installation is failed or succeed
	- remove update from 'updates' list is installed with success with additional actions as reboot/restart
	- remove 'updates' menu immediatelly if all updates are installed without additional actions
	- manage beta and release independently and from version of build as "pixL-Beta-29.1" or "pixL-Release-1.0"
	- manage pixL-OS online update for beta and release (include OS pre-release from build)

## [pixL-master] - 2022-11-18 - v0.0.9
- GameOS-pixL Theme:
	- optimize scan folder for load all media download by scraper
	- extraction of this theme from Pegasus (Default themes will be avilable from share_init/themes now)

- Fixes:
	- wifi-first-activation-not-list-proposed #[13]
	- fix up to option WifiNetwork not work in setting menu if wifi enabled
	- update translation fr for color setting and axis controller
	- virtualkeyboard activate by default #[33]
	- fix loading of SDL user mappings during start #[39]

- Features:
	- add system videos from 'share/videos' directory in collections (to be used with Shinretro theme)
	- add volume only for video boot
	- translation about: parameter lists, vulkan driver, boot video volume
	- gamepad editor custom view for N64 Controllers (switch one, 8bitdo one, original ones using adapter)
	- support of +r/-r and -y/+y axis management for buttons of right stick as for N64 controllers
	- optimization folder for all pad
	- add detection of Mayflash N64 controler adapter V1 as N64 controller for gamepad editor
	- Change color of background, text, and selected in settings menu 
	- add layout controller PS5
	- add shinretro update online
	- add xboxone controller layout

- News:
	- Add update online for supermodel, citra-emu, pcsx2, dolphin-emu, libretro-mame, xemu

## [recalbox-integration] - 2022-09-12 - v0.0.8

- New API features:
	- add System 'type', 'releasedate' & 'manufacturer' as new info from systemlist.xml and accessible from api.colletions
	- add new property on api.collections for themes to be able to call ressources from Screen Scraper using 'ScreenScraperId'

- Theme translation feature support:
	- add translator and .qm loading for theme from /lang theme directory
	- use en language by default if no file other language available (to force reload)

- Multi-windows support:
	- add capacity to keep theme loaded in pegasus or not
	- add any new way to launch game in multi-windows mode
	- add options for multi-windows and theme keep loaded 
	- add best workdir management and pid check in a simple way to launch in background
	- add time to well check the pid
	- add launchedgamefile property to manage state of launch from api now
	- add api.launchedgame to know which game is running
	- add guide key in pegasus to be take into account
	- add global variable for guide button pressed for frontend & theme

- GameOS-pixL Theme:
	- new design management : include a designer for main view + vertical List feature
	- emulator loading improvements : add api usage to be compatible with Pegasus multi-windows feature
	- Multi-languages-support : introduce translation capacity in theme using linquist tools
	- select random game in games list with R1+L1 (from Grid or VerticalList)

- rework video settings:
	- change cmd awk: remove all cat xrandr.tmp to read in awk cmd
	- remove multivaluebox not used from qml file
	- force write parameters before save in recalbox.conf and to launch script

- Other features:
	- add sound in volume settings
	- change favorites.txt path in the share to saves/usersettings/
	- system-information: use tmp file for reading and add vulkan information
	- add translation in Pegasus loading phase (in cpp code)
	- add translation in Pegasus parameterlists (in cpp code)
	- New "qmlutils" component to manage horizontal scrolling
	- add icons displayed for generix x-box pad for xbox 360/One/Series
	- add option to force vulkan video driver (only for nvidia-driver)
	- add translation for vulkan video driver menu
	- add online upgrade for libretro-mame 

- Fixes:
	- several fixes on QML source codes (var to other type, etc..)
	- fix log error in cmd to silent errors
	- fix typo on informationSystem for 'thread' and 'vulkan'
	- fix "Information System" to improve performance on display (and for vulkan info)
	- Fix shaders selection for vulkan and opengl
	- change url to download online versions from new repo

## [recalbox-integration] - 2022-07-08 - v0.0.7
- fix on management of shaders display/selection
- i915 Driver force-probe activation integration (to correct some issues with sound outputs)
- fix refresh functions for wifi, bluetooth and settings view (due to bad timeout parameter)
- add fr translation for i915 force-probe menu + fixes (wifi notes)
- GameOS-pixL:
	- adding logos for new 'naomi2' system and also new 5 logos for screenshots 'system' and also ports system

## [recalbox-integration] - 2022-06-03 - v0.0.6
- GameOS-pixL:
	- adding logos for new 'xbox' & 'chihiro' system
	- fix to update 5 logos for 'odyssey2' system
	- fix to use L1/R1 for letter nav & L2/R2 for system nav in platform page
	- fix on gridview width in platform page
	- Introduction of overlays & logos options in gameView of this theme
	- Usage of overlays also in demo mode of this theme
	- adding logos for new 'triforce' system
	- adding "beta" logo on system using an emulator 'low'
- fix for controllers to deactivate trim for names with spaces
- fix to add new system logos in qrc for embedded GameOS-pixL theme
- Wifi implementation:
	- regroup 'networks' parameters in the same section in settings menu (remove duplicate system section in the same time)
	- add view to read available wifi access points.
	- add icons in font to manage signal/frequency
	- add function/button to enable/disable wifi
	- add dialog box to enter key, select priority
	- add management of virtual keyboard
	- fix to display virtual keyboard only for 'visible' edition field
	- change to have 'connect' button only for 'priority one' wifi
	- Add check of IP/Wifi connection to well display it in Settings menu
- global meta data improvements:
	- add more inputs take from systemlist.xml (keep compatibility with es_systems.cfg)
	- fix to propose netplay only for 'libretro' core for the moment
	- confirm some info about some parameters from systemlist.xml and .corenames files
- Lang:
	- Add french translation for new wifi feature
	- Update all lang files to be ready for translation after wifi feature.
	- fix pixL issue 15

## [recalbox-integration] - 2022-05-06 - v0.0.5
- new feature including nvidia drivers installation as udpate proposed by Pegasus (need reboot)
- improvement and fix to well manage updates remotly but also local.
- fix to clarify the progress bar animation and using colors on results (green for ok, red for not ok)
- fix on lang: update for controller helps/views [Thanks Sebio]
- manage multiversions by updates repo to manage compatibility and several versions installable (as for nvidia drivers)
- fix to clean files in /tmp for updates
- fix on icon management of udpates
- index of selected version for udpates introduced to avoid mistmatch for display and during installation

## [recalbox-integration] - 2022-04-23 - v0.0.4
- lang: bump last translation fr (update on bios, restart and controller menu)
- introduction of online update for cores
- first updatable core: libretro fbneo

## [recalbox-integration] - 2022-04-21 - v0.0.3
- menu: refact menu advanced controller
- menu: remove focus on toogle option 
- icon: fix aligned icon on text 
- icon: fix file format for the 3 new icons
- menu: enable first true on ps3 controller drivers
- controllers improvements:
	- change way to find mapping (es_input -> sdl2)
	- fix asynchronous disconnection using bluetooth
	- set way to manage order  of player/device
	- fix bluetooth to remove not well paired device or not identified as paired.
	- fix bluetooth to add devices already paired in recalbox.conf
	- fix on icon used when name/service is not defined
	- add vendor search and save when restore of paired devices
	- bluetooth : improve verification/timing for devices already paired
	- add icon for Snakebyte idroid:con
	- Introduce parameter and menu to be able to reset bluetooth at each start of Pegasus
	- fix on battery reading/refresh from bluetooth menu
	- add icon for 8BitDo SN30pro+
	- best icon management to use globally and from main.qml
	- add management of SDL instance id to see change/move
	- icon: change positionning in bluetooth device and controllers list
	- icon: to add arcade sticks (8 buttons) black & white
	- game controller database: updated to accept SDL 2.0.16 format from SDL 2.0.14 
	- game controller database: add last version from https://github.com/gabomdq/SDL_GameControllerDB
	- add matching for drangonrise and xinmo using arcade panel icon
	- icon: add vertical double directions icon
	- simplebutton: hide/show underline and capacity to select
	- controllers: add selection, move icon and improve helps display
	- gamepad:  add more ids in gamepad object and to have more info
	- sdl2: rework introduced but still to move code in gamepadmanager
	- gamepadmanager: add more ids in gamepad creation
	- gamepad: first draft of rework on gamepad indexation (id, iid, index)
	- gamepad: add setting of device id for gamepad model
	- gamepad: clean recalbox.conf for gamepad(s) already disconnected
	- gampadeditor: fix to avoid bad effect when we remove device here
	- gamepad: to use index and not id now in some functions in qml/c++
	- sdl2: fix for build using SDL_JoystickDevicePathById
	- index: fix to update of index for all controllers during disconnect
	- udev: add code to integrate indexation from udev
	- gamepadlist: to edit directly the configuration from list
	- maxinputdevices: fix for best management of max input devices as global conf
	- icons: add detection of ultimarc j-pac as arcade panel device
	- controller: fix for better way to manage index for joystick 
	- custom pad tests:
		- snes: test gamepad images and way to have something customizable and generic
		- button: update to improve display of buttons on SNES
		- padbutton: definitive version managing recording/selection colors
		- layout: dpad snes highlight management as initial version
		- layout: dpad snes highlight management as improved version
		- gamepad_layout: dynamic loading of game controller layout
		- snes_layout: adding select, guide and start + parameters/cleaning
		- snes_layout: adding of L1/R1 & L2/R2 as shoulder/trigger
		- snes_layout: mapping management integration to avoid unused touch
		- nes_layout: adding switch online nes controller pictures 
		- nes_layout: first draft using ContainerCustom but still work ;-)
		- nes_layout: tested version using parameters and customizable layout
		- layouts: nes & snes layout using same QML codes by parameters
		- xbox360_layout: resources and first parameters added 
		- stick: completed management of sticks in "custom" layout set
		- xbox360: finalization of xbox360 use case
		- chore(cleaning): remove images not used finally
		- icons: use icon of sn30 pro+ for pro 2 from 8bitdo
		- pad: manage pad buttons as xbox vs snes/nes to switch a/b and x/y
		- icons: to well distinguish 8bitdo sn30 pro+/pro plus & pro 2
		- sticks: add red color during edition + some code cleanings
		- help: change details during edition of axis to precise up/left direction
		- hotkey: add info of "hotkey" near "guide" one
		- ps4_layout: add resources and parameters for ps4 ctrl layout
		- layout: change order of definition of L1/L2 or R1/R2 to avoid bad superposition
		- ps4_layout: support of dpad using independent buttons
		- layout: improve management of display and brightness/contrast
	- gamepadeditor: to be able to reset assignement of axis/button
	- hidname: test to get hidname more liable than name finally
	- sdl2: rework of maner to detect/manage mapping at controller connection
	- gamepadmanagersdl2: add way to get joystick path during debug on linux for dev
	- gamepadmanager: change process and way to well manage sdl2/esinput/custom mapping
	- sdl2manager: cleaning and optimization to well manage new naming
	- sdl2manager: optimization mapping affectation from name/guid 
	- icon-layout: to well manage icon/layout selection depending hidname
	- add xow daemon management for xbox one/series controllers
	- layout: force to default layout if doesn't exist for any controller
- sysinfo:
	- more info added as temp and gpu in 2 columns
	- merged methods to have all ways to get temps
	- fix to have best temperature display to ignore some cases and doubloon
	- last updates on gpus display and temperature parsing
	- lang : add last fr translation
- gamepad_manager_sdl2: some fixes of names management in mappings
- gamepadeditor: add custom way to elide long controller name due to adding of hid name now
- lang: add last fr translation
- confirm in title/comments that Sony part is only for PS3 sixasis
- bluetooth: some 'dev' logs deactivated and 'debug' ones improved
- bluetoohth: fix to restart bluetooth only during starting and not reloading after game session
- lang: new bump and all files are updated systematically on lupdate
- accountmain: add fix on SectionTitle to set font indendently
- gamepadeditor: add custom way to elide long controller name due to adding of hid name now
- controllersmenu: confirm in title/comments that Sony part is only for PS3 sixasis
- controllersmain: reduce controller icon of 10% and centralize verticaly

## [recalbox-integration] - 2022-02-12 - v0.0.2
- versionning: add version from git release and OS version in Pegasus
- localization: fix "american english" multiple menu display in buildroot
- add "-verbose" argument to configgen launching in case of debug activated
- introduce "information system" view:
	- add eth0/wlan0 in "information system"
- remove MenuBox.qml legacy code
- introduction of "virtual keyboard" component:
	- management of display or not of virtual keyboard
	- introduce InputPanel to manage VirtualKeyboard UI
	- TextFieldOption.qml done to replace progressively TextFiled.qml
	- add loader in inputPanel to access object from child view
	- new generic functions to manage virtual keyboard
	- active virtualkeyboard loader only if activated in settings
	- introduction of autoscroller for editbox using virtual keyboard
	- fix on appsettings to remove backspace keyboard touch as cancel command
	- fix in main to manage virtual keyboard in flickable
	- bump theme to sync virtual keyboard dev
- cleaning: comments some debug logs
- introduction of "updates" management feature:
	- first API functions and with structure to interact with QML
	- add parsing about assets
	- add scan structure for updates
	- adding visible condition and scroll text for description in detailedbutton
	- changes to integrate model and way to manage menu display in detailedbutton
	- optimize visibility of picture and word wrapping in detailedbutton
	- improve parrallel download of json information
	- improve assets management from github
	- verify version using vX.Y.Z format and manage beta version
	- add tag in note of updates
	- simplify way to use tag without annotate it
	- add download manager and progress bar
	- add selection of version index depending of beta flag
	- modify column width to adapt with preview display in detailedbutton
	- remove releaseTitle and keep only tag in title
	- fix updates class in case of pre-release take into account
	- add picture as png logo in generic dialog
	- optimized version using until 20 parallel downloaders
	- improve resize, margin depending data to display in detailedbutton
	- manage icon and picture online from repo
	- fix to remove "return" in description from repo
	- add unit for total assets size
	- change frequency of repo check and timer runnings
	- add background description using color from theme in detailedbutton
	- add management of installation steps and skeleton to run process
	- fix in mainmenu to manage when "updates" button is visible for key nav
	- introduction of progressbar with green and red ones.
	- errorCode management added
	- add restart and reboot using errorCode for updates
	- bump theme to sync virtual keyboard dev
- restart feature added in menu with popup of confirmation
- introduction of "Bios Checking menu":
	- fix bios info view
	- add button help view 
	- fix many property 
	- introduction of API with md5 calculation for bios
	- integration of bios api in QML interface
- rename NetplayInformation to NetplayRooms
- add display of version for all standalone emulator also as for libretro ones
- improvements on loading performance:
	- some metadata processing improvements
	- add skraper media option
	- tentative to use multithread and multicores (cancelled)
	- fix to well display the name of gamelist under parsing
	- change list of collections in game by a simple collection
	- cleaning some debug/info logs
	- remove legacy filtering about arcade games
	- optimization loading versions detail of standalone cores
	- fix support of "hidden" tag from gamelists
	- bump gameos theme for perf-loading-improvements

## [recalbox-integration] - 2021-12-31 - v0.0.1
- fix controllers: change delimiter in recalbox.conf for controller parts (to avoid issue for controller name with ":")
- fix controllers: after test and check of name '|' delimiter seems the best
- fix bluetooth: add a connect command after recalpair
- fix bluetooth: to increase timeout from 30s to 60s for some cases
- fix in es_state.inf lists for game without gamelist data
- overlay: add on/off option from menu
- translation: update french ones
- video: settings display
- video: add component xandr
- video: add toogle option and add button to apply
- menu: color and size of slider and switch
- video: add two parameter list for position and rotation xrandr
- video: change menu input name and rework rollable menu
- video: fix key name for primary and secondary screen
- bluetooth: add legacy "buggy" scripts if needed
- system api: add parameters to manage escaped characters or not in run command
- bluetooth: remove escaped characters to improve legacy pair script
- system api: new async command way
- bluetooth: using runAsync function from API
- bluetooth: add logs in searchDeviceInLists
- bluetooth: correct matching in case of legacy scanning
- keys:  add management of new key event for Netplay menu access
- netplay: introduction of netplay information view
- netplay: introduction of friend's rooms
- netplay: management of retroarch lobby/reading list from json downloaded.
- netplay: adding logo/icons to display and using colors
- netplay: optimization on list refresh and memory management
- netplay: usage of searchGame component to search by CRC and file name
- netplay: display of media as logo and screenshot for the moment in the netplay information buttons
- netplay: management of case using "00000000" crc value
- netplay: management of cores version/long name display/comparaisons using system/configs/retroarch.corenames file
- netplay: new dialog box to select frineds and passwords before to join or create room.
- netplay: add lob to ping and know latency
- netplay: add telnet using ip/port checking before to launch retroarch and avoid long black screen display when room is finally not available
- netplay: introduction of launchNetplay() from game and gameFile object.
- netplay: add function in main.qml (for all themes) to check netplay capacity for a game
- gameOS: add icons for netplay room using 'select'
- gameOS: add button in GameView to play game using netplay (only for system using a core compatible)
- netplay: add spinner during loading/refresh of lobby
- netplay: need to activate to have access to lobby and button display.
- netplay: set to "Anonymous" nickname if netplay activated but nickname empty
- gameOS: introduction of L1/R1 in gameview to change game quickly in a same system
- gameOS: demo mode introduced with parameters in Gamedetails settings
- gameOS: fix on L2/R2 usage in system view
- project-cd: add png timer and main popup cd
- project-cd: add personalised popup
- project-cd: remove tmp file on launch eject or back
- project-cd:  change cat to grep with -s option for silent log
- project-cd: running popup on splaslayer complete
- single play: introduction of new way to run an independnat game/rom (outside a list or/and share)
- single play: add api to find system from shortname, to set file path and title(optional)
- single play: add api to "connect" game to launcher
- single play: manage specifically case for path using "crdom://"
- project-cd: update cdRomDialog to manage directly icon/cd picture
- project-cd: add launch api for cdrom
- project-cd: add default png for many console 
- video: fix parameter list video
- menu: add icons for entry menu and sections
- bump last version of gameOS.

## [recalbox-integration] - 2021-10-13
- Fix loading bar progress (upper than 100% were possible)
- bump last gameOs-pixL theme for :
	- fix settings for 'play stats' conf
	- add new feature to change automatically favorite displayed in header of showcaseview
	- add play time, play count and last played in game info and also in settings
	
## [bluetooth-controllers-feature] - 2021-10-12
- new menu to integrate Bluetooth devices (My Devices, Discovered Devices, Ignored Devices)
- new parameters for bluetooth features
- usage of QTbluetooth
- restart regularly bluetooth to improve checking
- manage several type of search device: legacy (still to test), device discovery, full service discovery, short service discovery
- usage API to get vendor name from mac address
- compare known devices and discovered devices to avoid doublons
- manage selections of items between lists of devices
- reading existing bluetooth device from recalbox.conf
- management of icon dynamically from keywords/types
- new dialog box to have '3 choices' dialog box
- introduction of 2 new api.internal.system to run shell commands and scripts
- manage/resize icons in dialogbox
- added options for pairing methods.
- add parameters to hide: no name and unknown vendor
- add checking of pairing success
- add icon for pairing, connected
- add logo of controllers depending of name for several devices as controllers, audio speaker and headset
- add info/logo for battery capacity (only for Nintendo Switch and Sony PS4 devices for the moment)
- create a command to know if we are in debug or not for bluetooth testing based on hostname ;-)
- add disconnect feature (cool for speakers ;-)
- add function in qml to clean shell command using new api.internal.system.run
- fix when no network to unblock UI
- add icon in font for joycon (r/l) + switch pro controller
- map new icons in listmodel for devices icons
- fix gamepadeditor on new controller view displayed
- display now list of all controllers connected in menu (for future use and change order)

## [recalbox-integration] - 2021-09-27
- bump updated sortfilterproxymodel

## [loading-bar-improvements] - 2021-09-27
- improved provider progress reporting
- add more informatin and steps

## [app-close-menu-renewal-for-qt-creator-debug] - 2021-09-15
- change to "PEGASUS (pixL version)"
- renewal close app feature for debug usage / condition of display inversed (not available by default)

## [controller-not-known-bug] - 2021-09-08
- fix to correct issue with "unknown" controllers by SDL
- update logs info used for dev (log lines in comment)

## [recalbox-integration] - 2021-09-08
- GameOS bump with collections/arcade button/gameinfo improvements

## [recalbox-integration] - 2021-08-18
- fix on axis issue in ConfigField using inputType now.
- fix issue: 13-after-new-installation-keyboard-in-menu-fr-in-real-en
- fix issue: 11-bug-system-logo-style-at-first-start-up
- fix missing merge on gameos
- fix warning for binding loop on Recommended gamelist in gameos
- fix second warning on popup anchor ignored and unused
- bump last version of gameos with showcaseview loading improvement
- remove wizard/stepbystep help for the moment for gamepadeditor
- fix font to use the good icon for directions

## [controllers-improvements] - 2021-08-06
- manage other xbox controller for icon display
- new controller gamepad api event
- fix warning for controller unplugged from GamepadEditor
- cleaning loading subscreen & improve theme visibility
- fix warning on popup anchor ignored and unused
- improve theme visibility during animations
- draft of dialogbox for new controller detected
- to add information in Gamepad Editor qml file
- dialog box to manage "continue" using any input
- add '<' and '>' characters to indicate horizontal list
- properties for new controller in gamepad editor
- use blue for pressed inputs (background and field)
- change Font to have '<' and '>' as one used in menu
- hold down A to edit any input now
- activate hold down to activate all inputs edition
- correct a warning due to bad assignment
- display red color immediately when hold down reach
- manage red color of recording for all inputs
- add help for directions and change some text
- add index for new controller in gamepad editor
- "dynamic help" displayed depending context

## [systemlist-romfsv2-integration] - 2021-08-04
- create base for new systems list (to keep ES with ROMFSV2)
- first version compatible with systemlist.xml
- systemlist to be search in share_init/.emulationstation also

## [system-parameterlist] - 2021-07-17
- first version using system command
- fix for management empty command output to avoid crash
- add public function to reload any ini file
- add runCommand and reloadParameters from API
- update log details for ParametersList

## [add-shaders-option-in-menu] - 2021-07-06
- add option to select prefered shaders
- fix mistake in advanced settings
- fix to manage better empty string as default/"none" value in parameters list
- fix header/title in menu using elide from right if title too long
- bump lang:
	- fix traduction for shaders
	- fix on mistake in advanced settings
	- fix on emulatorconf: base and fr lang
	- fix netplay trad
	- fix mistake in fr translation
	
## [controllers-improvements] - 2021-07-06
- first popup implementation:
	- to have title, message and delay as popup's parameter
	- tentative to manage dynamic height/number of line (cancelled for the moment)
	- first version of popup using resize of text (cancelled for the moment)
	- add icon support in ShowPopup
- add popup for disconnect controller in gamepad manager
- add icon for driving wheel in police
- add icon support in qml and gamepad manager

## [recalbox-integration] - 2021-06-30
- bump GameOS : last version without pdfjs
- bump GameOS: less warning and wait update from launchgame

## [retroachievements-management] - 2021-06-29
- robustness/controls index to avoid out of range
- add signals/slots to communicate/free with QML
- add try/catch during init/udpate to avoid crash
- using last GameOS-Pixl Theme (game-retroachievements-fix)

## [retroachievements-management] - 2021-06-28
- add api entry in Game
- add Meta data provider for retroachievements
- manage meta data simpler for retroachievements
- rcheevos v10.1.0 code integration
- implementation/optimization/cache for RA Metadata
- linking done for libzip
- process to manage arcade zip vs file zipped
- add init/update functions using network or cache
- remove backslash if in login/password
- add 3 additional get commands + fixes on logs
- clean cache on update + fix for ID selection
- add cdfs dependencies to calculate cd hash
- add raHash in Game data as temporary storage
- clean to remove logs of debug
- clean debug logs + fix for cd + hashes saving
- add new files in themes.qrc

## [logopng-optimisation] - 2021-06-27
- change splash logo to gif
- bump submodule

## [rework-menu] - 2021-06-27
- rework parameter menu
- fix double 'en' on language list

## [10-text-correction-in-netplay-spectator-(pegasus)] - 2021-06-23
- fix: replace viewer to netplay spectator
- fix bad traduction
- comment english language traduction and bump lang
- remove uneeded english trad

## [9-keyboard-qwerty-retroachievement-menu-and-netplay] - 2021-06-22
- fix language and keybord layout
- directly set layout keyboard
- use setxkbmap for set keyboard layout > ParameterList.cpp 
- fix layout en to gb for setxkbmap > ParametersList.cpp
- fix indent et remove test > Recalbox.cpp

## [recalbox-integration] - 2021-06-18
- auto save text field entry
- fix bad version for qtquick, qtquick layout and qt multimedia
- fix width an height for multivaluebox
- multi fix 

## [splash-layer-pegasus] - 2021-06-14
- integration splash screen startup pixL
- fix missing add pegasus logo in qrc (add new file in frontend.qrc / resize pixL logo)
- fix color bar
- fix default white bar
- re-enable loading information
- more big pegasus logo ;)

## [change-logo-style-in-system-view] - 2021-06-14
- disable color mask on logo systems

## [recalbox-integration] - 2021-06-10
- GameOs:
	- bump all qt5 module on lastest version
	- add logo sets systems on : white, black, color, steel, carbon
	- Disable color mask on systems logo 
	
- add missing logo in theme.qrc

## [recalbox-integration] - 2021-06-04
- add missing description
- add menu selection for ps3 driver
- rework sound slider
- cleaning Menu
- add fps option in menu
- bump submodule lang
- menu to add text entry
- fix missing qstr
- fix remove uneeded option and cleaning account main
- controller : add function to find by guid only from es_input.cfg
- controller : finally just recopy sdl2 conf to es_input if needed
- controller : recopy es_input conf in user conf if empty
- theme : change pegasus grid to game os as default submodule included
- fix gamesos theme build remove pdfjs folder


## [recalbox-integration] - 2021-05-24
- change lang module to use forked version
- use repo forked in pegasus.pro
- new en/fr language file for recalbox-integration menus
- lang module merge remote to use branch recalbox-integration
- fix mouse issue/display in menu (using also new parameter in settings menu)
- best management of up/down navigation in menu

## [recalbox-integration] - 2021-05-23
- creation of this changelog file

## [emulator-core-parameter-selection] - 2021-05-22
- change parameterlist to work for global and {system}.ratio
- to have list of system in the menu
- to have parameters by system for emulator/core
- take into account core/emulator from recalbox.conf

## [sound-menu-issue] - 2021-05-14
- fix to add additional ES mode not supported

## [performance-improvements] - 2021-05-06
- add hash and genreid accessible from theme
- add support of gamelist only to have quicker loading
- add timings info + 'Stats' keyword for filtering

## [recalbox-integration] - 2021-04-22
- fix on audiomode : correct issue of default value empty when parameter doesn't exist in recalbox.conf

## [sound-management-integration] - 2021-04-20
- add way to select fonts in multivalueoption qml file
- to add volume using slider in menu 
- management of volume and mute from parameterslist/recalbox

## [add-storage-device] - 2021-04-20
- add recalbox system and storage device
- add list and menu storage

## [sound-management-integration] - 2021-04-19
- fix to improve instance creation for board/audiocontroller
- add internal value management
- with parameterlists using displayable and internal lists
- add font including private icons
- fix to keep Roboto-Regular font by default
- change logs places for .ini files to ahve its as info
- add support of recalbox-boot.cfg from recalbox api

## [sound-management-integration] - 2021-04-15
- cleaning to improve log/comments/adapt existing codes
- update utils files from last ES version
- sound by pulseaudio using hardware board/audiocontroller


## [metadata-improvements] - 2021-04-11
- add metatype to match with asset type
- add BuildDate, Buildversion, BuildName as Meta
- improve ES assets usage
- add path to use themes from share
- add and intiate QTWebEngine in pegasus
- add manual/pdf support as asset
- embbed disabling of sandbox for this module
- to add QML Keys simulation for game controller

## [recalbox-integration] - 2021-03-30
- fix: PathCheck.cpp replace by PathTools.cpp in utils.pri
- fix: add PathTools

## [ui-integration] - 2021-03-29
- rebase from master
- disable many menu and settings
- fix crash on menu 
- rework settings menu
- change menu acces
- connect menu option to recalbox
- rework many menu box
- add list of shaders
- sade mighty things
- improve  virtual  keyboard
- fix missing themecolor variable
- change keyeditor  to interfacemain

## [controllers-integration] - 2021-03-29
- to get and save guid, name and path in recalbox.conf
- update from Recabox ES 7.2 utils
- add Es2Input in Providers::Es2 to load conf from es_input.cfg
- update to add keys and Set/Get for Pegasus Pad
- activate/deactivate log using 'emulationstation.debuglogs'
- add management of es_input.cfg (find and add input)
- fix problem of second game launched
- to add management of exception (using try/catch) + debug
- add save/update features for es_input.cfg
- fix to move recalboxConf instance creation in backend
- manage SDL2 controllers configuration using es_input.cfg
- option NO_LEGACY_SDL=1 could be used for QT Creator usage
- cleaning recalbox conf parts
- to manage hotkey on commun button (as select) + sign for axis
- userscripts for start/shutdown/reboot
- fix: issue corrected with a button during setting of pad
- draft of popup feature, not yet activated
- fix: no sign to set for right and left sticks on gamepad
- fix: cleaning and best method to detect sticks to avoid to sign

## [api-for-recalbox] - 2021-02-24
- add recalbox api (first version)
- add SetIntParameter and GetIntParameter for recalbox.conf
- add parameters list feature (for ratio and kb)

## [Buildroot-integration] - 2021-02-16
- Branch creation from pegasus master (for regular rebase)
- fix to reboot and shutdown compatible for buildroot 
- add compatibility with es_systems.cfg of recalbox
- add tags to manage and command options to overload
- add logs function/type/display for debug
- add color for debug log
- remove code unused
- serialization for configgen python command
- change replace_variables function parameters
- add system, core and emulator as launch command parameters
- add common emulators in collections
- add shortname, emulator and core to game
- get system, emulator and core from game/collection
- manage escaped path to load roms
- add management of priority to select the default emulator and  core
- add classes to manage recalbox.conf and other dependencies
- fix to manage python command and tearing down from front-end

