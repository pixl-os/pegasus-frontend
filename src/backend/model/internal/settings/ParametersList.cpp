#include "ParametersList.h"
#include "Log.h"
#include "RecalboxConf.h"
#include "RecalboxBootConf.h"
#include "RecalboxConfOverride.h"
#include "Paths.h"
#include "utils/qmlvaluereader.h"

#include "audio/AudioController.h"
#include "storage/StorageDevices.h"

#include <QFile>
#include <QDataStream>

#include <QDir>
#include <QDirIterator>

#include <QProcess>
#include <QSettings>

#include <QMap>
#include <QString>
#include <QVariant>
#include <QFile>
#include <QDataStream>

#include <QFileInfo>
#include <QDateTime>

extern QMap<QString, QVariant> globalInMemorySettings; // Declare it as extern

enum class BinaryArch {
    Unknown,
    Elf32,
    Elf64,
    NotElf
};

namespace {

/******************************* section to initial variables used by GetParametersList in same name *************************************/
QStringList ListOfInternalValue;
QList<bool> ListOfCheckedValue;
QStringList ListOfPicture;

/*
list of global and system values (example using snes system)
global or  snes.ratio=4/3 -> RATIO
global or  snes.shaders=/recalbox/share_init/shaders/scanline.glslp -> SHADERS -> TO DO

parameters for system to get from collection emulators and cores
snes.core=snes9x_next
neogeo.emulator=fba2x
*/

QMap<QString, QVariant> globalInMemorySettings; // Define it once
// Your functions would then use globalInMemorySettings directly:
// save
void saveQStringListToGlobalMap(const QStringList& list, const QString& key) {
    globalInMemorySettings[key] = list;
  //Log::debug(LOGMSG("List saved to global QMap with key: %1").arg(key));
}

// load
QStringList loadQStringListFromGlobalMap(const QString& key) {
    QStringList list = globalInMemorySettings.value(key).toStringList();
    if (list.isEmpty() && !globalInMemorySettings.contains(key)) {
      //Log::debug(LOGMSG("List not found in global QMap for key: %1").arg(key));
    } else {
      //Log::debug(LOGMSG("List loaded from global QMap for key: %1").arg(key));
    }
    return list;
}

//rest now
void resetQStringListInGlobalMap(const QString& key) {
    if (globalInMemorySettings.contains(key)) {
        globalInMemorySettings[key] = QStringList();
        Log::debug(LOGMSG("List for key %1 has been cleared.").arg(key));
    }
}

BinaryArch checkBinaryArchitecture(const QString &filePath) {
    QFile file(filePath);

    if (!file.open(QIODevice::ReadOnly)) {
        return BinaryArch::Unknown;
    }

    // On lit les 5 premiers octets (4 pour le magic number + 1 pour la classe)
    QByteArray header = file.read(5);
    file.close();

    if (header.size() < 5) {
        return BinaryArch::Unknown;
    }

    // Vérification du Magic Number ELF : 0x7F 'E' 'L' 'F'
    if (!((header[0] == 0x7F) && (header[1] == 'E') && (header[2] == 'L') && (header[3] == 'F'))) {
        return BinaryArch::NotElf;
    }

    // Le 5ème octet (index 4) donne l'architecture
    unsigned char archByte = static_cast<unsigned char>(header[4]);

    if (archByte == 1) {
        return BinaryArch::Elf32;
    } else if (archByte == 2) {
        return BinaryArch::Elf64;
    }

    return BinaryArch::Unknown;
}

QString GetCommandOutput(const std::string& command)
{
    std::string output;
    char buffer[4096];
  //Log::debug(LOGMSG("GetCommandOutput command: '%1'").arg(QString::fromStdString(command)));
    FILE* pipe = popen(command.data(), "r");
    if (pipe != nullptr)
    {
        while (feof(pipe) == 0){
            if (fgets(buffer, sizeof(buffer), pipe) != nullptr){
                output.append(buffer);
              //Log::debug(LOGMSG("GetCommandOutput Output: '%1'").arg(QString::fromStdString(output)));
            }
        }
        pclose(pipe);
    }
    return QString::fromStdString(output);
}

QString GetCommandOutputQtBlocking(const QString& command, const QStringList& arguments, bool ReturnError = false, bool RemoveEOL = false)
{
    QProcess process;
    // For simple commands, you might just use command.
    // For commands with arguments, it's safer to use setProgram and setArguments.
    // Example: "ls -l /tmp" -> setProgram("ls"); setArguments({"-l", "/tmp"});
    // If your 'command' string already contains arguments like "ls -l",
    // then setProgram("sh") and setArguments({"-c", command}) is an option,
    // but parsing the command string into program and arguments is generally safer.

    // Let's assume for now your 'command' is a single string that can be executed by sh -c
    // If you always execute simple commands without spaces in the command itself
    // (e.g., "ls", "pwd"), then just setProgram(command) is fine.
    // If 'command' can contain arguments, it's better to parse it or use 'sh -c'.

    // A robust way to handle the 'command' string you're currently using:
    // This assumes your `command` string is a shell command that needs `sh -c`.
    process.setProgram(command);
    process.setArguments(arguments);

    // Alternatively, if 'command' is just the executable name and you want to pass arguments separately:
    //process.setProgram("/bin/ls");
    //process.setArguments({"-l", "/tmp"});
    //process.setProgram("/usr/wine/wine-tkg-wow64/bin/wineserver");
    //process.setArguments({"--version","2>&1"});

  //Log::debug(LOGMSG("Executing command: %1").arg(command)); // Using Qt's debug output
  //Log::debug(LOGMSG("Executing arguments: %1").arg(arguments.join(" "))); // Using Qt's debug output

    process.start();
    process.waitForFinished(-1); // Wait indefinitely for the process to finish

    QString output = QString::fromUtf8(process.readAllStandardOutput());
    QString errorOutput = QString::fromUtf8(process.readAllStandardError());


    if (process.exitStatus() == QProcess::NormalExit && process.exitCode() == 0) {
      //Log::debug(LOGMSG("Command output: %1").arg(output));
      //Log::debug(LOGMSG("Standard Error: %1").arg(errorOutput));
    } else {
        // Command failed or exited with an error
      //Log::debug(LOGMSG("Command failed with exit code: %1").arg(process.exitCode()));
      //Log::debug(LOGMSG("and exit status: %1").arg(process.exitStatus()));
      //Log::debug(LOGMSG("Standard Error: %1").arg(errorOutput));
        // You might choose to return errorOutput or an empty string,
        // or throw an exception depending on your error handling strategy.
    }
    QString outputReturn = "";
    if(ReturnError) outputReturn = errorOutput;
    else outputReturn = output;
    if(RemoveEOL){
        outputReturn = outputReturn.replace("\n","");
        outputReturn = outputReturn.replace("\r","");
    }
    return outputReturn;
}

QStringList GetParametersListFromSystem(QString Parameter, QString SysCommand, QStringList SysOptions = {})
{
    QStringList ListOfValue;

    //clean global internal values if needed
    ListOfInternalValue.clear();
    ListOfPicture.clear();

    //replace from '%1' to '%i' parameters from SysCommand by SysOptions
    if (!SysOptions.empty())
    {
        for(int i = 0; i < SysOptions.count(); i++)
        {
            SysCommand.replace("%"+QString::number(i+1), SysOptions.at(i));
        }
    }

    //launch command using Qprocess to get output
    //Log::debug(LOGMSG("%2 SysCommand.toUtf8().constData(): '%1'").arg(SysCommand.toUtf8().constData(),Parameter));
    QString stdout = GetCommandOutput(SysCommand.toUtf8().constData());
    //Log::debug(LOGMSG("%2 GetCommandOutput(SysCommand.toUtf8().constData()): '%1'").arg(stdout,Parameter));

    //get list of value from stdout
    if (stdout.isEmpty())
    {
        ListOfValue.clear();
    }
    //search delimitor using semi-column
    else if (stdout.count(";") >= 1)
    {
        ListOfValue = stdout.split(";");
    }
    else // or search end of line
    {
        ListOfValue = stdout.split("\n");
    }
    //remove empty ones for cleaning
    ListOfValue.removeAll(QString(""));

  //Log::debug(LOGMSG("The list of value for '%1' is '%2'.").arg(Parameter,ListOfValue.join(",")));

    //to avoid crash when there is no value return by command/script
    if(ListOfValue.isEmpty())
    {
        ListOfValue.append(QObject::tr("no value"));
        ListOfInternalValue.append(""); //to empty parameter
        ListOfPicture.append(""); //to empty parameter
    }

    return ListOfValue;
}

QStringList GetParametersList(QString Parameter)
{
    //Log::debug(LOGMSG("QStringList GetParametersList(%1)").arg(Parameter));

    QStringList ListOfValue;

    //clean global internal values if needed
    ListOfInternalValue.clear();
    ListOfPicture.clear();

    //! Storage devices
    StorageDevices mStorageDevices;

    //to reset parameterlist cache if exists
    if (Parameter.endsWith(".resetcache", Qt::CaseInsensitive) == true){
        Parameter = Parameter.replace(".resetcache", "");
        Log::debug(LOGMSG("Parameter(%1)").arg(Parameter));
        QString lastPart = Parameter.section('.', -1, -1);
        Log::debug(LOGMSG("lastPart(%1)").arg(lastPart));
        resetQStringListInGlobalMap("ListOfInternalValue."+ lastPart);
        resetQStringListInGlobalMap("ListOfValue."+ lastPart);
        resetQStringListInGlobalMap("ListOfPicture."+ lastPart);
    }

    if (Parameter.endsWith(".ratio", Qt::CaseInsensitive) == true) // compatible for 'global.ratio' and '{system].ratio' (example: 'snes.ratio')
    {
        ListOfValue << QObject::tr("none") << QObject::tr("auto") << QObject::tr("square pixel") << QObject::tr("config")
                    << QObject::tr("custom") << QObject::tr("core provided")<< "4/3" << "16/9" << "16/10" << "16/15" << "21/9"
                    << "1/1" << "2/1" << "3/2" << "3/4" << "4/1" << "9/16" << "5/4" << "6/5" << "7/9" << "8/3" << "8/7" << "19/12"
                    << "19/14" << "30/17" << "32/9";
        /*## Set ratio for all emulators (auto,4/3,16/9,16/10,custom) - default value: auto / index 0
        global.ratio=auto */
        ListOfInternalValue << "none" << "auto" << "squarepixel" << "config"
                            << "custom" << "coreprovided" << "4/3" << "16/9" << "16/10" << "16/15" << "21/9"
                            << "1/1" << "2/1" << "3/2" << "3/4" << "4/1" << "9/16" << "5/4" << "6/5" << "7/9" << "8/3" << "8/7" << "19/12"
                            << "19/14" << "30/17" << "32/9";
    }
    else if (Parameter == "system.language")
    {
        /* pegasus language format :
        ar ,bs, de, en-GB, en, es, fr, hu, ko, nl, pt-BR, ru, zh, zh-TW */
        ListOfValue << "ar" << "bs" << "de" << "en-GB" << "en" << "es" << "fr"
                    << "hu" << "ko" << "nl" << "pt-BR" << "ru" << "zh" << "zh-TW";
        /*recalbox language format :
        ## Set the language of the system (fr_FR,en_US,en_GB,de_DE,pt_BR,es_ES,it_IT,eu_ES,tr_TR,zh_CN)
        system.language=en_US */
        ListOfInternalValue << "en_US" << "en_US" << "de_DE" << "en_GB" << "en_US" << "es_ES" << "fr_FR"
                            << "en_US" << "en_US" << "en_US" << "pt_BR" << "en_US" << "zh_CN" << "en_US";
    }
    else if (Parameter == "system.kblayout")
    {
        /* ## set the keyboard layout (fr,en,de,us,es)
        system.kblayout=us */
        ListOfValue << "us" << "fr" << "gb" << "de" << "es";
    }
    else if  (Parameter.endsWith(".screen.rotation", Qt::CaseInsensitive) == true)
    {
        /* for rotation xrandr output :
          --rotate normal,inverted,left,right */
        ListOfValue << QObject::tr("normal") << QObject::tr("inverted") << QObject::tr("left") << QObject::tr("right");
        ListOfInternalValue << "normal" << "inverted" << "left" << "right";
    }
    else if (Parameter == "system.video.screens.mode")
    {
        /* parameter List for mode :
        switch: when we plug a screen we switch to secondary one if connected
        clone: we replicate image between primary and secondary screen
        extended: when we ahve 2 screens, we extend to secondary one
        */
        ListOfValue << QObject::tr("switch") << QObject::tr("clone") << QObject::tr("extended");
        ListOfInternalValue << "switch" << "clone" << "extended";
    }
    else if (Parameter == "system.video.screens.virtual")
    {
        //need to list all existing outputs and store it in list of check boxes
        // command to get all lines with "connected" and "disconnected" + remove "primary" screen
        QString SysCommand = "grep -v 'primary' /tmp/xrandr.tmp | grep -q 'VIRTUAL' && grep 'VIRTUAL' /tmp/xrandr.tmp | grep 'connected' | awk '{print $1}' || grep -v 'primary' /tmp/xrandr.tmp | grep 'connected' | awk '{print $1}'";

        ListOfValue = GetParametersListFromSystem(Parameter, SysCommand);
    }
    else if (Parameter == "system.secondary.screen.position")
    {
        /* parameter List for xrandr option :
        for postion xrandr output :
          --left-of <output>
          --right-of <output>
          --above <output>
          --below <output>
    Only set for Marquee screen */
        ListOfValue << QObject::tr("above") << QObject::tr("below") << QObject::tr("left") << QObject::tr("right");
        ListOfInternalValue << "above" << "below" << "left" << "right";
    }
    else if (Parameter == "system.splash.select")
    {
        ListOfValue << QObject::tr("pixl videos") << QObject::tr("all videos") << QObject::tr("custom videos only");
        ListOfInternalValue << "recalbox" << "all" << "custom";
    }
    else if (Parameter.endsWith(".shaderset", Qt::CaseInsensitive) == true)
    {
        /*
        ## Shader set
        ## Automatically select shaders for all systems
        ## (none, retro, scanlines)
        global.shaderset=none
        */
        ListOfValue << QObject::tr("none") << QObject::tr("retro") << QObject::tr("scanlines") << QObject::tr("mega bezel (under overlay)") << QObject::tr("mega bezel (above overlay)");
        ListOfInternalValue << "none" << "retro" << "scanlines" << "megabezel_under_overlay" << "megabezel_above_overlay";
        QString previews_directory = "shaderset-previews";
        for (const QString &name : ListOfInternalValue) {
            ListOfPicture.append("file:///recalbox/share/shaders/" + previews_directory + "/" + name + ".png");
        }
    }
    //to manage/select SHADERS directory (keep here to avoid to be disturb with "{system/rom}.shaders" pa
    else if (Parameter == "directory.shaders")
    {
        //shadersDirs
        ListOfInternalValue = paths::shadersDirs(true);
        ListOfValue = mStorageDevices.GetDevicesFromDirectories(ListOfInternalValue);

    }
    else if (Parameter.endsWith(".shaders", Qt::CaseInsensitive) == true)
    {
        // load data from QSettings as cache (tip to speed up in menu browsing)
        ListOfInternalValue = loadQStringListFromGlobalMap("ListOfInternalValue.shaders");
        ListOfValue = loadQStringListFromGlobalMap("ListOfValue.shaders");
        ListOfPicture = loadQStringListFromGlobalMap("ListOfPicture.shaders");
        if(!ListOfValue.empty()) return ListOfValue; //to exit if cache exsits

        /*
        ## Set gpslp shader for all emulators (prefer shadersets above). Absolute path (string)
        global.shaders=/recalbox/share/shaders/myShaders.glslp
        select only compatible extension shaders in menu opengl(glslp) / vulkan(slangp)*/
        QString shadersext;
        QString filterext;
        QString previews_directory;
        // check vulkan option in recalbox.conf
        if (RecalboxConf::Instance().AsBool("system.video.driver.vulkan", false) == true)
        {
            shadersext = "*.slangp";
            filterext = ".slangp";
            previews_directory = "shader-previews-vulkan";
        }
        else
        {
            shadersext = "*.glslp";
            filterext = ".glslp";
            previews_directory = "shader-previews-opengl";
        }

        // add none in list for disabled option if needed
        ListOfValue << QObject::tr("none");
        QString empty = "";
        ListOfInternalValue << empty;
        ListOfPicture << "file:///recalbox/share/shaders/" + previews_directory + "/none.png";

        // read root directory and first-level subdirectories
        QDir shadersDir("/recalbox/share/shaders/");
        shadersDir.setFilter(QDir::Dirs | QDir::Files | QDir::NoDotAndDotDot); // Include both dirs and files
        shadersDir.setSorting(QDir::Name);
        QStringList entries = shadersDir.entryList(); // Get both files and dirs

        QMap<QString, QStringList> dirFilesMap; // Map to store files per directory

        // First, handle files in the root directory
        QStringList rootFiles = shadersDir.entryList(QStringList(shadersext), QDir::Files);
        for (const QString &file : rootFiles) {
            //Log::debug(LOGMSG("File found in root : '%1'").arg(file));
            // set absolute path and extension for recalbox.conf
            ListOfInternalValue.append("/recalbox/share/shaders/" + file);
            // remove file extension on menu
            QString subfile = file;
            ListOfValue.append(subfile.replace(filterext, ""));
            QString picturefile = "/recalbox/share/shaders/" + file;
            ListOfPicture.append("file://" + picturefile.replace("/shaders/","/shaders/" + previews_directory + "/").replace(filterext, ".png"));
        }

        // Then, process subdirectories
        for (const QString &entryName : entries) {
            QString entryPath = shadersDir.absoluteFilePath(entryName);
            if (QFileInfo(entryPath).isDir()) {
                // It's a directory
                QString dir = entryPath;
                QString relativedir = entryName;
                //Log::debug(LOGMSG("Subdir : '%1'").arg(dir));

                QDir shadersSubDir(dir);
                shadersSubDir.setSorting(QDir::Name);
                QStringList subfiles = shadersSubDir.entryList(QStringList(shadersext), QDir::Filter::Files, QDir::SortFlag::Name);

                dirFilesMap[dir] = subfiles; // Store files for each directory
            }
        }

        // Sort by directory and populate the lists
        QList<QString> sortedDirs = dirFilesMap.keys();
        std::sort(sortedDirs.begin(), sortedDirs.end());

        for (const QString &dir : sortedDirs) {
            QStringList subfiles = dirFilesMap[dir];
            for (int i = 0; i < subfiles.count(); i++) {
                QString subfile = subfiles.at(i);
                //Log::debug(LOGMSG("File found in Subdir : '%1'").arg(subfile));
                // set absolute path and extension for recalbox.conf
                ListOfInternalValue.append(dir + '/' + subfile);
                // include directory in ListOfValue, and remove extension
                ListOfValue.append(QDir(dir).dirName() + "/" + subfile.replace(filterext,""));
                QString picturefile = dir + '/' + subfiles.at(i);
                ListOfPicture.append("file://" + picturefile.replace("/shaders/","/shaders/" + previews_directory + "/").replace(filterext, ".png"));
            }
        }

        saveQStringListToGlobalMap(ListOfInternalValue,"ListOfInternalValue.shaders");
        saveQStringListToGlobalMap(ListOfValue,"ListOfValue.shaders");
        saveQStringListToGlobalMap(ListOfPicture,"ListOfPicture.shaders");
        return ListOfValue;

    }
    else if((Parameter == "system.menu.color") || (Parameter == "system.text.color") || (Parameter == "system.selected.color"))
    {
        // Keep display labels in exact 1:1 order with internal hex color values.
        ListOfValue << QObject::tr("Original") << QObject::tr("From Theme")
                    << QObject::tr("White") << QObject::tr("Black") << QObject::tr("Gold")
                    << QObject::tr("Cyan") << QObject::tr("Coral") << QObject::tr("Light Green") << QObject::tr("Light Blue")
                    << QObject::tr("Lavender") << QObject::tr("Orange") << QObject::tr("Yellow") << QObject::tr("Dark Pink")
                    << QObject::tr("Light Pink") << QObject::tr("Light Red") << QObject::tr("Green") << QObject::tr("Blue")
                    << QObject::tr("Red") << QObject::tr("Magenta") << QObject::tr("Purple") << QObject::tr("Turquoise")
                    << QObject::tr("Lime") << QObject::tr("Dark Green") << QObject::tr("Dark Blue") << QObject::tr("Dark Red")
                    << QObject::tr("Steel") << QObject::tr("Stone") << QObject::tr("Dark Brown") << QObject::tr("Light Brown")
                    << QObject::tr("Gray") << QObject::tr("Dark Gray") << QObject::tr("Light Gray") << QObject::tr("Silver");

        ListOfInternalValue << "Original" << "From Theme"
                            << "#FFFFFF" << "#000000" << "#FFD700"
                            << "#00FFFF" << "#FF7F50" << "#90EE90" << "#ADD8E6"
                            << "#E6E6FA" << "#FFA500" << "#FFFF00" << "#FF69B4"
                            << "#FFB6C1" << "#FF7F7F" << "#008000" << "#0000FF"
                            << "#FF0000" << "#FF00FF" << "#800080" << "#40E0D0"
                            << "#00FF00" << "#006400" << "#00008B" << "#8B0000"
                            << "#4682B4" << "#8B8589" << "#5C4033" << "#C4A484"
                            << "#808080" << "#404040" << "#D3D3D3" << "#C0C0C0";
    }
    //******************************************** For Proton *************************************************
    else if (Parameter.endsWith(".protonbottle", Qt::CaseInsensitive) == true)
    {
        // load data from QSettings as cache (tip to speed up in menu browsing)
        //ListOfInternalValue = loadQStringListFromGlobalMap("ListOfInternalValue.protonbottle");
        //ListOfValue = loadQStringListFromGlobalMap("ListOfValue.protonbottle");

        //Log::debug(LOGMSG("ListOfValue.empty: %1").arg(ListOfValue.empty()));

        if(ListOfValue.empty()){
            //read subdirectories in /recalbox/ to take all wine bottles
            QString targetPath = "/recalbox/";
            QStringList nameFilters;
            nameFilters << ".*_ge-proton*" << ".*_umu-proton*"; // The wildcard '*' will match any characters after ".*-proton*"
            // Changed flag: removed QDirIterator::Subdirectories
            QDirIterator it(targetPath, nameFilters, QDir::Dirs | QDir::NoDotAndDotDot | QDir::Hidden);
            while (it.hasNext()) {
                QString dir = it.next();
                QString dirName = it.fileName();
                //Log::debug(LOGMSG("dirName: %1").arg(dirName));
                // Condition d'exclusion : on ignore si le nom finit par "_dlls"
                if (dirName.endsWith("_dlls")) {
                    continue; // On passe au suivant sans rien faire
                }
                //it should contain /bottle.done directory if it is a valid wine bottle installed in pixL
                QString relativedir = dir + "/bottle.done";
                //Log::debug(LOGMSG("relativedir: %1").arg(relativedir));
                if (QFile::exists(relativedir)){
                    //Log::debug(LOGMSG("ListOfInternalValue.append(%1)").arg(dir));
                    ListOfInternalValue.append(dir);
                    // Attempt to get the creation date (birth time)
                    QFileInfo dirInfo(dir);
                    QDateTime creationTime = dirInfo.birthTime();
                    // Fallback: Some file systems (like older Linux ext3) don't store birthTime.
                    // If birthTime is invalid, we usually check the last metadata change.
                    if (!creationTime.isValid()) {
                        creationTime = dirInfo.metadataChangeTime();
                    }
                    ListOfValue.append(dir.replace("/recalbox/.","")
                                           .replace("/","").split("__")[0]
                                       + " (" + creationTime.toString("yyyy-MM-dd hh:mm") + ")"); //put a date/time for distinguish
                }
            }
            //saveQStringListToGlobalMap(ListOfInternalValue,"ListOfInternalValue.protonbottle");
            //saveQStringListToGlobalMap(ListOfValue,"ListOfValue.protonbottle");
        }

        //the "base" prefix is common to all emulators now (because we have also layers by emulator ;-)
        QString emulator = Parameter.section('.', 0, 0);
        //but we could decide now to have also an other "base" of wine bottle by emulator (to manage more cases also ;)
        QString patternForEmulatorBottle = emulator + "." + emulator + ".";
        if(! Parameter.contains(patternForEmulatorBottle)){
            emulator = "all";
        }

        // Filter orginal list
        ListOfInternalValue = ListOfInternalValue.filter("." + emulator +  "_", Qt::CaseInsensitive);
        ListOfValue = ListOfValue.filter(emulator +  "_", Qt::CaseInsensitive);
        //depreacated (remove emulator for the moment to reduce size of display)
        //ListOfValue.replaceInStrings(emulator +  "_", "(" + emulator + ") ");
        ListOfValue.replaceInStrings(emulator +  "_", "");

        // add auto in list to let default value from configgen if needed
        // test command: df -kP /recalbox | awk 'NR==2 {printf "(free space: %.0fGo)", $4/1024/1024}'
        QString freeSpaceCommand = "df -kP /recalbox | awk 'NR==2 {printf \"%.0fGo\", $4/1024/1024}'";
        QString freeSpaceInfo = GetCommandOutput(freeSpaceCommand.toUtf8().constData());
        //to put it at the beginning in all cases
        ListOfValue.prepend(QObject::tr("New bottle") + " (" + QObject::tr("free space") + ": " + freeSpaceInfo + ")");
        QString empty = "";
        ListOfInternalValue.prepend(empty);

        //Log::debug(LOGMSG("ListOfValue: %1").arg(ListOfValue.join(" | ")));
        //Log::debug(LOGMSG("ListOfInternalValue: %1").arg(ListOfInternalValue.join(" | ")));

        return ListOfValue;
    }
    else if (Parameter.endsWith(".proton", Qt::CaseInsensitive) == true)
    {
        // load data from QSettings as cache (tip to speed up in menu browsing)
        ListOfInternalValue = loadQStringListFromGlobalMap("ListOfInternalValue.proton");
        ListOfValue = loadQStringListFromGlobalMap("ListOfValue.proton");
        if(!ListOfValue.empty()) return ListOfValue; //to exit if cache exsits

        // add auto in list to let default value from configgen  if needed
        ListOfValue << QObject::tr("auto");
        QString empty = "";
        ListOfInternalValue << empty;
        //read subdirectories in /usr/proton
        QString targetPath = "/usr/proton/";
        QStringList nameFilters;
        nameFilters << "ge-proton*" << "umu-proton*"; // The wildcard '*' will match any characters after "*proton*"
        // Changed flag: removed QDirIterator::Subdirectories
        QDirIterator it(targetPath, nameFilters, QDir::Dirs | QDir::NoDotAndDotDot);
        while (it.hasNext()) {
            QString dir = it.next();
            //it should contain proton file if it is a valid proton installed in pixL
            QString fullpath = dir + "/proton";
            QString protonname = "";
            //Log::debug(LOGMSG("File to find in Subdir : '%1'").arg(fullpath));
            //check if file proton exists to detect a valid proton directory
            if (QFile::exists(fullpath)) {
                // use name of directory from /usr/win for recalbox.conf
                ListOfInternalValue.append(fullpath);
                protonname = fullpath.replace("/usr/proton/","");
                protonname = protonname.replace("/proton","");
                //depreacated / stop to add version in deplayed name now
                /*//check if wineserver exists to get version (using wineserver --version command)
                QString wineversion = "";
                QString Command = dir + "/files/bin/wineserver";
                QStringList Arguments = {"--version"};
                if (QFile::exists(Command)){
                    wineversion = GetCommandOutputQtBlocking(Command, Arguments, true, true);
                    //to keep version as "wine 9.22", "wine-statging 8.0", etc...
                    wineversion = wineversion.toLower().trimmed();
                }
                // remove file extension on menu
                ListOfValue.append(protonname + " (" + wineversion + ")");*/
                ListOfValue.append(protonname);
            }
        }
        saveQStringListToGlobalMap(ListOfInternalValue,"ListOfInternalValue.proton");
        saveQStringListToGlobalMap(ListOfValue,"ListOfValue.proton");
        return ListOfValue;
    }
    //******************************************** For Wine ***************************************************
    else if (Parameter.endsWith(".winebottle", Qt::CaseInsensitive) == true)
    {
        // load data from QSettings as cache (tip to speed up in menu browsing)
        //ListOfInternalValue = loadQStringListFromGlobalMap("ListOfInternalValue.winebottle");
        //ListOfValue = loadQStringListFromGlobalMap("ListOfValue.winebottle");

        //Log::debug(LOGMSG("ListOfValue.empty: %1").arg(ListOfValue.empty()));

        if(ListOfValue.empty()){
            //read subdirectories in /recalbox/ to take all wine bottles
            QString targetPath = "/recalbox/";
            QStringList nameFilters;
            nameFilters << ".*_wine-*" << ".*_lutris-*" ; // The wildcard '*' will match any characters after ".*_wine-*"
            // Changed flag: removed QDirIterator::Subdirectories
            QDirIterator it(targetPath, nameFilters, QDir::Dirs | QDir::NoDotAndDotDot | QDir::Hidden);
            while (it.hasNext()) {
                QString dir = it.next();
                QString dirName = it.fileName();
                //Log::debug(LOGMSG("dirName: %1").arg(dirName));
                // Condition d'exclusion : on ignore si le nom finit par "_dlls"
                if (dirName.endsWith("_dlls")) {
                    continue; // On passe au suivant sans rien faire
                }
                //it should contain /bottle.done directory if it is a valid wine bottle installed in pixL
                QString relativedir = dir + "/bottle.done";
                //Log::debug(LOGMSG("relativedir: %1").arg(relativedir));
                if (QFile::exists(relativedir)){
                    //Log::debug(LOGMSG("ListOfInternalValue.append(%1)").arg(dir));
                    ListOfInternalValue.append(dir);
                    // Attempt to get the creation date (birth time)
                    QFileInfo dirInfo(dir);
                    QDateTime creationTime = dirInfo.birthTime();
                    // Fallback: Some file systems (like older Linux ext3) don't store birthTime.
                    // If birthTime is invalid, we usually check the last metadata change.
                    if (!creationTime.isValid()) {
                        creationTime = dirInfo.metadataChangeTime();
                    }
                    ListOfValue.append(dir.replace("/recalbox/.","")
                                           .replace("/","").split("__")[0]
                                           + " (" + creationTime.toString("yyyy-MM-dd hh:mm") + ")"); //put a date/time for distinguish
                                           //to remove details already in info
                                           //.replace("__","/")
                                           //.replace("/wine32"," wine32")
                                           //.replace("/wine64"," wine64")
                                           //.replace("/wine"," wine"));
                }
            }
            //saveQStringListToGlobalMap(ListOfInternalValue,"ListOfInternalValue.winebottle");
            //saveQStringListToGlobalMap(ListOfValue,"ListOfValue.winebottle");
        }

        //the "base" prefix is common to all emulators now (because we have also layers by emulator ;-)
        QString emulator = Parameter.section('.', 0, 0);
        //but we could decide now to have also an other "base" of wine bottle by emulator (to manage more cases also ;)
        QString patternForEmulatorBottle = emulator + "." + emulator + ".";
        if(! Parameter.contains(patternForEmulatorBottle)){
            emulator = "all";
        }

        // Filter orginal list
        ListOfInternalValue = ListOfInternalValue.filter("." + emulator +  "_", Qt::CaseInsensitive);
        ListOfValue = ListOfValue.filter(emulator +  "_", Qt::CaseInsensitive);
        //remove "emulator" to reduce size of display)
        ListOfValue.replaceInStrings(emulator +  "_", "");

        // add auto in list to let default value from configgen if needed
        // test command: df -kP /recalbox | awk 'NR==2 {printf "(free space: %.0fGo)", $4/1024/1024}'
        QString freeSpaceCommand = "df -kP /recalbox | awk 'NR==2 {printf \"%.0fGo\", $4/1024/1024}'";
        QString freeSpaceInfo = GetCommandOutput(freeSpaceCommand.toUtf8().constData());
        //to put it at the beginning in all cases
        ListOfValue.prepend(QObject::tr("New bottle") + " (" + QObject::tr("free space") + ": " + freeSpaceInfo + ")");
        QString empty = "";
        ListOfInternalValue.prepend(empty);

        //Log::debug(LOGMSG("ListOfValue: %1").arg(ListOfValue.join(" | ")));
        //Log::debug(LOGMSG("ListOfInternalValue: %1").arg(ListOfInternalValue.join(" | ")));

        return ListOfValue;
    }
    else if (Parameter.endsWith(".wine", Qt::CaseInsensitive) == true)
    {
        // load data from QSettings as cache (tip to speed up in menu browsing)
        ListOfInternalValue = loadQStringListFromGlobalMap("ListOfInternalValue.wine");
        ListOfValue = loadQStringListFromGlobalMap("ListOfValue.wine");
        if(!ListOfValue.empty()) return ListOfValue; //to exit if cache exsits

        // add auto in list to let default value from configgen  if needed
        ListOfValue << QObject::tr("auto");
        QString empty = "";
        ListOfInternalValue << empty;
        //read subdirectories in /usr/wine
        QString targetPath = "/usr/wine/";
        QStringList nameFilters;
        nameFilters << "wine-*" << "lutris-*"; // The wildcard '*' will match any characters after "wine-"
        // Changed flag: removed QDirIterator::Subdirectories
        QDirIterator it(
            targetPath,
            nameFilters,
            QDir::Dirs | QDir::NoDotAndDotDot | QDir::NoSymLinks
            );
        while (it.hasNext()) {
            QString dir = it.next();
            QFileInfo info(dir);

            // Double check depending of file system to ignore symlinks
            if (info.isSymLink()) {
                continue;
            }

            //it should contain /bin directory if it is a valid wine installed in pixL
            QString relativedir = dir + "/bin";
            //Log::debug(LOGMSG("Directory found in Subdir : '%1'").arg(relativedir));
            QString fulldir;
            QString winename;

            //check if wine exists to get archi (checking binary now)
            bool wineIs32Bit = false;
            if (QFile::exists(relativedir + "/wine")){
                fulldir = relativedir + "/wine";
                BinaryArch arch = checkBinaryArchitecture(fulldir);
                if (arch == BinaryArch::Elf64) {
                    wineIs32Bit = false;
                } else if (arch == BinaryArch::Elf32) {
                    wineIs32Bit = true;
                }
                winename = relativedir;
                winename = winename.replace("/usr/wine/","");
                winename = winename.replace("/bin","");
                // use name of directory from /usr/win for recalbox.conf
                ListOfInternalValue.append(fulldir);
                if(wineIs32Bit) ListOfValue.append(winename + " (32 bit)");
                else ListOfValue.append(winename + " (64 bit)");
            }
            if (QFile::exists(relativedir + "/wine32")){
                fulldir = relativedir + "/wine32";
                winename = relativedir;
                winename = winename.replace("/usr/wine/","");
                winename = winename.replace("/bin","");
                // use name of directory from /usr/win for recalbox.conf
                ListOfInternalValue.append(fulldir);
                // remove file extension on menu
                ListOfValue.append(winename + " (32 bit)");
            }
            if (wineIs32Bit && QFile::exists(relativedir + "/wine64")){
                fulldir = relativedir + "/wine64";
                winename = relativedir;
                winename = winename.replace("/usr/wine/","");
                winename = winename.replace("/bin","");
                // use name of directory from /usr/win for recalbox.conf
                ListOfInternalValue.append(fulldir);
                // remove file extension on menu
                ListOfValue.append(winename + " (64 bit)");
            }
        }

        //read also now subdirectories in /usr/proton to list wine available also from proton directory
        targetPath = "/usr/proton/";
        nameFilters.clear();
        nameFilters << "ge-proton*" << "umu-proton*"; // The wildcard '*' will match any characters after "*proton*"
        // Changed flag: removed QDirIterator::Subdirectories
        QDirIterator it2(targetPath, nameFilters, QDir::Dirs | QDir::NoDotAndDotDot);
        while (it2.hasNext()) {
            QString dir = it2.next();
            //it should contain /files/bin directory if it is a valid proton wine installed in pixL
            QString relativedir = dir + "/files/bin";
            QString relativedir2 = dir + "/files/bin-wow64";
            //Log::debug(LOGMSG("Directory found in Subdir : '%1'").arg(relativedir));
            QString fulldir;
            QString winename;

            //check if wine exists to get archi (checking binary now)
            bool wineIs32Bit = false;

            //For /bin
            if (QFile::exists(relativedir + "/wine")){
                fulldir = relativedir + "/wine";
                BinaryArch arch = checkBinaryArchitecture(fulldir);
                if (arch == BinaryArch::Elf64) {
                    wineIs32Bit = false;
                } else if (arch == BinaryArch::Elf32) {
                    wineIs32Bit = true;
                }
                winename = relativedir;
                winename = winename.replace("/usr/proton/","");
                winename = winename.replace("/files/bin","");
                // use name of directory from /usr/proton for recalbox.conf (symlink will be created at selection  or at launch)
                ListOfInternalValue.append(fulldir);
                if(wineIs32Bit) ListOfValue.append("wine-" + winename + " (32 bit)");
                else ListOfValue.append("wine-" + winename + " (64 bit)");
            }
            if (QFile::exists(relativedir + "/wine32")){
                fulldir = relativedir + "/wine32";
                winename = relativedir;
                winename = winename.replace("/usr/proton/","");
                winename = winename.replace("/files/bin","");
                // use name of directory from /usr/proton for recalbox.conf (symlink will be created at selection  or at launch)
                ListOfInternalValue.append(fulldir);
                // remove file extension on menu
                ListOfValue.append("wine-" + winename + " (32 bit)");
            }
            if (wineIs32Bit && QFile::exists(relativedir + "/wine64")){
                fulldir = relativedir + "/wine64";
                winename = relativedir;
                winename = winename.replace("/usr/proton/","");
                winename = winename.replace("/files/bin","");
                // use name of directory from /usr/proton for recalbox.conf (symlink will be created at selection or at launch)
                ListOfInternalValue.append(fulldir);
                // remove file extension on menu
                ListOfValue.append("wine-" + winename + " (64 bit)");
            }

            //for /bin-wow64 cases as in GE proton 10
            if (QFile::exists(relativedir2 + "/wine")){
                fulldir = relativedir2 + "/wine";
                BinaryArch arch = checkBinaryArchitecture(fulldir);
                if (arch == BinaryArch::Elf64) {
                    wineIs32Bit = false;
                } else if (arch == BinaryArch::Elf32) {
                    wineIs32Bit = true;
                }
                winename = relativedir2;
                winename = winename.replace("/usr/proton/","");
                winename = winename.replace("/files/bin-wow64","-wow64");
                // use name of directory from /usr/proton for recalbox.conf (symlink will be created at selection  or at launch)
                ListOfInternalValue.append(fulldir);
                if(wineIs32Bit) ListOfValue.append("wine-" + winename + " (WOW 32 bit)"); // it will be strange to ahve that ;-)
                else ListOfValue.append("wine-" + winename + " (WOW 64 bit)");
            }
        }

        saveQStringListToGlobalMap(ListOfInternalValue,"ListOfInternalValue.wine");
        saveQStringListToGlobalMap(ListOfValue,"ListOfValue.wine");
        return ListOfValue;
    }
    else if (Parameter.endsWith(".dxvk", Qt::CaseInsensitive) == true)
    {
        // load data from QSettings as cache (tip to speed up in menu browsing)
        ListOfInternalValue = loadQStringListFromGlobalMap("ListOfInternalValue.dxvk");
        ListOfValue = loadQStringListFromGlobalMap("ListOfValue.dxvk");
        if(!ListOfValue.empty()) return ListOfValue; //to exit if cache exsits

        // add auto in list to let default value from configgen  if needed
        ListOfValue << QObject::tr("auto");
        QString empty = "";
        ListOfInternalValue << empty;
        //read subdirectories in /usr/wine
        QString targetPath = "/usr/wine/";
        QStringList nameFilters;
        nameFilters << "dxvk-*"; // The wildcard '*' will match any characters after "dxvk-"
        // Changed flag: removed QDirIterator::Subdirectories
        QDirIterator it(targetPath, nameFilters, QDir::Dirs | QDir::NoDotAndDotDot);
        while (it.hasNext()) {
            QString dir = it.next();
            // Check if the folder name contains "nvapi"
            if (dir.contains("nvapi", Qt::CaseInsensitive)) {
                continue; // Skip this directory
            }
            //it should contain /bin directory if it is a valid wine installed in pixL
            QString relativedir32 = dir + "/x32";
            QString relativedir64 = dir + "/x64";
            if (QFile::exists(relativedir32) && QFile::exists(relativedir64)){
                // use name of directory from /usr/wine for recalbox.conf
                ListOfInternalValue.append(dir);
                // remove file extension on menu
                ListOfValue.append(dir.replace("/usr/wine/","") + " (32/64 bit)");
            }
        }

        saveQStringListToGlobalMap(ListOfInternalValue,"ListOfInternalValue.dxvk");
        saveQStringListToGlobalMap(ListOfValue,"ListOfValue.dxvk");
        return ListOfValue;
    }
    else if (Parameter.endsWith(".dxvknvapi", Qt::CaseInsensitive) == true)
    {
        // load data from QSettings as cache (tip to speed up in menu browsing)
        ListOfInternalValue = loadQStringListFromGlobalMap("ListOfInternalValue.dxvknvapi");
        ListOfValue = loadQStringListFromGlobalMap("ListOfValue.dxvknvapi");
        if(!ListOfValue.empty()) return ListOfValue; //to exit if cache exsits

        // add auto in list to let default value from configgen  if needed
        ListOfValue << QObject::tr("auto");
        QString empty = "";
        ListOfInternalValue << empty;
        //read subdirectories in /usr/wine
        QString targetPath = "/usr/wine/";
        QStringList nameFilters;
        nameFilters << "dxvk-nvapi-*"; // The wildcard '*' will match any characters after "dxvk-nvapi-"
        // Changed flag: removed QDirIterator::Subdirectories
        QDirIterator it(targetPath, nameFilters, QDir::Dirs | QDir::NoDotAndDotDot);
        while (it.hasNext()) {
            QString dir = it.next();
            //it should contain /bin directory if it is a valid wine installed in pixL
            QString relativedir32 = dir + "/x32";
            QString relativedir64 = dir + "/x64";
            if (QFile::exists(relativedir32) && QFile::exists(relativedir64)){
                // use name of directory from /usr/wine for recalbox.conf
                ListOfInternalValue.append(dir);
                // remove file extension on menu
                ListOfValue.append(dir.replace("/usr/wine/","") + " (32/64 bit)");
            }
        }

        saveQStringListToGlobalMap(ListOfInternalValue,"ListOfInternalValue.dxvknvapi");
        saveQStringListToGlobalMap(ListOfValue,"ListOfValue.dxvknvapi");
        return ListOfValue;
    }
    else if (Parameter.endsWith(".vkd3d", Qt::CaseInsensitive) == true)
    {
        // load data from QSettings as cache (tip to speed up in menu browsing)
        ListOfInternalValue = loadQStringListFromGlobalMap("ListOfInternalValue.vkd3d");
        ListOfValue = loadQStringListFromGlobalMap("ListOfValue.vkd3d");
        if(!ListOfValue.empty()) return ListOfValue; //to exit if cache exsits

        // add auto in list to let default value from configgen  if needed
        ListOfValue << QObject::tr("auto");
        QString empty = "";
        ListOfInternalValue << empty;
        //read subdirectories in /usr/wine
        QString targetPath = "/usr/wine/";
        QStringList nameFilters;
        nameFilters << "vkd3d-*"; // The wildcard '*' will match any characters after "vkd3d-"
        // Changed flag: removed QDirIterator::Subdirectories
        QDirIterator it(targetPath, nameFilters, QDir::Dirs | QDir::NoDotAndDotDot);
        while (it.hasNext()) {
            QString dir = it.next();
            //it should contain /bin directory if it is a valid wine installed in pixL
            QString relativedir32 = dir + "/x86";
            QString relativedir64 = dir + "/x64";
            if (QFile::exists(relativedir32) && QFile::exists(relativedir64)){
                // use name of directory from /usr/wine for recalbox.conf
                ListOfInternalValue.append(dir);
                // remove file extension on menu
                ListOfValue.append(dir.replace("/usr/wine/","") + " (32/64 bit)");
            }
        }

        saveQStringListToGlobalMap(ListOfInternalValue,"ListOfInternalValue.vkd3d");
        saveQStringListToGlobalMap(ListOfValue,"ListOfValue.vkd3d");
        return ListOfValue;
    }
    else if (Parameter.endsWith(".winedlloverrides", Qt::CaseInsensitive) == true)
    {
        ListOfInternalValue << "mscoree=d" << "mshtml=d";
        ListOfValue << QObject::tr("Disable Wine Mono installation/usage") << QObject::tr("Disable Wine Gecko installation/usage");
        return ListOfValue;
    }
    else if (Parameter.endsWith(".wineappimage", Qt::CaseInsensitive) == true)
    {
        // load data from QSettings as cache (tip to speed up in menu browsing)
        ListOfInternalValue = loadQStringListFromGlobalMap("ListOfInternalValue.wineappimage");
        ListOfValue = loadQStringListFromGlobalMap("ListOfValue.wineappimage");
        if(!ListOfValue.empty()) return ListOfValue; //to exit if cache exsits

        // add auto in list to let default value from configgen  if needed
        ListOfValue << QObject::tr("auto");
        QString empty = "";
        ListOfInternalValue << empty;
        //read "embedded" appimages file from /usr/wine :
        QDir wineDir("/usr/wine");
        // Sorting by name
        wineDir.setSorting(QDir::Name);
        QString ext = "*.AppImage";
        QString fileext = ".AppImage";
        QStringList files = wineDir.entryList(QStringList(ext), QDir::Files);
        for ( int index = 0; index < files.count(); index++ )
        {
            QString file = files.at(index);
            //Log::debug(LOGMSG("File found in root : '%1'").arg(file));
            ListOfInternalValue.append("/usr/wine/" + file);
            // remove file extension on menu
            ListOfValue.append(file.replace(fileext, "") + " " + QObject::tr("(embedded)"));
        }
        //read "user" appimages file from /recalbox/share/saves/usersettings/appimages
        QDir wineUserDir("/recalbox/share/saves/usersettings/appimages");
        // Sorting by name
        wineUserDir.setSorting(QDir::Name);
        QStringList userfiles = wineUserDir.entryList(QStringList(ext), QDir::Files);
        for ( int index = 0; index < userfiles.count(); index++ )
        {
            QString file = userfiles.at(index);
            //Log::debug(LOGMSG("File found in root : '%1'").arg(file));
            ListOfInternalValue.append("/recalbox/share/saves/usersettings/appimages/" + file);
            // remove file extension on menu
            ListOfValue.append(file.replace(fileext, "") + " " + QObject::tr("(from user settings)"));
        }

        saveQStringListToGlobalMap(ListOfInternalValue,"ListOfInternalValue.wineappimage");
        saveQStringListToGlobalMap(ListOfValue,"ListOfValue.wineappimage");
        return ListOfValue; //to go quicker
    }
    else if (Parameter.endsWith(".winearch", Qt::CaseInsensitive) == true)
    {
        // add auto in list to let default value from configgen if needed
        ListOfValue << QObject::tr("auto (32/64 bits)");
        QString empty = ""; // if empty, we let configgen decide to set to "wow64" or not, or other values.
        ListOfInternalValue << empty;
        ListOfValue << "32 bits" << "64 bits";
        ListOfInternalValue << "win32" << "win64";
        return ListOfValue;
    }
    else if (Parameter.endsWith(".winver", Qt::CaseInsensitive) == true)
    {
        // add auto in list to let default value from configgen if needed
        ListOfValue << QObject::tr("auto");
        QString empty = "";
        ListOfInternalValue << empty;
        ListOfValue << "Windows 11" << "Windows 10" << "Windows 8.1" << "Windows 8" << "Windows 7" << "Windows 2008" << "Windows Vista" << "Windows 2003" << "Windows XP" << "Windows 2000" << "Windows NT 4.0" << "Windows Millennium Edition" << "Windows 98" << "Windows 95" << "Windows 3.1";
        ListOfInternalValue << "win11" << "win10" << "win81" << "win8" << "win7" << "win2008" << "vista" << "win2003" << "winxp" << "win2k" << "nt40" << "winme" << "win98" << "win95"  << "win31";
        return ListOfValue;
    }
    else if (Parameter.endsWith(".winerenderer", Qt::CaseInsensitive) == true)
    {
        // add auto in list to let default value from configgen if needed
        ListOfValue << QObject::tr("auto");
        QString empty = "";
        ListOfInternalValue << empty;
        ListOfValue << "64-bit OpenGL" << "32-bit OpenGL" << "64-bit Vulkan" << "32-bit Vulkan";
        ListOfInternalValue << "gl" << "gl32" << "vulkan" << "vulkan32";
        return ListOfValue;
    }
    else if (Parameter.endsWith(".winedxvkframerate", Qt::CaseInsensitive) == true)
    {
        // add auto in list to let default value from configgen if needed
        ListOfValue << QObject::tr("auto") << QObject::tr("50 FPS") << QObject::tr("60 FPS");
        ListOfInternalValue << "0" << "50" << "60";
        return ListOfValue;
    }
    else if (Parameter.endsWith(".winedxvkmethod", Qt::CaseInsensitive) == true)
    {
        // add auto in list to let default value from configgen if needed
        ListOfValue << QObject::tr("auto") << QObject::tr("embedded (using symlinks from pixL)") << QObject::tr("winetricks (with save/restore)");
        QString empty = "";
        ListOfInternalValue << empty;
        ListOfInternalValue << "embedded" << "winetricks";
        return ListOfValue;
    }
    else if (Parameter.endsWith(".wineaudiodriver", Qt::CaseInsensitive) == true)
    {
        // add auto in list to let default value from configgen if needed
        ListOfValue << QObject::tr("auto");
        QString empty = "";
        ListOfInternalValue << empty;
        ListOfValue << "alsa" << "pulse";
        ListOfInternalValue << "alsa" << "pulse";
        return ListOfValue;
    }
    else if (Parameter.endsWith(".winehud", Qt::CaseInsensitive) == true)
    {
        // #set "vulkan" HUD
        // # DXVK_HUD=[value]: (DXVK-specific) Displays an on-screen overlay with performance information.
        // # DXVK_HUD=fps (frames per second)
        // # DXVK_HUD=full (all info)
        // # DXVK_HUD=devinfo (GPU/driver info)
        // # DXVK_HUD=compiler (shader compilation stats)
        // # DXVK_HUD=pipeline (pipeline compilation stats)
        // # DXVK_HUD=none (disable)
        ListOfValue << QObject::tr("Disable") << QObject::tr("Frames per second") << QObject::tr("All information")
                    << QObject::tr("GPU/driver information") << QObject::tr("Shader compilation stats")
                    << QObject::tr("Pipeline compilation stats");
        ListOfInternalValue << "none" << "fps" << "full"
                            << "devinfo" << "compiler" << "pipeline";
        return ListOfValue;
    }
    else if (Parameter.endsWith(".winedebug", Qt::CaseInsensitive) == true)
    {
    // General Debug Channels (Often very verbose if set to trace):
    // all: Enables or disables all debug channels. Use with caution for trace level, as the output will be immense. (WINEDEBUG=warn+all is a common starting point).
    // err: Only error messages.
    // warn: Warning messages.
    // fixme: "Fixme" messages, indicating unimplemented or partially implemented functionality. Extremely useful for identifying Wine's shortcomings for a given application.
    // trace: All debugging messages, including detailed function call traces. The most verbose level.

    // Core Wine Components and OS Emulation:
    // loaddll: (As you mentioned) Traces the loading and unloading of DLLs, including whether they are native Windows DLLs or Wine's built-in versions. Essential for DLL-related issues.
    // module: More detailed information about module loading, sometimes overlapping with loaddll.
    // process: Debugging information related to process creation, termination, and management.
    // thread: Information about thread creation, synchronization, and termination.
    // seh: (Structured Exception Handling) Crucial for debugging crashes and exceptions. Shows how Wine handles exceptions and if it can translate them correctly.
    // rpc: Remote Procedure Call (RPC) interactions.
    // heap: Memory heap allocations and deallocations. Useful for memory corruption issues.
    // alloc: General memory allocation tracking.
    // virtual: Virtual memory management.
    // sync: Synchronization primitives (mutexes, semaphores, events).
    // reg: Windows Registry access and manipulation.
    // file: File system operations.
    // path: Path resolution and management.
    // fsync: File synchronization operations.
    // con: Console output.
    // keyboard: Keyboard input.
    // mouse: Mouse input.
    // time: Time-related functions.
    // pipe: Named pipe operations.
    // socket: Network socket operations.

    //example (-all is added first to be sure to deactivate all by default)
    //WINEDEBUG=-all,trace+loaddll,warn+all

    //onlly few ones selectable to avoid to saturate system in all cases
        ListOfValue << QObject::tr("Warning messages") << QObject::tr("Error messages") << QObject::tr("Fixme messages")
                    << QObject::tr("DLLs loading") << QObject::tr("Modules loading")
                    << QObject::tr("Crashes/Exceptions");
        ListOfInternalValue << "warn+all" << "err+all" << "fixme+all"
                            << "+loaddll" << "+module"
                            << "+seh";
        return ListOfValue;
    }
    //******************************************** For teknoparrot/windows-arcade-loader**************************************************
    else if (Parameter.endsWith(".windowed"))
    {
        ListOfValue << QObject::tr("Auto") << QObject::tr("Yes") << QObject::tr("No");
        ListOfInternalValue << "auto" << "yes" << "no";
    }
    else if (Parameter.endsWith(".versus.controller.mapping"))
    {
        ListOfValue << QObject::tr("From yaml file mappings") << QObject::tr("For 6 Buttons Gamepad/Panel") << QObject::tr("For 6 Buttons Gamepad/Panel (alternative)") << QObject::tr("For 8 Buttons Gamepad/Panel") << QObject::tr("For 8 Buttons Gamepad/Panel (alternative)");
        ListOfInternalValue << "" << "6buttons" << "6buttons_bis "<< "8buttons" << "8buttons_bis";
        //to display preview of buttons
        ListOfPicture << "../../../assets/x_buttons_panel.png" << "../../../assets/6_buttons_panel.png" << "../../../assets/6_buttons_panel_bis.png" << "../../../assets/8_buttons_panel.png" << "../../../assets/8_buttons_panel_bis.png";
    }
    else if (Parameter.endsWith(".screen.resolution"))
    {
        // # screen resolution
        // # if "auto" is selected, parameter will be empty (we let game manage its resolution)
        // # if "480p" is selected, parameter will be "640x480" as VGA
        // # if "600p" is selected, parameter will be "800x600" as SVGA
        // # if "720p" is selected, parameter will be "1280x720" as major games are in HD
        // # if "1080p" is selected, parameter will be "1920x1080" as Full HD
        // # if "1440p" is selected, parameter will be "2560x1440" as Quad HD/2K
        // # if "2160p" is selected, parameter will be "3840×2160" as Ultra HD/4K
        ListOfValue << QObject::tr("Auto")
                    << QObject::tr("480p - VGA")
                    << QObject::tr("600p - SVGA")
                    << QObject::tr("720p - HD")
                    << QObject::tr("1080p - Full HD")
                    << QObject::tr("1440p - Quad HD/2K")
                    << QObject::tr("2160p - Ultra HD/4K");
        ListOfInternalValue << ""
                            << "640x480" << "800x600"
                            << "1280x720" << "1920x1080" << "2560x1440" << "3840x2160";
    }
    else if (Parameter.endsWith(".game.resolution"))
    {
        //Arcade System   ,Typical Resolution(s),Aspect Ratio,Notable Games
        //Sega RingEdge   ,1280x720 / 1360x768  ,16:9,"Initial D 6/7, Project DIVA Arcade"
        //Sega RingWide   ,1280x720 / 1360x768  ,16:9,"Sega Racing Classic, Sonic & SEGA Racing"
        //Sega Lindbergh  ,1024x768 / 1280x760  ,4:3 / 16:10,"Virtua Fighter 5, After Burner Climax"
        //Namco System ES3,1920x1080            ,16:9    ,"Mario Kart Arcade GP DX, Tekken 7"
        //Taito Type X2/X3,1280x720 / 1920x1080 ,16:9,"Street Fighter IV, Gunslinger Stratos"
        //Sega Nu / Nu2   ,1920x1080            ,16:9     ,"Luigi's Mansion Arcade, Chunithm"
        //Raw Thrills     ,1024x768 / 1360x768  ,4:3 / 16:9,"Terminator Salvation, FnF Supercars"

        //Resolution, Type, Why it exists
        //1360 x 768,VESA Standard,Clean math (divisible by 8). Best for Arcade tech.
        //1024 x 768,VESA (XGA),The old 4:3 standard.

        // Local structure to map display label with internal resolution value
        struct ResolutionEntry {
            QString label;
            QString internalValue;
        };

        // Master list of display resolutions
        // REMARKS : some formats are volontary in comments to activate it later and if really needed
        const std::vector<ResolutionEntry> resolutions = {
            // -------------------------------------------------------------------------
            // Automatic Option
            // -------------------------------------------------------------------------
            { QObject::tr("Auto"), "" },

            // -------------------------------------------------------------------------
            // Retro & Arcade Formats / Vintage PC
            // -------------------------------------------------------------------------
            //{ QObject::tr("200p - CGA (4/3)"), "320x200" },
            //{ QObject::tr("200p - NTSC (4/3)"), "256x224" },
            //{ QObject::tr("240p - NTSC Direct (4/3)"), "320x240" },
            //{ QObject::tr("288p - PAL Direct (4/3)"), "384x288" },
            //{ QObject::tr("350p - EGA (16/10)"), "640x350" },
            //{ QObject::tr("400p - VGA Text (18/10)"), "720x400" },
            { QObject::tr("448i - CRT (4/3)"), "640x448" },
            { QObject::tr("480p - VGA (4/3)"), "640x480" },

            // -------------------------------------------------------------------------
            // Standard PC (4/3 and 5/4)
            // -------------------------------------------------------------------------
            { QObject::tr("600p - SVGA (4/3)"), "800x600" },
            { QObject::tr("768p - XGA (4/3)"), "1024x768" },
            { QObject::tr("960p - UVGA (4/3)"), "1280x960" },
            { QObject::tr("1024p - SXGA (5/4)"), "1280x1024" },
            { QObject::tr("1200p - UXGA (4/3)"), "1600x1200" },
            //{ QObject::tr("1536p - QXGA (4/3)"), "2048x1536" },

            // -------------------------------------------------------------------------
            // 16/10 Formats (Handhelds, PC Displays)
            // -------------------------------------------------------------------------
            //{ QObject::tr("480p - WVGA (16/10)"), "854x480" },
            //{ QObject::tr("800p - WXGA (16/10)"), "1280x800" },
            //{ QObject::tr("1050p - WSXGA+ (16/10)"), "1680x1050" },
            //{ QObject::tr("1200p - WUXGA (16/10)"), "1920x1200" },
            //{ QObject::tr("1600p - WQXGA (16/10)"), "2560x1600" },

            // -------------------------------------------------------------------------
            // 16/9 Widescreen Formats (TVs / PC Displays)
            // -------------------------------------------------------------------------
            //{ QObject::tr("360p - nHD (16/9)"), "640x360" },
            //{ QObject::tr("540p - qHD (16/9)"), "960x540" },
            { QObject::tr("720p - HD (16/9)"), "1280x720" },
            { QObject::tr("768p - WXGA (16/9)"), "1360x768" },
            { QObject::tr("768p - HD Ready (16/9)"), "1366x768" },
            { QObject::tr("900p - HD+ (16/9)"), "1600x900" },
            { QObject::tr("1080p - Full HD (16/9)"), "1920x1080" },
            { QObject::tr("1440p - QHD / 2K (16/9)"), "2560x1440" },
            //{ QObject::tr("1800p - QHD+ (16/9)"), "3200x1800" },
            { QObject::tr("2160p - 4K UHD (16/9)"), "3840x2160" },
            //{ QObject::tr("2880p - 5K (16/9)"), "5120x2880" },
            //{ QObject::tr("4320p - 8K UHD (16/9)"), "7680x4320" },

            // -------------------------------------------------------------------------
            // Ultra-Wide Formats (21/9 & 24/10)
            // -------------------------------------------------------------------------
            { QObject::tr("1080p - WFHD (21/9)"), "2560x1080" },
            { QObject::tr("1440p - UWQHD (21/9)"), "3440x1440" },
            //{ QObject::tr("1600p - UWQHD+ (24/10)"), "3840x1600" },
            //{ QObject::tr("2160p - WUHD / 5K2K (21/9)"), "5120x2160" },

            // -------------------------------------------------------------------------
            // Super Ultra-Wide Formats (32/9)
            // -------------------------------------------------------------------------
            { QObject::tr("540p - DFHD/2 (32/9)"), "1920x540" },
            { QObject::tr("720p - DHD (32/9)"), "2560x720" },
            { QObject::tr("1080p - DFHD (32/9)"), "3840x1080" },
            { QObject::tr("1440p - DQHD (32/9)"), "5120x1440" }
        };

        // Populate QLists from the master resolution table
        for (const auto& res : resolutions) {
            ListOfValue << res.label;
            ListOfInternalValue << res.internalValue;
        }

    }
    else if (Parameter.endsWith(".runner.type"))
    {
        ListOfValue << "Wine" << "Proton";
        ListOfInternalValue << "wine" << "proton";
    }
    //********************************************* For Theme Behaviors **********************************************
    else if (Parameter.endsWith(".start.usage"))
    {
        ListOfValue << QObject::tr("Game Menu") << QObject::tr("System Menu") << QObject::tr("Main Menu");
        ListOfInternalValue << "GameMenu" << "SystemMenu" << "MainMenu";
    }
    //******************************************* For Color Management **********************************************
    else if (Parameter.endsWith(".color"))
    {
        /* "Original,Black,Gray,Blue,Green,Red" */
        ListOfValue << QObject::tr("Original") << QObject::tr("Black") << QObject::tr("White") << QObject::tr("Gray")
                    << QObject::tr("Blue") << QObject::tr("Green") << QObject::tr("Red") << QObject::tr("Purple");
        ListOfInternalValue << "Original" << "Black" << "White" << "Gray"
                            << "Blue" << "Green" << "Red" << "Purple";
    }
    //******************************************* For Style Management **********************************************
    else if (Parameter.endsWith(".focus.style"))
    {
        /* "glossy" or "underline" for the moment */
        ListOfValue << QObject::tr("Glossy Box") << QObject::tr("Underline");
        ListOfInternalValue << "glossy" << "underline";
    }
    else if (Parameter.endsWith(".controller.skin"))
    {
        // add auto in list to let default value from configgen  if needed
        ListOfValue << QObject::tr("auto");
        QString empty = "";
        ListOfInternalValue << empty;
        QString keyword = Parameter.section('.', 0, 0);
        //put path of "auto" picture (from share_init) / use jpg file to speed up preview
        ListOfPicture.append("file://recalbox/share_init/system/.pegasus-frontend/assets/gamepad/" +
                             keyword + "/original_" + keyword + ".jpg");

        //check if others exists as skins in share_init or share
        QStringList paths;
        paths << "/recalbox/share_init/system/.pegasus-frontend/assets/gamepad/" // first directory
              << "/recalbox/share/system/.pegasus-frontend/assets/gamepad/"; // second directory
        // Iterate over each path and perform the search
        for (const QString &path : paths) {
            QDir dir(path);
            // Set the name filter: list entries starting with "xbox"
            QStringList nameFilter;
            nameFilter << keyword + "*";

            // Set the directory filters: only list directories, and exclude "." and ".."
            QDir::Filters filters = QDir::Dirs | QDir::NoDotAndDotDot;

            // Get the filtered list of directory names
            QStringList directories = dir.entryList(nameFilter, filters);

            // Now, as example 'xboxDirectories' will contain names like "xboxone", "xboxonewhite", "xboxoneelite2" etc.,
            // assuming they exist in 'parentDirPath' and start with "xboxone" keyword.

            // Example of parsing/processing the list:
            //Log::debug(LOGMSG("Found directories starting with %1").arg(keyword));
            for (QString &dirName : directories) {
                //Log::debug(LOGMSG("Directory found in root : '%1'").arg(dirName));
                // You can now use dirName for further operations in your QT C++ application.
                // For full path: QString fullPath = parentDirPath + QDir::separator() + dirName;
                QString skin = dirName.replace(keyword.toLower(),QString(""));

                // check and read QML if exists
                QString qmlPath = path +
                                  keyword + skin + "/" +
                                  keyword + skin + ".qml";
                //Log::debug(LOGMSG("dirName: '%1' -  keyword: '%2'").arg(dirName, keyword));
                if((keyword + skin) == keyword){ // if not identify as skin
                    // --- Example with your specific value ---
                    QString keyToFind = "humanReadableName";
                    QString name = QmlValueReader::readStringValue(qmlPath, keyToFind);
                    //Log::debug(LOGMSG("keyToFind: '%1' -  name: '%2'").arg(keyToFind, name));
                    //to be able to avoid to set as "auto" if value exists in QML for "Human Readable Name"
                    if ((!name.isEmpty()) && (name != ("no " + keyToFind))) {
                        //Log::debug(LOGMSG("✅ Successfully read value: '%1'").arg(name));
                        // Output example: "SF30 PRO (JP/EU)"
                        if(path.contains("/share_init/")){
                            ListOfValue[0] = name;
                        }
                        else{
                            ListOfValue[0] = name + " " + QObject::tr("(personal skin)");
                        }
                    }

                }
                else{
                    // --- Example with your specific value ---
                    QString keyToFind = "skinName";
                    QString skinName = QmlValueReader::readStringValue(qmlPath, keyToFind);
                    if (!skinName.isEmpty()) {
                        //file exists as any initial layout or skin
                        //Log::debug(LOGMSG("value returned: '%1'").arg(skinName));
                        // Output example: "sn30prosnesjpeu"
                        if (skinName.contains("no " + keyToFind)) {
                            //it's not a QML for skin in this case
                            continue; //ignore this one because not a skin
                        }

                        // --- Example with your specific value ---
                        keyToFind = "humanReadableName";
                        QString name = QmlValueReader::readStringValue(qmlPath, keyToFind);

                        if (!name.isEmpty()) {
                            //Log::debug(LOGMSG("✅ Successfully read value: '%1'").arg(name));
                            // Output example: "SF30 PRO (JP/EU)"
                            if(path.contains("/share_init/")){
                                ListOfValue.append(name);
                            }
                            else{
                                ListOfValue.append(name + " " + QObject::tr("(personal skin)"));
                            }
                        }
                    }

                    if(skinName == ("no " + keyToFind) || skinName.isEmpty()) {
                        //Log::debug(LOGMSG("Failed to read value from QML. Use skin identification to display"));
                        //"Upper" case first char of keyword and skins to be nicer for display name ;-)
                        skin[0] = skin[0].toUpper();
                        keyword[0] = keyword[0].toUpper();
                        if(path.contains("/share_init/")){
                            ListOfValue.append(keyword + " " + skin);
                        }
                        else{
                            ListOfValue.append(keyword + " " + skin + " " + QObject::tr("(personal skin)"));
                        }
                        //restore to lower case
                        keyword = keyword.toLower();
                        skin = skin.toLower();
                    }

                    //now we store directory of skin in recalbox.conf via the internal  value
                    ListOfInternalValue.append(path + keyword + skin);
                    ListOfPicture.append("file://" + path +
                                         keyword + skin + "/" +
                                         "original_" + keyword + skin + ".jpg");

                }
            }
        }

    }
    else if (Parameter == "controllers.ps3.driver")
    {
        /*
         ## Choose a driver between bluez, official and shanwan
         ## bluez -> bluez 5 + kernel drivers, support official and shanwan sisaxis
         ## official -> sixad drivers, support official and gasia sisaxis
         ## shanwan -> shanwan drivers, support official and shanwan sisaxis
         controllers.ps3.driver=bluez
        */
        ListOfValue << "bluez" << "official" << "shanwan";
    }
    else if ((Parameter == "netplay.password.client") || (Parameter == "netplay.password.viewer"))
    {
        //global.netplay.nickname= ?
        ListOfValue << "|P/4/C-M/4/N|" << "[SpAcE.iNvAdErS]" << ">sUpEr.MaRi0.bRoSs<" << "{SoNiC.tHe.HeDgEhOg}" << "(Q/B/E/R/T-@;&?@#)"
                    << "~AnOtHeR.wOrLd!~" << "(/T\\E/T\\R/I\\S)" << "$m00n.p4tR0I$" << "*M.E.T.A.L.S.L.U.G*" << "OuTruN-hAn60uT"
                    << "[L*E*M*M*I*N*G*S]" << "@-G|a|U|n|L|e|T-@" << "%.BuBBLe.B00Ble.%" << "!.CaStLeVaNiA.!" << "=B@mBeR.J4cK=";
    }
    else if (Parameter == "audio.mode")
    {
        /*
        ## 2 values for the moment are really manage for pegasus
        audio.mode = musicandvideosound -> to activate sound for all using the Display value : "video and game"
        or
        audio.mode = none -> to deactivate sound

        ##RFU / activated only for menu / bug ignored to activate the sounds
        MusicsOnly,
        VideosSoundOnly,
        MusicsXorVideosSound,
        */

        //pegasus sound layer parameters is not as ES.
        ListOfValue << QObject::tr("All sounds on") + " \uf123" <<  QObject::tr("sounds off") +" \uf3a2"
                    << QObject::tr("Not supported: Videos Sound only") << QObject::tr("Not supported: Musics Only")
                    << QObject::tr("Not supported: Musics or Videos Sound");// using ionIcons Font
        //use internal values to match with ES modes
        ListOfInternalValue << "musicandvideosound" <<  "none"
                            << "videossoundonly" << "musicsonly"
                            << "musicsxorvideossound";
    }
    else if (Parameter == "audio.device")
    {
        /*
        example in conf:
        audio.device=alsa_card.pci-0000_00_1f.3:hdmi-output-0
        audio.volume=90
        audio.bgmusic=1
        audio.mode=musicandvideosound
        */

        IAudioController::DeviceList playbackList = AudioController::Instance().GetPlaybackList();

        for(const auto& playback : playbackList)
        {
          //Log::debug(LOGMSG("AudioDevice: DisplayableName - '%1'").arg(QString::fromStdString(playback.DisplayableName)));
            ListOfValue.append(QString::fromStdString(playback.DisplayableName)); // using Awesome Web Font

          //Log::debug(LOGMSG("AudioDevice: InternalName - '%1'").arg(QString::fromStdString(playback.InternalName)));
            ListOfInternalValue.append(QString::fromStdString(playback.InternalName));
        }
        if(ListOfValue.isEmpty())
        {
            ListOfValue.append(QObject::tr("no device detected"));
            ListOfInternalValue.append(""); //to empty parameter
        }
    }
    else if (Parameter.startsWith("dolphin", Qt::CaseInsensitive) == true)
    {
        if (Parameter.endsWith(".resolution", Qt::CaseInsensitive) == true)
        {
            /*
         * InternalResolution = 1, 2, 3, 4, 5, 6, 7, 8, 0 # AUTO
        */
            ListOfValue << QObject::tr("Auto Multiple of 640x528") << QObject::tr("Native 640x528") << QObject::tr("x2 Native 1280x1056 (720p)") << QObject::tr("x3 Native 1920x1584 (1080p)")
                        << QObject::tr("x4 Native 2560x2112 (1440p)") << QObject::tr("x5 Native 3200x2640") << QObject::tr("x6 Native 3840x3168 (4k)") << QObject::tr("x7 Native 4480x3696")
                        << QObject::tr("x8 Native 5120x4224 (5k)");

            ListOfInternalValue << "0" << "1" << "2" << "3"
                                << "4" << "5" << "6" << "7"
                                << "8" ;
        }
        else if (Parameter.endsWith(".antialiasing", Qt::CaseInsensitive) == true)
        {
            /*
         * MSAA = 0x00000001 # None, 0x00000002, 0x00000004, 0x00000008,
        */
            ListOfValue << QObject::tr("None") << QObject::tr("2x MSAA") << QObject::tr("4x MSAA") << QObject::tr("8x MSAA");

            ListOfInternalValue << "0x00000001" << "0x00000002" << "0x00000004" << "0x00000008" ;
        }
    }
    else if (Parameter == "wii.emulatedwiimotes.buttons.mapping")
    {
        //A/B is mapped on A/B (as new super mario bros) or 1/2 are on B/A (as super mario all stars)
        ListOfValue << QObject::tr("1->East/2->North/A->West/B->South") << QObject::tr("B->East/A->North/2->West/1->South");
        //mode 1 or 2
        ListOfInternalValue << "1" << "2";
    }
    else if (Parameter == "duckstation.resolution")
    {
        /*
         * upscale_multiplier = 1, 2, 3, 4, 5, 6, 7, 8, 0
        */
        ListOfValue << QObject::tr("Native (ps1)") << QObject::tr("x2 Native (720p)") << QObject::tr("x3 Native (1080p)") << QObject::tr("x4 Native (1440p 2k)")
                    << QObject::tr("x5 Native (1620p)") << QObject::tr("x6 Native (4k)") << QObject::tr("x7 Native (2520p)") << QObject::tr("x8 Native (2880p)");

        ListOfInternalValue << "1" << "2" << "3" << "4"
                            << "5" << "6" << "7" << "8" ;
    }
    else if (Parameter == "pcsx2.resolution")
    {
        /*
         * upscale_multiplier = 1, 2, 3, 4, 5, 6, 7, 8, 0
        */
        ListOfValue << QObject::tr("Native (ps2)") << QObject::tr("x2 Native (720p)") << QObject::tr("x3 Native (1080p)") << QObject::tr("x4 Native (1440p 2k)")
                    << QObject::tr("x5 Native (1620p)") << QObject::tr("x6 Native (4k)") << QObject::tr("x7 Native (2520p)") << QObject::tr("x8 Native (2880p)");

        ListOfInternalValue << "1" << "2" << "3" << "4"
                            << "5" << "6" << "7" << "8" ;
    }
    else if (Parameter == "pcsx2.anisotropy")
    {
        /*
         * MaxAnisotropy = 0, 2, 4, 8, 16
        */
        ListOfValue << QObject::tr("Off") << QObject::tr("2x") << QObject::tr("4x") << QObject::tr("8x") << QObject::tr("16x");

        ListOfInternalValue << "0" << "2" << "4" << "8" << "16";
    }
    else if (Parameter == "pcsx2.tvshaders")
    {
        /*
         * TvShaders = 0, 1, 2, 3, 4, 5
        */
        ListOfValue << QObject::tr("None") << QObject::tr("Scanline filter") << QObject::tr("Diagonal filter")
                    << QObject::tr("Triangular filter") << QObject::tr("Wave filter") << QObject::tr("Lottes CRT filter");

        ListOfInternalValue << "0" << "1" << "2"
                            << "3" << "4" << "5";
    }
    else if (Parameter == "citra.resolution")
    {
        /*
         * resolution_factor = 1
        */
        ListOfValue << QObject::tr("Auto (Window Size)") << QObject::tr("Native 400x240") << QObject::tr("x2 Native 800x480") << QObject::tr("x3 Native 1200x720")
                    << QObject::tr("x4 Native 1600x960") << QObject::tr("x5 Native 2000x1200") << QObject::tr("x6 Native 2400x1440") << QObject::tr("x7 Native 2800x1680")
                    << QObject::tr("x8 Native 3200x1920") << QObject::tr("x9 Native 3600x2160") << QObject::tr("x10 Native 4000x2400");

        ListOfInternalValue << "0" << "1" << "2" << "3"
                            << "4" << "5" << "6" << "7"
                            << "8" << "9" << "10";
    }
    else if (Parameter == "citra.texture.filter")
    {
        /*
         * texture_filter = 1
        */
        ListOfValue << QObject::tr("None") << QObject::tr("Anime4k") << QObject::tr("Bicubic")
                    << QObject::tr("Nearest Neighbor") << QObject::tr("ScaleForce") << QObject::tr("xBRZ");

        ListOfInternalValue << "0" << "1" << "2"
                            << "3" << "4" << "5";
    }
    else if(Parameter == "citra.screens.layout")
    {
        ListOfValue << QObject::tr("Default") << QObject::tr("Single Screen") << QObject::tr("Large Screen")
                    << QObject::tr("Hybrid Screen") << QObject::tr("Side by Side") << QObject::tr("Separated Windows");
        ListOfInternalValue << "0" << "1" << "2"
                            << "5" << "3" << "4";

    }
    else if (Parameter.startsWith("cemu.", Qt::CaseInsensitive) == true)
    {
        if (Parameter.endsWith(".filter", Qt::CaseInsensitive) == true)
        {
            /*
            * <UpscaleFilter>1</UpscaleFilter>
            * <DownscaleFilter>0</DownscaleFilter>
            */
            ListOfValue << QObject::tr("Bilinear") << QObject::tr("Bicubic")
                        << QObject::tr("Hermite") << QObject::tr("Nearest Neighbor");

            ListOfInternalValue << "0" << "1"
                                << "2" << "3";
        }
        else if (Parameter.endsWith(".vsync", Qt::CaseInsensitive) == true)
        {

            /*
            * <VSync>0</VSync>
            */
            ListOfValue << QObject::tr("Off") << QObject::tr("Double buffering")<< QObject::tr("Triple buffering");

            ListOfInternalValue << "0" << "1" << "2";
        }
    }
    else if (Parameter == "rpcs3.resolution")
    {
        /*
         *   Resolution Scale: 100
        */
        ListOfValue << QObject::tr("25% (320x180)") << QObject::tr("50% (640x360)") << QObject::tr("75% (960x540)") << QObject::tr("100% (1280x720) (default)")
                    << QObject::tr("125% (1600x900)") << QObject::tr("150% (1920x1080)") << QObject::tr("175% (2240x1260)") << QObject::tr("200% (2560x1440)");

        ListOfInternalValue << "25" << "50" << "75" << "100"
                            << "125" << "150" << "175" << "200" ;
    }
    else if (Parameter == "rpcs3.scanline")
    {
        /*
         *  Output Scaling Mode: Nearest
        */
        ListOfValue << QObject::tr("Nearest") << QObject::tr("Bilinear") << QObject::tr("FidelityFX Super Resolution");

        ListOfInternalValue << "Nearest" << "Bilinear" << "FidelityFX Super Resolution";
    }
    else if (Parameter == "rpcs3.theme")
    {
        /*
         * currentStylesheet=none
        */
        ListOfValue << QObject::tr("None") << QObject::tr("Native (Windows)") << QObject::tr("Native (Fusion)") << QObject::tr("Default (Bright)")
                    << QObject::tr("Classic (Bright)") << QObject::tr("Darker Style by TheMitoSan") << QObject::tr("Envy")
                    << QObject::tr("Kuroi (Dark) by Ani") << QObject::tr("ModernBlue Theme by TheMitoSan") << QObject::tr("Nekotekina by GooseWing")
                    << QObject::tr("Skyline") << QObject::tr("Skyline (Nightfall)") << QObject::tr("YoRHa by Ani");

        ListOfInternalValue << "none" << "native (Windows)" << "native (Fusion)" << "default"
                            << "Classic (Bright)" << "Darker Style by TheMitoSan" << "Envy"
                            << "Kuroi (Dark) by Ani" << "ModernBlue Theme by TheMitoSan" << "Nekotekina by GooseWing"
                            << "Skyline" << "Skyline (Nightfall)" << "YoRHa by Ani";
    }
    else if (Parameter == "supermodel.resolution")
    {
        /*
         * XResolution=640
         * YResolution=480
        */
        ListOfValue << QObject::tr("Auto (screen resolution)") << QObject::tr("Native") << QObject::tr("x2 Native (720p)")
                    << QObject::tr("x3 Native (1080p)") << QObject::tr("x4 Native (2k)") << QObject::tr("x5 Native (4k)");

        ListOfInternalValue << "auto" << "640,480" << "1280,720"
                            << "1920,1080" << "2560,1440" << "3840,2160";
    }
    else if (Parameter == "supermodel.crtcolors")
    {
        /*
        ; CRT-like color adaption: 0=none, 1=ARI/D93 (recommended for all JP developed games),
        ; 2=PVM_20M2U/D93, 3=BT601_525/D93, 4=BT601_525/D65 (recommended for all US developed games)
        ; 5=BT601_625/D65 (recommended for all EUR/AUS developed games)
        */
        ListOfValue << QObject::tr("None") << QObject::tr("ARI/D93 (JP developed games)") << QObject::tr("PVM_20M2U/D93")
                    << QObject::tr("BT601_525/D93") << QObject::tr("BT601_525/D65 (US developed games)") << QObject::tr("BT601_625/D65 (EUR/AUS developed games)");

        ListOfInternalValue << "0" << "1" << "2"
                            << "3" << "4" << "5";
    }
    else if (Parameter == "supermodel.upscalemode")
    {
        /*
        : 0=none/sharp pixels, 1=biquintic,
        ; 2=bilinear, 3=bicubic
        */
        ListOfValue << QObject::tr("None/Sharp") << QObject::tr("Biquintic") << QObject::tr("Bilinear") << QObject::tr("Bicubic");

        ListOfInternalValue << "0" << "1" << "2" << "3";
    }
    else if (Parameter == "xemu.resolution")
    {
        /*
         * surface_scale = 1
        */
        ListOfValue << QObject::tr("Native") << QObject::tr("x2 Native") << QObject::tr("x3 Native") << QObject::tr("x4 Native")
                    << QObject::tr("x5 Native") << QObject::tr("x6 Native") << QObject::tr("x7 Native") << QObject::tr("x8 Native")
                    << QObject::tr("x9 Native") << QObject::tr("x10 Native");

        ListOfInternalValue << "1" << "2" << "3" << "4"
                            << "5" << "6" << "7" << "8"
                            << "9" << "10";
    }
    else if (Parameter == "ppsspp.resolution")
    {
        /*
         * InternalResolution = 1
        */
        ListOfValue << QObject::tr("Auto 1:1") << QObject::tr("Native") << QObject::tr("x2 Native") << QObject::tr("x3 Native")
                    << QObject::tr("x4 Native") << QObject::tr("x5 Native") << QObject::tr("x6 Native") << QObject::tr("x7 Native")
                    << QObject::tr("x8 Native") << QObject::tr("x9 Native") << QObject::tr("x10 Native");

        ListOfInternalValue << "0" << "1" << "2" << "3"
                            << "4" << "5" << "6" << "7"
                            << "8" << "9" << "10";
    }
    else if (Parameter == "ppsspp.msaa")
    {
        /*
         * multiSampleLevel = 0
        */
        ListOfValue << QObject::tr("Off") << QObject::tr("x2") << QObject::tr("x4") << QObject::tr("x8");

        ListOfInternalValue << "0" << "1" << "2" << "3";
    }
    else if (Parameter == "ppsspp.texture.scaling.level")
    {
        /*
         * texScalingLevel = 0
        */
        ListOfValue << QObject::tr("Off") << QObject::tr("x2") << QObject::tr("x3") << QObject::tr("x4") << QObject::tr("x5");

        ListOfInternalValue << "0" << "1" << "2" << "3" << "4";
    }
    else if (Parameter == "ppsspp.texture.scaling.type")
    {
        /*
         * texScalingType = 0
        */
        ListOfValue << QObject::tr("xBRZ") << QObject::tr("Hybrid") << QObject::tr("Bicubic") << QObject::tr("Hybrid + Bicubic");

        ListOfInternalValue << "0" << "1" << "2" << "3";
    }
    else if (Parameter == "ppsspp.anisotropy.level")
    {
        /*
         * AnisotropyLevel = 0
        */
        ListOfValue << QObject::tr("Off") << QObject::tr("x2") << QObject::tr("x4") << QObject::tr("x8") << QObject::tr("x16");

        ListOfInternalValue << "0" << "1" << "2" << "3" << "4";
    }
    else if (Parameter == "ppsspp.texture.filter")
    {
        /*
         * TextureFiltering = 0
        */
        ListOfValue << QObject::tr("Auto") << QObject::tr("Nearest") << QObject::tr("Linear") << QObject::tr("Auto Max Quality");

        ListOfInternalValue << "0" << "1" << "2" << "3";
    }
    else if (Parameter == "ppsspp.texture.shader")
    {
        /*
         * TextureFiltering = 0
        */
        ListOfValue << QObject::tr("Off") << QObject::tr("Tex2xBRZ") << QObject::tr("Tex4xBRZ") << QObject::tr("TexMMPX");

        ListOfInternalValue << "0" << "1" << "2" << "3";
    }
    else if (Parameter == "yuzu.resolution")
    {
        /*
         * resolution_setup = 2
        */
        ListOfValue << QObject::tr("x0.5 (360p/540p) [experimental]") << QObject::tr("x0.75 (540p/810p) [experimental]") << QObject::tr("x1 (720p/1080p) [native]") << QObject::tr("x1.5 (1080p/1620p) [experimental]")
                    << QObject::tr("x2 (1440p/2160p)") << QObject::tr("x3 (2160p/3240p)") << QObject::tr("x4 (2880p/4320p)") << QObject::tr("x5 (3600p/5400p)")
                    << QObject::tr("x6 (4320p/6480p)") << QObject::tr("x7 (5040p/7560p)") << QObject::tr("x8 (5760p/8640p)");

        ListOfInternalValue << "0" << "1" << "2" << "3"
                            << "4" << "5" << "6" << "7"
                            << "8" << "9" << "10";
    }
    else if (Parameter == "yuzu.scaling.filter")
    {
        /*
         * resolution_setup = 2
        */
        ListOfValue << QObject::tr("Nearest Neighbor") << QObject::tr("Bilinear") << QObject::tr("Bicubic")
                    << QObject::tr("Gaussian") << QObject::tr("Scaleforce") << QObject::tr("AMD Fidelity FX");

        ListOfInternalValue << "0" << "1" << "2"
                            << "3" << "4" << "5";
    }
    else if (Parameter == "yuzu.vsync")
    {
        /*
         * use_vsync = 0
         * no 1 value ???
        */
        ListOfValue << QObject::tr("Immediate (VSync Off)") << QObject::tr("FIFO (VSync On)") << QObject::tr("FIFO Relaxed");

        ListOfInternalValue << "0" << "2" << "3";
    }
    else if (Parameter == "suyu.resolution")
    {
        /*
         * resolution_setup = 2
        */
        ListOfValue << QObject::tr("x0.5 (360p/540p) [experimental]") << QObject::tr("x0.75 (540p/810p) [experimental]") << QObject::tr("x1 (720p/1080p) [native]") << QObject::tr("x1.5 (1080p/1620p) [experimental]")
                    << QObject::tr("x2 (1440p/2160p)") << QObject::tr("x3 (2160p/3240p)") << QObject::tr("x4 (2880p/4320p)") << QObject::tr("x5 (3600p/5400p)")
                    << QObject::tr("x6 (4320p/6480p)") << QObject::tr("x7 (5040p/7560p)") << QObject::tr("x8 (5760p/8640p)");

        ListOfInternalValue << "0" << "1" << "2" << "3"
                            << "4" << "5" << "6" << "7"
                            << "8" << "9" << "10";
    }
    else if (Parameter == "suyu.scaling.filter")
    {
        /*
         * resolution_setup = 2
        */
        ListOfValue << QObject::tr("Nearest Neighbor") << QObject::tr("Bilinear") << QObject::tr("Bicubic")
                    << QObject::tr("Gaussian") << QObject::tr("Scaleforce") << QObject::tr("AMD Fidelity FX");

        ListOfInternalValue << "0" << "1" << "2"
                            << "3" << "4" << "5";
    }
    else if (Parameter == "suyu.vsync")
    {
        /*
         * use_vsync = 0
         * no 1 value ???
        */
        ListOfValue << QObject::tr("Immediate (VSync Off)") << QObject::tr("FIFO (VSync On)") << QObject::tr("FIFO Relaxed");

        ListOfInternalValue << "0" << "2" << "3";
    }
    else if (Parameter == "retroarch.color.theme.menu")
    {
        /*
         * ozone_menu_color_theme = 0
        */
        ListOfValue << QObject::tr("basic white") << QObject::tr("basic black") << QObject::tr("nord")
                    << QObject::tr("gruvbox dark") << QObject::tr("boysenberry") << QObject::tr("hacking the kernel")
                    << QObject::tr("twilight zone") << QObject::tr("dracula") << QObject::tr("solarized dark")
                    << QObject::tr("solarized light") << QObject::tr("gray dark") << QObject::tr("gray light")
                    << QObject::tr("purple rain");

        ListOfInternalValue << "0" << "1" << "2"
                            << "3" << "4" << "5"
                            << "6" << "7" << "8"
                            << "9" << "10" << "11"
                            << "12";
    }
    else if (Parameter == "boot.audio.device")
    {
        /*
        audio.volume=70
        */

        IAudioController::DeviceList playbackList = AudioController::Instance().GetPlaybackList();

        for(const auto& playback : playbackList)
        {
          //Log::debug(LOGMSG("AudioDevice: DisplayableName - '%1'").arg(QString::fromStdString(playback.DisplayableName)));
            ListOfValue.append(QString::fromStdString(playback.DisplayableName)); // using Awesome Web Font

          //Log::debug(LOGMSG("AudioDevice: InternalName - '%1'").arg(QString::fromStdString(playback.InternalName)));
            ListOfInternalValue.append(QString::fromStdString(playback.InternalName));
        }
        if(ListOfValue.isEmpty())
        {
            ListOfValue.append(QObject::tr("no device detected"));
            ListOfInternalValue.append(""); //to empty parameter
        }
    }
    else if (Parameter == "boot.sharedevice")
    {
        // load data from QSettings as cache (tip to speed up in menu browsing)
        ListOfInternalValue = loadQStringListFromGlobalMap("ListOfInternalValue.sharedevice");
        ListOfValue = loadQStringListFromGlobalMap("ListOfValue.sharedevice");
        if(!ListOfValue.empty()) return ListOfValue; //to exit if cache exsits

        /*
        # The `sharedevice` variable indicates where to find the SHARE folder/partition.
        # It can have the following values:
        #   INTERNAL      => the partition immediately following the partition mounted as /boot, on the same disk (e.g. `/dev/mmcblk0p2`)
        #                    (this is the default)
        #   RAM           => a temporary in-memory file system (tmpfs)
        #                    (use at your own risks, specially on boards with low memory!)
        #   ANYEXTERNAL (DEPREACATED)  => any storage device other than the one the system booted on
        #                    (use this when you have several USB keys/drives, but plug only one at a time)
        #   DEV [FSUUID]  => the storage device with the [FSUUID] unique identifier
        #                    (use this if you plug multiple storage devices together but want a specific one to hold SHARE)
        #   NETWORK       => a network-mounted filesystem
        #                    (see complementary `sharenetwork_*` directives below)
        ;sharedevice=INTERNAL
        */

        for(const StorageDevices::Device& device : mStorageDevices.GetStorageDevices())
        {
          //Log::debug(LOGMSG("Storage Device Name: %1").arg(QString::fromStdString(device.DisplayName)));
            if(device.Size != 0){
                if(device.Free >= 0){
                   ListOfValue.append(QString::fromStdString(device.DisplayName) + " - " + QString::fromStdString(device.HumanFree()) + "/" + QString::fromStdString(device.HumanSize()) + " (" + QString::fromStdString(device.PercentFree()) + "%)");
                }
                else{ //not mount (device.Free = -1)
                    ListOfValue.append(QString::fromStdString(device.DisplayName) + " - " + QString::fromStdString(device.HumanSize()));
                }
            }
            else{
                ListOfValue.append(QString::fromStdString(device.DisplayName));
            }
          //Log::debug(LOGMSG("Storage Device ID: %1").arg(QString::fromStdString(device.UUID)));
            if(QString::fromStdString(device.DisplayName).contains("Internal SHARE")){
                ListOfInternalValue.append(QString::fromStdString("INTERNAL"));
            }
            else{
                ListOfInternalValue.append(QString::fromStdString(device.UUID));
            }
        }
        saveQStringListToGlobalMap(ListOfInternalValue,"ListOfInternalValue.sharedevice");
        saveQStringListToGlobalMap(ListOfValue,"ListOfValue.sharedevice");
        return ListOfValue;
    }
    else if (Parameter.endsWith(".core", Qt::CaseInsensitive) == true) // compatible with all systems
    {
        QString system_short_name = Parameter.split('.').at(0);

        //model::Collection& collection = *sctx.get_or_create_collection(sysentry.name);

    }
    else if (Parameter.endsWith(".emulator", Qt::CaseInsensitive) == true) // compatible with all systems
    {
        QString system_short_name = Parameter.split('.').at(0);
    }
    //for bluetooth feature
    else if (Parameter == "controllers.bluetooth.scan.methods")
    {
        //QT QML Methods: 3 modes possible - MinimalServiceDiscovery (0) or FullServiceDiscovery (1)  or DeviceDiscovery (2)
        //1 legacy ES methods
        //new methods ?!
        ListOfValue << QObject::tr("Legacy (script)") << QObject::tr("Minimal Service Discovery (slow)") << QObject::tr("Full Service Discovery (slower)") << QObject::tr("Device Discovery (quicker)");
        ListOfInternalValue << "" << "0" << "1" << "2";
    }
    else if (Parameter == "controllers.bluetooth.pair.methods")
    {
        //legacy ES methods + command line
        ListOfValue << QObject::tr("Legacy (full script)") << QObject::tr("Simple one (partial script)");
        ListOfInternalValue << "" << "0";
    }
    else if (Parameter == "controllers.bluetooth.unpair.methods")
    {
        //legacy ES methods + command line
        ListOfValue << QObject::tr("Legacy (script)") << QObject::tr("Simple one (one commande line)");
        ListOfInternalValue << "" << "0";
    }
    else if (Parameter == "lightgun.sinden.bordercolor")
    {
        ListOfValue << QObject::tr("White") << QObject::tr("Red") << QObject::tr("Green") << QObject::tr("Blue");
        ListOfInternalValue << "white" << "red" << "green" << "blue";
    }
    else if (Parameter == "lightgun.sinden.bordersize")
    {
        ListOfValue << QObject::tr("Super Thin") << QObject::tr("Thin") << QObject::tr("Medium") << QObject::tr("Big");
        ListOfInternalValue << "superthin" << "thin" << "medium" << "big";
    }
    else if (Parameter == "lightgun.sinden.recoilmode")
    {
        ListOfValue << QObject::tr("None") << QObject::tr("Stronger") << QObject::tr("Softer") << QObject::tr("Strong Machine Gun") << QObject::tr("Soft Machine Gun");
        ListOfInternalValue << "none" << "stronger" << "softer" << "strongmachinegun" << "softmachinegun";
    }
    //to manage/unselect ROMS directories
    else if (Parameter == "directories.roms.ignored")
    {
        //romsDirs
        ListOfInternalValue = paths::romsDirs(true);
        ListOfValue = mStorageDevices.GetDevicesFromDirectories(ListOfInternalValue);
    }
    //to manage/unselect THEMES directories
    else if (Parameter == "directories.themes.ignored")
    {
        //themesDirs
        ListOfInternalValue = paths::themesDirs(true);
        ListOfValue = mStorageDevices.GetDevicesFromDirectories(ListOfInternalValue);
    }
    //to manage/select BIOS directory
    else if (Parameter == "directory.bios")
    {
        //biosDirs
        ListOfInternalValue = paths::biosDirs(true);
        ListOfValue = mStorageDevices.GetDevicesFromDirectories(ListOfInternalValue);
    }
    //to manage/select SAVES directory
    else if (Parameter == "directory.saves")
    {
        //savesDirs
        ListOfInternalValue = paths::savesDirs(true);
        ListOfValue = mStorageDevices.GetDevicesFromDirectories(ListOfInternalValue);
    }
    //to manage/select OVERLAYS directory
    else if (Parameter == "directory.overlays")
    {
        //overlaysDirs
        ListOfInternalValue = paths::overlaysDirs(true);
        ListOfValue = mStorageDevices.GetDevicesFromDirectories(ListOfInternalValue);
    }
    //to manage/select USERSCRIPTS directory
    else if (Parameter == "directory.userscripts")
    {
        //userscriptsDirs
        ListOfInternalValue = paths::userscriptsDirs(true);
        ListOfValue = mStorageDevices.GetDevicesFromDirectories(ListOfInternalValue);
    }
    //to manage/select SCREENSHOTS directory
    else if (Parameter == "directory.screenshots")
    {
        //screenshotsDirs
        ListOfInternalValue = paths::screenshotsDirs(true);
        ListOfValue = mStorageDevices.GetDevicesFromDirectories(ListOfInternalValue);
    }
    //to manage/select VIDEOS directory
    else if (Parameter == "directory.videos")
    {
        //videosDirs
        ListOfInternalValue = paths::videosDirs(true);
        ListOfValue = mStorageDevices.GetDevicesFromDirectories(ListOfInternalValue);
    }
    //to manage/select MUSIC directory
    else if (Parameter == "directory.music")
    {
        //musicDirs
        ListOfInternalValue = paths::musicDirs(true);
        ListOfValue = mStorageDevices.GetDevicesFromDirectories(ListOfInternalValue);
    }
    //******************************************************** RETRODE PARAMETERS ************************************************************
    //to manage retrode controller ports mode
    else if (Parameter == "dumpers.retrode.hid.mode")
    {
        ListOfValue << QObject::tr("off") << QObject::tr("4 Gamepads + Mouse") << QObject::tr("2 Gamepads") << QObject::tr("Keyboard mode") << QObject::tr("Arcade mode");
        ListOfInternalValue << "0" << "1" << "2" << "3" << "4";
    }
    //to manage retrode system detection forcing
    else if (Parameter == "dumpers.retrode.force.system")
    {
        ListOfValue << QObject::tr("auto") << QObject::tr("Super Nintendo/Super Famicom") << QObject::tr("Megadrive/Genesis") << QObject::tr("Nintendo 64") << QObject::tr("Gameboy Advance") << QObject::tr("Gameboy/Gameboy Color") << QObject::tr("TurboGraphX/PC Engine");
        ListOfInternalValue << "auto" << "snes" << "mdrv" << "n64" << "gba" << "gboy" << "tg16";
    }
    //to manage retrode size detection forcing
    else if (Parameter == "dumpers.retrode.force.size")
    {
        ListOfValue << QObject::tr("auto") << "1" << "2" << "4" << "8" << "16" << "32" << "64" << "128";
        ListOfInternalValue << "0" << "1" << "2" << "4" << "8" << "16" << "32" << "64" << "128";
    }
    //*****************************************************************************************************************************************
    else
    {
        ListOfValue << QString("error: Parameters list for '%1' not found").arg(Parameter);
        //not a parameter using list !
        Log::warning(LOGMSG("'%1' parameter is not a parameters list").arg(Parameter));
    }
   //Log::debug(LOGMSG("The list of value for '%1' is '%2'.").arg(Parameter,ListOfValue.join(",")));
    //Log::debug(LOGMSG("The list of internal value for '%1' is '%2'.").arg(Parameter,ListOfInternalValue.join(",")));
    return ListOfValue;
}

std::vector<model::ParameterEntry> find_available_parameterslist(const QString& Parameter, const QString& SysCommand, const QStringList& SysOptions)
{
    //Log::debug(LOGMSG("Call of std::vector<model::ParameterEntry> find_available_parameterslist(const QString& Parameter)"));
    QStringList ListOfValue;

    //remove "override." term in case of {rom}.recalbox.conf
    QString ParameterWithoutOverride = Parameter;
    ParameterWithoutOverride.replace(QString("override."), QString(""));

    if ((SysCommand != "") && (SysCommand != NULL))
    {
        ListOfValue = GetParametersListFromSystem(ParameterWithoutOverride, SysCommand, SysOptions);
    }
    else
    {
        ListOfValue = GetParametersList(ParameterWithoutOverride);
    }

    std::vector<model::ParameterEntry> parameterslist;

    //Log::debug(LOGMSG("ListOfValue.count():`%1`").arg(ListOfValue.count()));

    parameterslist.reserve(static_cast<size_t>(ListOfValue.count()));

    // Use a standard for loop with an index
    for (int i = 0; i < ListOfValue.size(); ++i) {
        const QString& name = ListOfValue.at(i);
        //Log::debug(LOGMSG("name `%1`").arg(name));
        if(ListOfPicture.size()>i){
            const QString& picture = ListOfPicture.at(i);
            //Log::debug(LOGMSG("picture `%1`").arg(picture));
            //parameterslist.emplace_back(std::move(name),std::move(picture));
            parameterslist.emplace_back(name,picture);
        }
        else{
            const QString& picture = "";
            //parameterslist.emplace_back(std::move(name),std::move(picture));
            parameterslist.emplace_back(name,picture);
        }
        //Log::debug(LOGMSG("Found parameter `%1`").arg(parameterslist.back().name));
    }
    return parameterslist;
}

} // namespace

namespace model {

ParameterEntry::ParameterEntry(QString Name, QString Picture)
    : name(std::move(Name)),picture(std::move(Picture))
{}

ParametersList::ParametersList(QObject* parent)
    : QAbstractListModel(parent)
    , m_role_names({
                    { Roles::Name, QByteArrayLiteral("name") },
                    { Roles::Picture, QByteArrayLiteral("picture") },
                    })
{
    //empty constructor to be generic
}


void ParametersList::select_preferred_parameter(const QString& Parameter)
{
    /*
    Log::debug(LOGMSG("void ParametersList::select_preferred_parameter(const QString& Parameter) Parameter:`%1`").arg(Parameter));
    to get first row as default value
    */
    QString DefaultValue;
    if (ListOfInternalValue.size() == 0) DefaultValue = m_parameterslist.at(0).name;
    else DefaultValue = ListOfInternalValue.at(0);

    //Log::debug(LOGMSG("DefaultValue:`%1`").arg(DefaultValue));

    if(Parameter.contains("boot.", Qt::CaseInsensitive))
    {
        //check in recalbox-boot.conf
        QString ParameterBoot = Parameter;
        ParameterBoot.replace(QString("boot."), QString(""));
        select_parameter(QString::fromStdString(RecalboxBootConf::Instance().AsString(ParameterBoot.toUtf8().constData(),DefaultValue.toUtf8().constData())));
    }
    else if(Parameter.contains("override.", Qt::CaseInsensitive))
    {
        //check in {rom}.recalbox.conf
        QString ParameterOverride = Parameter;
        ParameterOverride.replace(QString("override."), QString(""));
        if(RecalboxConfOverride::Instance().HasKey(ParameterOverride.toUtf8().constData())){ //if value already exsits in override file
            select_parameter(QString::fromStdString(RecalboxConfOverride::Instance().AsString(ParameterOverride.toUtf8().constData(),"")));
        }
        else{ //if value not already exsits in override file
            select_parameter(QString::fromStdString(RecalboxConfOverride::Instance().AsString(ParameterOverride.toUtf8().constData(),
                                                                                              RecalboxConf::Instance().AsString(ParameterOverride.toUtf8().constData(),
                                                                                              DefaultValue.toUtf8().constData()))));
        }
    }
    else
    {
        //check in recalbox.conf
        //Log::debug(LOGMSG("select_parameter(QString::fromStdString(RecalboxConf::Instance().AsString(Parameter.toUtf8().constData(),DefaultValue.toUtf8().constData())));"));
        select_parameter(QString::fromStdString(RecalboxConf::Instance().AsString(Parameter.toUtf8().constData(),DefaultValue.toUtf8().constData())));
    }
}

bool ParametersList::select_parameter(const QString& name)
{
    //Log::debug(LOGMSG("ParametersList::select_parameter(const QString& name) name:`%1`").arg(name));

    for (size_t idx = 0; idx < m_parameterslist.size(); idx++) {
        /*
        Log::debug(LOGMSG("idx:`%1`").arg(idx));
        Log::debug(LOGMSG("at(idx).name:`%1`").arg(m_parameterslist.at(idx).name));
        */
        if (ListOfInternalValue.size() == 0)
        {
            if (m_parameterslist.at(idx).name == name) {
                m_current_idx = idx;
                //Log::debug(LOGMSG("m_current_idx:`%1`").arg(m_current_idx));
                return true;
            }
        }
        else // if internal value to check index from {rom}.recalbox.conf/recalbox.conf/recalbox-boot.conf stored value
        {
            if (ListOfInternalValue.at(idx) == name) {
                m_current_idx = idx;
                //Log::debug(LOGMSG("m_current_idx:`%1`").arg(m_current_idx));
                return true;
            }
        }
    }
    //Log::debug(LOGMSG("ParametersList::select_parameter(const QString& name) / return false / index is set to 0"));
    //set index to 0 to have any value
    m_current_idx = 0;
    return false;
}

void ParametersList::save_selected_parameter()
{
    //Log::debug(LOGMSG("ParametersList::save_selected_parameter()"));
    const auto& value = m_parameterslist.at(m_current_idx);
    //Log::debug(LOGMSG("ParametersList::save_selected_parameter() - parameter value.name: `%1`").arg(value.name));
    //if (ListOfInternalValue.size() != 0) Log::debug(LOGMSG("ParametersList::save_selected_parameter() - parameter ListOfInternalValue.at(m_current_idx): `%1`").arg(ListOfInternalValue.at(m_current_idx)));

    //check in recalbox-boot.conf
    if(m_parameter.contains("boot.", Qt::CaseInsensitive))
    {
        QString ParameterBoot = m_parameter;
        ParameterBoot.replace(QString("boot."), QString(""));
        //write parameter in recalbox-boot.conf in all cases
        if (ListOfInternalValue.size() == 0) RecalboxBootConf::Instance().SetString(ParameterBoot.toUtf8().constData(), value.name.toUtf8().constData());
        //or internal value
        else RecalboxBootConf::Instance().SetString(ParameterBoot.toUtf8().constData(), ListOfInternalValue.at(m_current_idx).toUtf8().constData());
        //write recalbox-boot.conf immediately (but don't ask to reboot systematically ;-)
        RecalboxBootConf::Instance().Save();
    }
    //check in {rom}.recalbox.conf
    else if(m_parameter.contains("override.", Qt::CaseInsensitive))
    {
        QString ParameterOverride = m_parameter;
        ParameterOverride.replace(QString("override."), QString(""));
        //write parameter in {rom}.recalbox.conf in all cases
        if (ListOfInternalValue.size() == 0) RecalboxConfOverride::Instance().SetString(ParameterOverride.toUtf8().constData(), value.name.toUtf8().constData());
        //or internal value
        else RecalboxConfOverride::Instance().SetString(ParameterOverride.toUtf8().constData(), ListOfInternalValue.at(m_current_idx).toUtf8().constData());
        //Deactivate record saving
        //write {rom}.recalbox.conf immediately (but don't ask to reboot systematically ;-)
        //RecalboxConfOverride::Instance().Save();
    }
    else
    {
        //write parameter in recalbox.conf in all cases
        if (ListOfInternalValue.size() == 0) RecalboxConf::Instance().SetString(m_parameter.toUtf8().constData(), value.name.toUtf8().constData());
        //or internal value
        else RecalboxConf::Instance().SetString(m_parameter.toUtf8().constData(), ListOfInternalValue.at(m_current_idx).toUtf8().constData());
    }

    //Check m_parameter to manage specific case with specific management/action
    if(m_parameter == "audio.device")
    {
        //change audio device as selected
        std::string originalAudioDevice = RecalboxConf::Instance().GetAudioOuput();
        std::string fixedAudioDevice = AudioController::Instance().SetDefaultPlayback(originalAudioDevice);
    }
    else if(m_parameter == "audio.mode")
    {
        //change audio mode as selected
        if(ListOfInternalValue.at(m_current_idx) == "none")
        {
            AudioController::Instance().SetVolume(0);
        }
        else
        {
            AudioController::Instance().SetVolume(RecalboxConf::Instance().GetAudioVolume());
        }
    }
    else if (m_parameter == "system.kblayout")
    {
        /*Log::debug(LOGMSG("system.kblayout = %1").arg(value.name));
        ## set the keyboard layout (fr,en,de,us,es) */
        int exitcode = system(qPrintable(QStringLiteral("setxkbmap %1").arg(value.name)));
    }
}

void ParametersList::check_preferred_parameter(const QString& Parameter)
{
    /*
  //Log::debug(LOGMSG("void ParametersList::check_preferred_parameter(const QString& Parameter) Parameter:`%1`").arg(Parameter));
    to get first row as default value
    */
    QString DefaultValue = "";

    //to manage parameter managing inclusion or exclusion of any value from checklist
    if(!m_parameter.endsWith(".ignored")){
        if (ListOfInternalValue.size() == 0){
            for(int i = 0; i < int(m_parameterslist.size()) ; i++){
                if(DefaultValue != "") DefaultValue = DefaultValue + "|" + m_parameterslist.at(i).name;
                else DefaultValue = m_parameterslist.at(i).name;
            }
        }
        else {
            for(int i = 0; i < int(ListOfInternalValue.size()) ; i++){
                if(DefaultValue != "") DefaultValue = DefaultValue + "|" + ListOfInternalValue.at(i);
                else DefaultValue = ListOfInternalValue.at(i);

            }
        }
    }

    //Log::debug(LOGMSG("DefaultValue:`%1`").arg(DefaultValue));

    if(Parameter.contains("boot.", Qt::CaseInsensitive))
    {
        //check in recalbox-boot.conf
        QString ParameterBoot = Parameter;
        ParameterBoot.replace(QString("boot."), QString(""));
        if(RecalboxBootConf::Instance().HasKey(ParameterBoot.toUtf8().constData())){
            check_parameter(QString::fromStdString(RecalboxBootConf::Instance().AsString(ParameterBoot.toUtf8().constData(),"")));
        }
        else
        {
            check_parameter(QString::fromStdString(RecalboxBootConf::Instance().AsString(ParameterBoot.toUtf8().constData(),DefaultValue.toUtf8().constData())));
        }
    }
    else if(Parameter.contains("override.", Qt::CaseInsensitive))
    {
        //check in {rom}.recalbox.conf
        QString ParameterOverride = Parameter;
        ParameterOverride.replace(QString("override."), QString(""));
        if(RecalboxConfOverride::Instance().HasKey(ParameterOverride.toUtf8().constData())){
            check_parameter(QString::fromStdString(RecalboxConfOverride::Instance().AsString(ParameterOverride.toUtf8().constData(),"")));
        }
        else
        {
            check_parameter(QString::fromStdString(RecalboxConfOverride::Instance().AsString(ParameterOverride.toUtf8().constData(),
                                                                                             RecalboxConf::Instance().AsString(ParameterOverride.toUtf8().constData(),""))));
        }
    }
    else
    {
        //check in recalbox.conf
        //Log::debug(LOGMSG("check_parameter(QString::fromStdString(RecalboxConf::Instance().AsString(Parameter.toUtf8().constData(),DefaultValue.toUtf8().constData())));"));
        if(RecalboxConf::Instance().HasKey(Parameter.toUtf8().constData())){
            check_parameter(QString::fromStdString(RecalboxConf::Instance().AsString(Parameter.toUtf8().constData(),"")));
        }
        else
        {
            check_parameter(QString::fromStdString(RecalboxConf::Instance().AsString(Parameter.toUtf8().constData(),DefaultValue.toUtf8().constData())));
        }

    }
}

bool ParametersList::check_parameter(const QString& name)
{
    //Log::debug(LOGMSG("ParametersList::check_parameter(const QString& name) name:`%1`").arg(name));

    //clean checked values if needed
    ListOfCheckedValue.clear();
    m_current_checked = 0;

    for (size_t idx = 0; idx < m_parameterslist.size(); idx++) {
        /*
        Log::debug(LOGMSG("idx:`%1`").arg(idx));
        Log::debug(LOGMSG("at(idx).name:`%1`").arg(m_parameterslist.at(idx).name));
        */
        if (ListOfInternalValue.size() == 0)
        {
            //to manage parameter managing inclusion or exclusion of any value from checklist
            if((name.contains(m_parameterslist.at(idx).name) && !m_parameter.endsWith(".ignored")) ||
               (!name.contains(m_parameterslist.at(idx).name) &&  m_parameter.endsWith(".ignored"))){
                ListOfCheckedValue.append(true);
                m_current_checked = m_current_checked + 1;
            }
            else ListOfCheckedValue.append(false);
        }
        else // if internal value to check index from {rom}.recalbox.conf/recalbox.conf/recalbox-boot.conf stored value
        {
            //to manage parameter managing inclusion or exclusion of any value from checklist
            if((name.contains(ListOfInternalValue.at(idx)) && !m_parameter.endsWith(".ignored")) ||
               (!name.contains(ListOfInternalValue.at(idx)) &&  m_parameter.endsWith(".ignored"))){
                ListOfCheckedValue.append(true);
                m_current_checked = m_current_checked + 1;
            }
            else ListOfCheckedValue.append(false);
        }
    }
    //Log::debug(LOGMSG("ParametersList::check_parameter(const QString& name) / return false / index is set to 0"));
    //set index to 0 to have any value
    m_current_idx = 0;
    return true;
}

void ParametersList::save_checked_parameter(const bool checked)
{
    //set state of checked index
    ListOfCheckedValue[m_current_idx] = checked;
    m_current_checked = 0;

    //create string with delimiter "|"
    QString Value = "";

    if (ListOfInternalValue.size() == 0){
        for(int i = 0; i < int(m_parameterslist.size()) ; i++){
            //to manage parameter managing inclusion or exclusion of any value from checklist
            if((ListOfCheckedValue.at(i) == true  && !m_parameter.endsWith(".ignored")) ||
               (ListOfCheckedValue.at(i) == false && m_parameter.endsWith(".ignored"))){
                if(Value != "") Value = Value + "|" + m_parameterslist.at(i).name;
                else Value = m_parameterslist.at(i).name;
                if(ListOfCheckedValue.at(i) == true) m_current_checked = m_current_checked + 1;
            }
        }
    }
    else {
        for(int i = 0; i < int(ListOfInternalValue.size()) ; i++){
            //to manage parameter managing inclusion or exclusion of any value from checklist
            if((ListOfCheckedValue.at(i) == true  && !m_parameter.endsWith(".ignored")) ||
                (ListOfCheckedValue.at(i) == false && m_parameter.endsWith(".ignored"))){
                if(Value != "") Value = Value + "|" + ListOfInternalValue.at(i);
                else Value = ListOfInternalValue.at(i);
                if(ListOfCheckedValue.at(i) == true) m_current_checked = m_current_checked + 1;
            }
        }
    }

    //check in recalbox-boot.conf
    if(m_parameter.contains("boot.", Qt::CaseInsensitive))
    {
        QString ParameterBoot = m_parameter;
        ParameterBoot.replace(QString("boot."), QString(""));
        //write parameter in recalbox-boot.conf in all cases
        RecalboxBootConf::Instance().SetString(ParameterBoot.toUtf8().constData(), Value.toUtf8().constData());
        //write recalbox-boot.conf immediately (but don't ask to reboot systematically ;-)
        RecalboxBootConf::Instance().Save();
    }
    //check in {rom}.recalbox.conf
    else if(m_parameter.contains("override.", Qt::CaseInsensitive))
    {
        QString ParameterOverride = m_parameter;
        ParameterOverride.replace(QString("override."), QString(""));
        //write parameter in {rom}.recalbox.conf in all cases
        RecalboxConfOverride::Instance().SetString(ParameterOverride.toUtf8().constData(), Value.toUtf8().constData());
        //Deactivate record saving
        //write {rom}.recalbox.conf immediately (but don't ask to reboot systematically ;-)
        //RecalboxConfOverride::Instance().Save();
    }
    else
    {
        //write parameter in recalbox.conf in all cases
        RecalboxConf::Instance().SetString(m_parameter.toUtf8().constData(), Value.toUtf8().constData());
    }
}

int ParametersList::rowCount(const QModelIndex& parent) const
{
    if (parent.isValid())
        return 0;

    return static_cast<int>(m_parameterslist.size());
}

QVariant ParametersList::data(const QModelIndex& index, int role) const
{
    if (!index.isValid() || rowCount() <= index.row())
        return {};

    const auto& parameter = m_parameterslist.at(static_cast<size_t>(index.row()));
    switch (role) {
    case Roles::Name:
        return parameter.name;
    case Roles::Picture:
        return parameter.picture;
    default:
        return {};
    }
}

QVariant ParametersList::get(int row, const QString& roleName) const
{
    if (row < 0 || row >= rowCount()) {
        return QVariant();
    }

    QModelIndex index = this->index(row);

    // Find the role ID from the role name
    QHash<int, QByteArray> roles = roleNames();
    int role = -1;
    for (auto it = roles.constBegin(); it != roles.constEnd(); ++it) {
        if (it.value() == roleName.toUtf8()) {
            role = it.key();
            break;
        }
    }

    if (role != -1) {
        return data(index, role);
    }

    return QVariant();
}

void ParametersList::setCurrentIndexChecked(bool checked)
{
    // save
    save_checked_parameter(checked);
    //Log::debug(LOGMSG("emit checkedChanged();"));
    emit checkedChanged();
}

void ParametersList::setCurrentIndex(int idx_int)
{
    //Log::warning(LOGMSG("ParametersList::setCurrentIndex(int idx_int) : m_current_idx = %1").arg(m_current_idx));
    const auto idx = static_cast<size_t>(idx_int);

    // verify
    if (idx == m_current_idx)
        return;

    if (m_parameterslist.size() <= idx) {
        Log::warning(LOGMSG("Invalid parameter index #%1").arg(idx));
        return;
    }
    // save
    m_current_idx = idx;
    save_selected_parameter();
    //Log::debug(LOGMSG("emit parameterChanged();"));
    emit parameterChanged();
}

QString ParametersList::currentNameChecked(const QString& Parameter) {

    //Log::debug(LOGMSG("QString ParametersList::currentNameChecked(const QString& Parameter) - parameter: `%1`").arg(Parameter));
    QStringList EmptyQStringList;
    if (m_parameter != Parameter)
    {
        //Log::debug(LOGMSG("m_parameter != Parameter"));
        //to signal refresh of model's data
        emit QAbstractItemModel::beginResetModel();
        m_parameter = Parameter;
        m_parameterslist = find_available_parameterslist(Parameter,"",EmptyQStringList);
        check_preferred_parameter(Parameter);
        //to signal end of model's data
        emit QAbstractItemModel::endResetModel();
    }
    else{
        check_preferred_parameter(Parameter);
    }
    return QString::number(m_current_checked) + "/" + QString::number(m_parameterslist.size()) + " " + QObject::tr("selected");
}

QList<bool> ParametersList::isChecked() {
    return ListOfCheckedValue;
}

QString ParametersList::currentName(const QString& Parameter, const QString& InternalName) {

    //Log::debug(LOGMSG("QString ParametersList::currentName(const QString& Parameter) - parameter: `%1`").arg(Parameter));

    if (m_parameter != Parameter)
    {
        //to signal refresh of model's data
        emit QAbstractItemModel::beginResetModel();
        m_parameter = Parameter;
        QStringList EmptyQStringList;
        m_parameterslist = find_available_parameterslist(Parameter,"",EmptyQStringList);
        /*for(int i = 0; i < int(m_parameterslist.size()); i++){
            Log::debug(LOGMSG("m_parameterslist.at(%2).name `%1`").arg(m_parameterslist.at(i).name,QString::number(i)));
            Log::debug(LOGMSG("m_parameterslist.at(%2).picture `%1`").arg(m_parameterslist.at(i).picture,QString::number(i)));
        }*/
        select_preferred_parameter(Parameter);
        //to signal end of model's data
        emit QAbstractItemModel::endResetModel();
    }
    //if added to check if InternalName changed finally especially for value change from recalbox.conf and using HTTP API
    if(InternalName != ""){
        //need to reset from InternalName as comming from recalox.conf
        for(int i = 0; i < ListOfInternalValue.count(); i++) {
            if(ListOfInternalValue.at(i) == InternalName){
                m_current_idx = i;
                break;
            }
        }
    }
    //Log::debug(LOGMSG("return m_parameterslist.at(m_current_idx).name: `%1`").arg(m_parameterslist.at(m_current_idx).name));
    return m_parameterslist.at(m_current_idx).name;
}

QString ParametersList::currentInternalName(const QString& Parameter) {

    //Log::debug(LOGMSG("QString ParametersList::currentName(const QString& Parameter) - parameter: `%1`").arg(Parameter));

    if (m_parameter != Parameter)
    {
        //to signal refresh of model's data
        emit QAbstractItemModel::beginResetModel();
        m_parameter = Parameter;
        QStringList EmptyQStringList;
        m_parameterslist = find_available_parameterslist(Parameter,"",EmptyQStringList);
        select_preferred_parameter(Parameter);
        //to signal end of model's data
        emit QAbstractItemModel::endResetModel();
    }
    if(ListOfInternalValue.length() >=1)
        return ListOfInternalValue.at(m_current_idx);
    else
        return "";
}

QString ParametersList::currentNameFromSystem (const QString& Parameter, const QString& SysCommand, const QStringList& SysOptions) {

    //Log::debug(LOGMSG("QString ParametersList::currentNameFromSystem (const QString& Parameter, const QString& SysCommand, const QStringList& SysOptions) - parameter: `%1` - SysCommand: `%2` - SysOptions: TODO ").arg(Parameter,SysCommand));

    if (m_parameter != Parameter)
    {
        //to signal refresh of model's data
        emit QAbstractItemModel::beginResetModel();
        m_parameter = Parameter;
        m_parameterslist = find_available_parameterslist(Parameter, SysCommand, SysOptions);
        select_preferred_parameter(Parameter);
        //to signal end of model's data
        emit QAbstractItemModel::endResetModel();
    }
    return m_parameterslist.at(m_current_idx).name;
}



} // namespace model
