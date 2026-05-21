#!/usr/bin/env python3
"""Generate Bloom.xcodeproj/project.pbxproj for the Bloom SwiftUI app."""
import os, sys

ROOT = "/Users/Prajakta.Patil/PsApps/Bloom"
BLOOM = os.path.join(ROOT, "Bloom")

# Folder layout: list of (group_path, [files...]) — keeps insertion order
FOLDER_TREE = [
    ("",                ["BloomApp.swift"]),
    ("Models",          ["Exercise.swift", "WorkoutDay.swift",
                          "WorkoutSession.swift", "UserPreferences.swift"]),
    ("Theme",           ["Theme.swift"]),
    ("Components",      ["ProgressRing.swift", "SectionHeader.swift",
                          "PrimaryButton.swift", "ExerciseRow.swift",
                          "StreakBadge.swift", "CalendarHeatmap.swift"]),
    ("Persistence",     ["AppContainer.swift", "SeedData.swift", "BackupService.swift", "AutoBackup.swift"]),
    ("ViewModels",      ["StatsCalculator.swift", "WorkoutSessionStore.swift", "MixWorkoutBuilder.swift"]),
    ("Views/Onboarding",["OnboardingView.swift"]),
    ("Views/Dashboard", ["DashboardView.swift"]),
    ("Views/Workouts",  ["WorkoutPlansView.swift", "WorkoutDetailView.swift",
                          "ActiveWorkoutView.swift", "MixWorkoutSheet.swift"]),
    ("Views/Library",   ["ExerciseLibraryView.swift"]),
    ("Views/History",   ["HistoryView.swift"]),
    ("Views/Notes",     ["NotesMoodView.swift"]),
    ("Views/Settings",  ["SettingsView.swift"]),
]

# Asset catalogs (resources, folder refs)
ASSET_PATHS = [
    "Resources/Assets.xcassets",
    "Preview Content/Preview Assets.xcassets",
]

# ─── Generate stable 24-char hex UUIDs ───────────────────────────────────────

def uid(prefix, n):
    """Return a 24-char hex-only uuid like FF000000000000000000NNNN."""
    return f"{prefix}{n:020X}"

# Special UUIDs
PROJECT_OBJ     = "AB000000000000000000A001"
MAIN_GROUP      = "AB000000000000000000A002"
PRODUCTS_GROUP  = "AB000000000000000000A003"
BLOOM_GROUP     = "AB000000000000000000A004"
APP_PRODUCT     = "AB000000000000000000A005"
TARGET          = "AB000000000000000000A006"
SOURCES_PHASE   = "AB000000000000000000A007"
RESOURCES_PHASE = "AB000000000000000000A008"
FRAMEWORKS_PH   = "AB000000000000000000A009"
PROJ_CFG_LIST   = "AB00000000000000000A000A"
TARG_CFG_LIST   = "AB00000000000000000A000B"
PROJ_DBG        = "AB00000000000000000A000C"
PROJ_REL        = "AB00000000000000000A000D"
TARG_DBG        = "AB00000000000000000A000E"
TARG_REL        = "AB00000000000000000A000F"

# Build registry of files & groups
file_refs   = {}   # path -> {uuid, build_uuid, kind, name}
group_refs  = {}   # group_path -> {uuid, name, children, path}

file_counter, build_counter, group_counter = 1, 1, 1

def new_file_uuid():
    global file_counter
    u = uid("FA", file_counter); file_counter += 1; return u

def new_build_uuid():
    global build_counter
    u = uid("BA", build_counter); build_counter += 1; return u

def new_group_uuid():
    global group_counter
    u = uid("CA", group_counter); group_counter += 1; return u

def ensure_group(path):
    """Walk path, ensuring each intermediate group exists. Returns leaf group dict."""
    if path == "":
        return group_refs[""]
    parts = path.split("/")
    cur_path = ""
    parent = group_refs[""]
    for p in parts:
        cur_path = (cur_path + "/" + p) if cur_path else p
        if cur_path not in group_refs:
            g = {
                "uuid": new_group_uuid(),
                "name": p,
                "path": p,
                "children": [],
                "parent": parent,
            }
            group_refs[cur_path] = g
            parent["children"].append(("group", g["uuid"], cur_path))
        parent = group_refs[cur_path]
    return group_refs[path]

# Root Bloom group
group_refs[""] = {
    "uuid": BLOOM_GROUP,
    "name": "Bloom",
    "path": "Bloom",
    "children": [],
    "parent": None,
}

# Register all swift files
for group_path, files in FOLDER_TREE:
    g = ensure_group(group_path)
    for fname in files:
        rel = os.path.join(group_path, fname) if group_path else fname
        full = os.path.join(BLOOM, rel)
        if not os.path.isfile(full):
            print(f"WARNING: missing file {full}", file=sys.stderr)
        f = {
            "uuid": new_file_uuid(),
            "build_uuid": new_build_uuid(),
            "name": fname,
            "path": fname,
            "kind": "sourcecode.swift",
            "buildable": True,
        }
        file_refs[rel] = f
        g["children"].append(("file", f["uuid"], rel))

# Register asset catalogs
for ap in ASSET_PATHS:
    folder, fname = os.path.split(ap)
    g = ensure_group(folder) if folder else group_refs[""]
    f = {
        "uuid": new_file_uuid(),
        "build_uuid": new_build_uuid(),
        "name": fname,
        "path": fname,
        "kind": "folder.assetcatalog",
        "buildable": False,   # added to resources phase
    }
    file_refs[ap] = f
    g["children"].append(("file", f["uuid"], ap))

# ─── Build the pbxproj string ───────────────────────────────────────────────

L = []
L.append("// !$*UTF8*$!")
L.append("{")
L.append("\tarchiveVersion = 1;")
L.append("\tclasses = {")
L.append("\t};")
L.append("\tobjectVersion = 56;")
L.append("\tobjects = {")
L.append("")

# PBXBuildFile section — sources
L.append("/* Begin PBXBuildFile section */")
for path, f in file_refs.items():
    L.append(f'\t\t{f["build_uuid"]} /* {f["name"]} in Sources */ = {{isa = PBXBuildFile; fileRef = {f["uuid"]} /* {f["name"]} */; }};')
L.append("/* End PBXBuildFile section */")
L.append("")

# PBXFileReference section
L.append("/* Begin PBXFileReference section */")
for path, f in file_refs.items():
    L.append(f'\t\t{f["uuid"]} /* {f["name"]} */ = {{isa = PBXFileReference; lastKnownFileType = {f["kind"]}; path = "{f["path"]}"; sourceTree = "<group>"; }};')
# The app product
L.append(f'\t\t{APP_PRODUCT} /* Bloom.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = Bloom.app; sourceTree = BUILT_PRODUCTS_DIR; }};')
L.append("/* End PBXFileReference section */")
L.append("")

# PBXFrameworksBuildPhase
L.append("/* Begin PBXFrameworksBuildPhase section */")
L.append(f"\t\t{FRAMEWORKS_PH} /* Frameworks */ = {{")
L.append("\t\t\tisa = PBXFrameworksBuildPhase;")
L.append("\t\t\tbuildActionMask = 2147483647;")
L.append("\t\t\tfiles = (")
L.append("\t\t\t);")
L.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
L.append("\t\t};")
L.append("/* End PBXFrameworksBuildPhase section */")
L.append("")

# PBXGroup section
L.append("/* Begin PBXGroup section */")
# Main group
L.append(f"\t\t{MAIN_GROUP} = {{")
L.append("\t\t\tisa = PBXGroup;")
L.append("\t\t\tchildren = (")
L.append(f"\t\t\t\t{BLOOM_GROUP} /* Bloom */,")
L.append(f"\t\t\t\t{PRODUCTS_GROUP} /* Products */,")
L.append("\t\t\t);")
L.append("\t\t\tsourceTree = \"<group>\";")
L.append("\t\t};")

# Products group
L.append(f"\t\t{PRODUCTS_GROUP} /* Products */ = {{")
L.append("\t\t\tisa = PBXGroup;")
L.append("\t\t\tchildren = (")
L.append(f"\t\t\t\t{APP_PRODUCT} /* Bloom.app */,")
L.append("\t\t\t);")
L.append("\t\t\tname = Products;")
L.append("\t\t\tsourceTree = \"<group>\";")
L.append("\t\t};")

# Each group (Bloom root + nested)
def emit_group(path, g):
    L.append(f"\t\t{g['uuid']} /* {g['name']} */ = {{")
    L.append("\t\t\tisa = PBXGroup;")
    L.append("\t\t\tchildren = (")
    for kind, child_uuid, child_path in g["children"]:
        if kind == "file":
            name = file_refs[child_path]["name"]
            L.append(f"\t\t\t\t{child_uuid} /* {name} */,")
        else:
            name = group_refs[child_path]["name"]
            L.append(f"\t\t\t\t{child_uuid} /* {name} */,")
    L.append("\t\t\t);")
    if path == "":
        L.append("\t\t\tpath = Bloom;")
    else:
        L.append(f"\t\t\tpath = \"{g['path']}\";")
    L.append("\t\t\tsourceTree = \"<group>\";")
    L.append("\t\t};")

for path, g in group_refs.items():
    emit_group(path, g)
L.append("/* End PBXGroup section */")
L.append("")

# PBXNativeTarget
L.append("/* Begin PBXNativeTarget section */")
L.append(f"\t\t{TARGET} /* Bloom */ = {{")
L.append("\t\t\tisa = PBXNativeTarget;")
L.append(f"\t\t\tbuildConfigurationList = {TARG_CFG_LIST} /* Build configuration list for PBXNativeTarget \"Bloom\" */;")
L.append("\t\t\tbuildPhases = (")
L.append(f"\t\t\t\t{SOURCES_PHASE} /* Sources */,")
L.append(f"\t\t\t\t{FRAMEWORKS_PH} /* Frameworks */,")
L.append(f"\t\t\t\t{RESOURCES_PHASE} /* Resources */,")
L.append("\t\t\t);")
L.append("\t\t\tbuildRules = (")
L.append("\t\t\t);")
L.append("\t\t\tdependencies = (")
L.append("\t\t\t);")
L.append("\t\t\tname = Bloom;")
L.append("\t\t\tproductName = Bloom;")
L.append(f"\t\t\tproductReference = {APP_PRODUCT} /* Bloom.app */;")
L.append("\t\t\tproductType = \"com.apple.product-type.application\";")
L.append("\t\t};")
L.append("/* End PBXNativeTarget section */")
L.append("")

# PBXProject
L.append("/* Begin PBXProject section */")
L.append(f"\t\t{PROJECT_OBJ} /* Project object */ = {{")
L.append("\t\t\tisa = PBXProject;")
L.append("\t\t\tattributes = {")
L.append("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
L.append("\t\t\t\tLastSwiftUpdateCheck = 1500;")
L.append("\t\t\t\tLastUpgradeCheck = 1500;")
L.append("\t\t\t\tTargetAttributes = {")
L.append(f"\t\t\t\t\t{TARGET} = {{")
L.append("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
L.append("\t\t\t\t\t};")
L.append("\t\t\t\t};")
L.append("\t\t\t};")
L.append(f"\t\t\tbuildConfigurationList = {PROJ_CFG_LIST} /* Build configuration list for PBXProject */;")
L.append("\t\t\tcompatibilityVersion = \"Xcode 14.0\";")
L.append("\t\t\tdevelopmentRegion = en;")
L.append("\t\t\thasScannedForEncodings = 0;")
L.append("\t\t\tknownRegions = (")
L.append("\t\t\t\ten,")
L.append("\t\t\t\tBase,")
L.append("\t\t\t);")
L.append(f"\t\t\tmainGroup = {MAIN_GROUP};")
L.append(f"\t\t\tproductRefGroup = {PRODUCTS_GROUP} /* Products */;")
L.append("\t\t\tprojectDirPath = \"\";")
L.append("\t\t\tprojectRoot = \"\";")
L.append("\t\t\ttargets = (")
L.append(f"\t\t\t\t{TARGET} /* Bloom */,")
L.append("\t\t\t);")
L.append("\t\t};")
L.append("/* End PBXProject section */")
L.append("")

# PBXResourcesBuildPhase
L.append("/* Begin PBXResourcesBuildPhase section */")
L.append(f"\t\t{RESOURCES_PHASE} /* Resources */ = {{")
L.append("\t\t\tisa = PBXResourcesBuildPhase;")
L.append("\t\t\tbuildActionMask = 2147483647;")
L.append("\t\t\tfiles = (")
for path, f in file_refs.items():
    if not f["buildable"]:
        L.append(f"\t\t\t\t{f['build_uuid']} /* {f['name']} in Resources */,")
L.append("\t\t\t);")
L.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
L.append("\t\t};")
L.append("/* End PBXResourcesBuildPhase section */")
L.append("")

# PBXSourcesBuildPhase
L.append("/* Begin PBXSourcesBuildPhase section */")
L.append(f"\t\t{SOURCES_PHASE} /* Sources */ = {{")
L.append("\t\t\tisa = PBXSourcesBuildPhase;")
L.append("\t\t\tbuildActionMask = 2147483647;")
L.append("\t\t\tfiles = (")
for path, f in file_refs.items():
    if f["buildable"]:
        L.append(f"\t\t\t\t{f['build_uuid']} /* {f['name']} in Sources */,")
L.append("\t\t\t);")
L.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
L.append("\t\t};")
L.append("/* End PBXSourcesBuildPhase section */")
L.append("")

# XCBuildConfiguration
def common_settings():
    return [
        "\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;",
        "\t\t\t\tASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES;",
        "\t\t\t\tCLANG_ANALYZER_NONNULL = YES;",
        "\t\t\t\tCLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;",
        "\t\t\t\tCLANG_CXX_LANGUAGE_STANDARD = \"gnu++20\";",
        "\t\t\t\tCLANG_ENABLE_MODULES = YES;",
        "\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;",
        "\t\t\t\tCLANG_ENABLE_OBJC_WEAK = YES;",
        "\t\t\t\tCLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;",
        "\t\t\t\tCLANG_WARN_BOOL_CONVERSION = YES;",
        "\t\t\t\tCLANG_WARN_COMMA = YES;",
        "\t\t\t\tCLANG_WARN_CONSTANT_CONVERSION = YES;",
        "\t\t\t\tCLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;",
        "\t\t\t\tCLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;",
        "\t\t\t\tCLANG_WARN_DOCUMENTATION_COMMENTS = YES;",
        "\t\t\t\tCLANG_WARN_EMPTY_BODY = YES;",
        "\t\t\t\tCLANG_WARN_ENUM_CONVERSION = YES;",
        "\t\t\t\tCLANG_WARN_INFINITE_RECURSION = YES;",
        "\t\t\t\tCLANG_WARN_INT_CONVERSION = YES;",
        "\t\t\t\tCLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;",
        "\t\t\t\tCLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;",
        "\t\t\t\tCLANG_WARN_OBJC_LITERAL_CONVERSION = YES;",
        "\t\t\t\tCLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;",
        "\t\t\t\tCLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;",
        "\t\t\t\tCLANG_WARN_RANGE_LOOP_ANALYSIS = YES;",
        "\t\t\t\tCLANG_WARN_STRICT_PROTOTYPES = YES;",
        "\t\t\t\tCLANG_WARN_SUSPICIOUS_MOVE = YES;",
        "\t\t\t\tCLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;",
        "\t\t\t\tCLANG_WARN_UNREACHABLE_CODE = YES;",
        "\t\t\t\tCLANG_WARN__DUPLICATE_METHOD_MATCH = YES;",
        "\t\t\t\tCOPY_PHASE_STRIP = NO;",
        "\t\t\t\tDEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\";",
        "\t\t\t\tENABLE_NS_ASSERTIONS = NO;",
        "\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;",
        "\t\t\t\tENABLE_USER_SCRIPT_SANDBOXING = YES;",
        "\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;",
        "\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;",
        "\t\t\t\tGCC_WARN_64_TO_32_BIT_CONVERSION = YES;",
        "\t\t\t\tGCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;",
        "\t\t\t\tGCC_WARN_UNDECLARED_SELECTOR = YES;",
        "\t\t\t\tGCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;",
        "\t\t\t\tGCC_WARN_UNUSED_FUNCTION = YES;",
        "\t\t\t\tGCC_WARN_UNUSED_VARIABLE = YES;",
        "\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;",
        "\t\t\t\tLOCALIZATION_PREFERS_STRING_CATALOGS = YES;",
        "\t\t\t\tMTL_FAST_MATH = YES;",
        "\t\t\t\tSDKROOT = iphoneos;",
        "\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;",
        "\t\t\t\tSWIFT_VERSION = 5.0;",
        "\t\t\t\tTARGETED_DEVICE_FAMILY = \"1,2\";",
    ]

def target_settings():
    return [
        "\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;",
        "\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;",
        "\t\t\t\tCODE_SIGN_STYLE = Automatic;",
        "\t\t\t\tCURRENT_PROJECT_VERSION = 1;",
        "\t\t\t\tDEVELOPMENT_TEAM = BYYVP5ZL2Q;",
        "\t\t\t\tDEVELOPMENT_ASSET_PATHS = \"\\\"Bloom/Preview Content/Preview Assets.xcassets\\\"\";",
        "\t\t\t\tENABLE_PREVIEWS = YES;",
        "\t\t\t\tGENERATE_INFOPLIST_FILE = YES;",
        "\t\t\t\tINFOPLIST_KEY_CFBundleDisplayName = \"P'sGym!\";",
        "\t\t\t\tINFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;",
        "\t\t\t\tINFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;",
        "\t\t\t\tINFOPLIST_KEY_UILaunchScreen_Generation = YES;",
        "\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations_iPad = \"UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight\";",
        "\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = \"UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight\";",
        "\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (",
        "\t\t\t\t\t\"$(inherited)\",",
        "\t\t\t\t\t\"@executable_path/Frameworks\",",
        "\t\t\t\t);",
        "\t\t\t\tMARKETING_VERSION = 1.0;",
        "\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.prajakta.bloom;",
        "\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";",
        "\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;",
        "\t\t\t\tSWIFT_VERSION = 5.0;",
        "\t\t\t\tTARGETED_DEVICE_FAMILY = \"1,2\";",
    ]

L.append("/* Begin XCBuildConfiguration section */")

# Project Debug
L.append(f"\t\t{PROJ_DBG} /* Debug */ = {{")
L.append("\t\t\tisa = XCBuildConfiguration;")
L.append("\t\t\tbuildSettings = {")
for s in common_settings(): L.append(s)
L.append("\t\t\t\tENABLE_TESTABILITY = YES;")
L.append("\t\t\t\tGCC_DYNAMIC_NO_PIC = NO;")
L.append("\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;")
L.append("\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = (\"DEBUG=1\",\"$(inherited)\");")
L.append("\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;")
L.append("\t\t\t\tONLY_ACTIVE_ARCH = YES;")
L.append("\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = \"DEBUG $(inherited)\";")
L.append("\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";")
L.append("\t\t\t};")
L.append("\t\t\tname = Debug;")
L.append("\t\t};")

# Project Release
L.append(f"\t\t{PROJ_REL} /* Release */ = {{")
L.append("\t\t\tisa = XCBuildConfiguration;")
L.append("\t\t\tbuildSettings = {")
for s in common_settings(): L.append(s)
L.append("\t\t\t\tENABLE_NS_ASSERTIONS = NO;")
L.append("\t\t\t\tGCC_OPTIMIZATION_LEVEL = s;")
L.append("\t\t\t\tMTL_ENABLE_DEBUG_INFO = NO;")
L.append("\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;")
L.append("\t\t\t\tVALIDATE_PRODUCT = YES;")
L.append("\t\t\t};")
L.append("\t\t\tname = Release;")
L.append("\t\t};")

# Target Debug
L.append(f"\t\t{TARG_DBG} /* Debug */ = {{")
L.append("\t\t\tisa = XCBuildConfiguration;")
L.append("\t\t\tbuildSettings = {")
for s in target_settings(): L.append(s)
L.append("\t\t\t};")
L.append("\t\t\tname = Debug;")
L.append("\t\t};")

# Target Release
L.append(f"\t\t{TARG_REL} /* Release */ = {{")
L.append("\t\t\tisa = XCBuildConfiguration;")
L.append("\t\t\tbuildSettings = {")
for s in target_settings(): L.append(s)
L.append("\t\t\t};")
L.append("\t\t\tname = Release;")
L.append("\t\t};")

L.append("/* End XCBuildConfiguration section */")
L.append("")

# XCConfigurationList
L.append("/* Begin XCConfigurationList section */")
L.append(f"\t\t{PROJ_CFG_LIST} /* Build configuration list for PBXProject */ = {{")
L.append("\t\t\tisa = XCConfigurationList;")
L.append("\t\t\tbuildConfigurations = (")
L.append(f"\t\t\t\t{PROJ_DBG} /* Debug */,")
L.append(f"\t\t\t\t{PROJ_REL} /* Release */,")
L.append("\t\t\t);")
L.append("\t\t\tdefaultConfigurationIsVisible = 0;")
L.append("\t\t\tdefaultConfigurationName = Release;")
L.append("\t\t};")
L.append(f"\t\t{TARG_CFG_LIST} /* Build configuration list for PBXNativeTarget \"Bloom\" */ = {{")
L.append("\t\t\tisa = XCConfigurationList;")
L.append("\t\t\tbuildConfigurations = (")
L.append(f"\t\t\t\t{TARG_DBG} /* Debug */,")
L.append(f"\t\t\t\t{TARG_REL} /* Release */,")
L.append("\t\t\t);")
L.append("\t\t\tdefaultConfigurationIsVisible = 0;")
L.append("\t\t\tdefaultConfigurationName = Release;")
L.append("\t\t};")
L.append("/* End XCConfigurationList section */")
L.append("")

L.append("\t};")
L.append(f"\trootObject = {PROJECT_OBJ} /* Project object */;")
L.append("}")

# Write the file
xcodeproj_dir = os.path.join(ROOT, "Bloom.xcodeproj")
os.makedirs(xcodeproj_dir, exist_ok=True)
out_path = os.path.join(xcodeproj_dir, "project.pbxproj")
with open(out_path, "w") as f:
    f.write("\n".join(L) + "\n")
print(f"Wrote {out_path}")
print(f"  Files: {len(file_refs)}  Groups: {len(group_refs)}")
