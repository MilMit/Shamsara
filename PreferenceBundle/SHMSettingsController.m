#import <UIKit/UIKit.h>
#import <Preferences/PSViewController.h>
#import <objc/message.h>
#import <sys/utsname.h>
#import "../Core/Preferences/SHMPreferences.h"
#import "../Core/Formatting/SHMFormat.h"
#import "../Holidays/SHMHolidays.h"
#import "../UI/CalendarView/SHMCalendarView.h"
#import "../Hooks/Compatibility/SHMRuntime.h"

@interface SHMSettingsController : PSViewController <UITableViewDataSource, UITableViewDelegate, UIDocumentPickerDelegate>
@property(nonatomic) UITableView *table;
@property(nonatomic) NSArray<NSDictionary *> *sections;
@property(nonatomic) NSString *module;
@property(nonatomic) NSString *importType;
@property(nonatomic) NSArray<NSDictionary *> *installedApps;
@end

@implementation SHMSettingsController
- (NSString *)localized:(NSString *)key { return SHMLocal(key, SHMPreferences.settings[@"language"]); }
- (NSDictionary *)row:(NSString *)title key:(NSString *)key type:(NSString *)type {
    return @{@"title":title, @"key":key, @"type":type};
}
- (NSDictionary *)choice:(NSString *)title key:(NSString *)key values:(NSArray *)values labels:(NSArray *)labels {
    return @{@"title":title, @"key":key, @"type":@"choice", @"values":values, @"labels":labels};
}
- (NSDictionary *)section:(NSString *)title rows:(NSArray *)rows {
    return @{@"title":title, @"rows":rows};
}
- (NSDictionary *)mode:(NSString *)key {
    if (self.module) return [self choice:@"Calendar mode" key:key values:@[@(-1),@0,@1,@2,@3,@4,@6]
        labels:@[@"Inherit",@"Original",@"Persian",@"Gregorian",@"Persian then Gregorian",
                 @"Gregorian then Persian",@"Custom"]];
    return [self choice:@"Calendar mode" key:key values:@[@0,@1,@2,@3,@4,@5,@6]
        labels:@[@"Original",@"Persian",@"Gregorian",@"Persian then Gregorian",@"Gregorian then Persian",
                 @"Per application",@"Custom"]];
}
- (NSDictionary *)digits:(NSString *)key {
    return self.module ? [self choice:@"Digits" key:key values:@[@(-1),@0,@1,@2]
        labels:@[@"Inherit",@"Latin",@"Persian",@"Arabic-Indic"]] :
        [self choice:@"Digits" key:key values:@[@0,@1,@2] labels:@[@"Latin",@"Persian",@"Arabic-Indic"]];
}
- (void)rebuild {
    if (self.installedApps) {
        self.sections = @[[self section:@"Installed applications" rows:self.installedApps]];
    } else if (self.module) {
        NSString *prefix = [@"moduleOptions." stringByAppendingString:self.module];
        self.sections = @[[self section:@"Display" rows:@[
            [self row:@"Enabled" key:[@"modules." stringByAppendingString:self.module] type:@"switch"],
            [self mode:[prefix stringByAppendingString:@".mode"]],
            [self digits:[prefix stringByAppendingString:@".digits"]]
        ]]];
    } else {
        self.sections = @[
            [self section:@"General" rows:@[
                [self row:@"Enable Shamsara" key:@"enabled" type:@"switch"],
                [self row:@"Enable all supported screens" key:@"enableAll" type:@"action"],
                [self row:@"Show Persian in iOS Calendar Format" key:@"nativeCalendarOption" type:@"switch"],
                [self mode:@"mode"],
                [self choice:@"Language" key:@"language" values:@[@"en",@"fa"] labels:@[@"English",@"فارسی"]],
                [self digits:@"digits"],
                [self choice:@"Week starts on" key:@"firstWeekday" values:@[@7,@1,@2,@3,@4,@5,@6]
                    labels:@[@"Saturday",@"Sunday",@"Monday",@"Tuesday",@"Wednesday",@"Thursday",@"Friday"]],
                [self row:@"Weekend days" key:@"weekend" type:@"action"],
                [self row:@"Tehran display time zone" key:@"tehran" type:@"switch"],
                [self row:@"24-hour time preview" key:@"time24" type:@"switch"],
                [self row:@"Preview" key:@"preview" type:@"info"]
            ]],
            [self section:@"System Interface" rows:@[
                [self row:@"Lock Screen" key:@"lock" type:@"module"],
                [self row:@"Status Bar" key:@"status" type:@"module"],
                [self row:@"Notification Center" key:@"notifications" type:@"module"],
                [self row:@"Today View" key:@"today" type:@"module"],
                [self row:@"Control Center" key:@"control" type:@"module"],
                [self row:@"Calendar icon" key:@"icon" type:@"info"]
            ]],
            [self section:@"Applications" rows:@[
                [self row:@"Calendar compatibility mode" key:@"calendar" type:@"module"],
                [self row:@"Reminders" key:@"reminders" type:@"module"],
                [self row:@"Safari" key:@"safari" type:@"module"],
                [self row:@"Messages" key:@"messages" type:@"module"],
                [self row:@"Phone" key:@"phone" type:@"module"],
                [self row:@"Photos" key:@"photos" type:@"module"],
                [self row:@"Files" key:@"files" type:@"module"],
                [self row:@"Open Persian calendar" key:@"openCalendar" type:@"action"],
                [self row:@"Installed applications" key:@"apps" type:@"action"],
                [self row:@"Application rules" key:@"rules" type:@"action"]
            ]],
            [self section:@"Holidays" rows:@[
                [self row:@"Show occasions" key:@"holidays" type:@"switch"],
                [self row:@"Official holidays" key:@"categories.official" type:@"switch"],
                [self row:@"National occasions" key:@"categories.national" type:@"switch"],
                [self row:@"Cultural occasions" key:@"categories.cultural" type:@"switch"],
                [self row:@"Religious occasions" key:@"categories.religious" type:@"switch"],
                [self row:@"Personal occasions" key:@"categories.personal" type:@"switch"],
                [self row:@"Import dataset" key:@"importHolidays" type:@"action"],
                [self row:@"Dataset version" key:@"dataset" type:@"info"]
            ]],
            [self section:@"Appearance" rows:@[
                [self row:@"Custom format" key:@"dateFormat" type:@"text"],
                [self row:@"Date separator" key:@"separator" type:@"text"],
                [self row:@"Lock Screen font size" key:@"fontSize" type:@"text"],
                [self row:@"Lock Screen color (RGB hex)" key:@"color" type:@"text"],
                [self choice:@"Lock Screen alignment" key:@"alignment" values:@[@0,@1,@2,@3]
                    labels:@[@"Automatic",@"Left",@"Center",@"Right"]],
                [self row:@"Compact Lock Screen date" key:@"compact" type:@"switch"],
                [self row:@"Status Bar weekday" key:@"showWeekday" type:@"switch"],
                [self row:@"Stack dual dates" key:@"dualStacked" type:@"switch"]
            ]],
            [self section:@"Diagnostics" rows:@[
                [self row:@"Device and compatibility" key:@"diagnostics" type:@"action"],
                [self row:@"Export diagnostic report" key:@"exportDiagnostics" type:@"action"]
            ]],
            [self section:@"Maintenance" rows:@[
                [self row:@"Emergency Safe Mode" key:@"emergency" type:@"switch"],
                [self row:@"Disable all modules" key:@"disable" type:@"action"],
                [self row:@"Export settings" key:@"export" type:@"action"],
                [self row:@"Import settings" key:@"import" type:@"action"],
                [self row:@"Reset settings" key:@"reset" type:@"action"],
                [self row:@"Uninstall guidance" key:@"uninstall" type:@"action"]
            ]],
            [self section:@"About" rows:@[
                [self row:@"Shamsara · شمسارا" key:@"version" type:@"info"],
                [self row:@"License" key:@"license" type:@"info"]
            ]]
        ];
    }
    self.view.semanticContentAttribute = [SHMPreferences.settings[@"language"] isEqual:@"fa"] ?
        UISemanticContentAttributeForceRightToLeft : UISemanticContentAttributeForceLeftToRight;
    [self.table reloadData];
}
- (void)loadView {
    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleGrouped];
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.rowHeight = UITableViewAutomaticDimension;
    self.table.estimatedRowHeight = 48;
    self.view = self.table;
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (!self.module && !self.installedApps) self.title = @"Shamsara";
    [self rebuild];
}
- (id)valueForSetting:(NSString *)key {
    id value = SHMPreferences.settings;
    for (NSString *part in [key componentsSeparatedByString:@"."]) value = value[part];
    return value;
}
- (void)show:(NSString *)title message:(NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"OK"] style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)save:(NSDictionary *)settings {
    NSError *error = nil;
    if (![SHMPreferences save:settings error:&error]) [self show:[self localized:@"Could not save"] message:error.localizedDescription];
    [self rebuild];
}
- (void)setSetting:(id)value key:(NSString *)key {
    NSMutableDictionary *settings = [SHMPreferences.settings mutableCopy];
    NSArray<NSString *> *parts = [key componentsSeparatedByString:@"."];
    NSMutableDictionary *target = settings;
    for (NSUInteger i = 0; i + 1 < parts.count; i++) {
        NSMutableDictionary *child = [target[parts[i]] mutableCopy] ?: [NSMutableDictionary dictionary];
        target[parts[i]] = child;
        target = child;
    }
    if (value) target[parts.lastObject] = value;
    else [target removeObjectForKey:parts.lastObject];
    [self save:settings];
}
- (NSString *)detailsFor:(NSString *)key {
    if ([key isEqual:@"preview"]) {
        NSMutableDictionary *settings = [SHMPreferences.settings mutableCopy];
        if (!SHMFormattedDate(NSDate.date, NSDate.date, settings, NO)) settings[@"mode"] = @(SHMCalendarPersian);
        return [NSString stringWithFormat:@"%@ · %@", SHMFormattedDate(NSDate.date, NSDate.date, settings, NO), SHMFormattedTime(NSDate.date, settings)];
    }
    NSDictionary *details = @{@"icon":@"Disabled for safety", @"apps":@"No verified adapters available",
        @"dataset":SHMHolidays.datasetVersion, @"version":@"1.0.4 · Release candidate", @"license":@"MIT"};
    return [self localized:details[key] ?: @""];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return self.sections.count; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self.sections[section][@"rows"] count];
}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return [self localized:self.sections[section][@"title"]];
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)index {
    NSDictionary *row = self.sections[index.section][@"rows"][index.row];
    NSString *type = row[@"type"];
    NSString *key = row[@"key"];
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    cell.textLabel.text = [self localized:row[@"title"]];
    cell.textLabel.numberOfLines = 0;
    cell.detailTextLabel.numberOfLines = 0;
    if ([type isEqual:@"switch"]) {
        UISwitch *toggle = [UISwitch new];
        toggle.on = [key isEqual:@"emergency"] ? SHMPreferences.emergencyEnabled : [[self valueForSetting:key] boolValue];
        toggle.accessibilityIdentifier = key;
        toggle.accessibilityLabel = cell.textLabel.text;
        [toggle addTarget:self action:@selector(toggle:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else if ([type isEqual:@"info"]) {
        cell.detailTextLabel.text = row[@"detail"] ?: [self detailsFor:key];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        if ([key isEqual:@"version"]) {
            NSString *path = @"/Library/PreferenceBundles/ShamsaraPrefs.bundle/icon.png";
            cell.imageView.image = [UIImage imageWithContentsOfFile:path];
        }
    } else {
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        if ([type isEqual:@"choice"]) {
            NSUInteger selected = [row[@"values"] indexOfObject:[self valueForSetting:key] ?: @(-1)];
            if (selected < [row[@"labels"] count]) cell.detailTextLabel.text = [self localized:row[@"labels"][selected]];
        } else if ([type isEqual:@"text"]) {
            cell.detailTextLabel.text = [[self valueForSetting:key] description];
        } else if ([type isEqual:@"module"]) {
            cell.detailTextLabel.text = row[@"detail"] ? [NSString stringWithFormat:@"%@ · %@", row[@"detail"],
                [self localized:[SHMPreferences.settings[@"modules"][key] boolValue] ? @"Enabled" : @"Disabled"]] :
                [self localized:[SHMPreferences.settings[@"modules"][key] boolValue] ? @"Enabled" : @"Disabled"];
        }
    }
    return cell;
}
- (void)toggle:(UISwitch *)toggle {
    NSString *key = toggle.accessibilityIdentifier;
    if ([key isEqual:@"emergency"]) {
        NSError *error = nil;
        if (![SHMPreferences setEmergency:toggle.on error:&error]) [self show:[self localized:@"Could not save"] message:error.localizedDescription];
        [self rebuild];
    } else {
        [self setSetting:@(toggle.on) key:key];
    }
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)index {
    [tableView deselectRowAtIndexPath:index animated:YES];
    NSDictionary *row = self.sections[index.section][@"rows"][index.row];
    NSString *key = row[@"key"], *type = row[@"type"];
    if ([type isEqual:@"module"]) {
        SHMSettingsController *controller = [SHMSettingsController new];
        controller.module = key;
        controller.title = [self localized:row[@"title"]];
        [self.navigationController pushViewController:controller animated:YES];
    } else if ([type isEqual:@"choice"]) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:[self localized:row[@"title"]]
            message:nil preferredStyle:UIAlertControllerStyleAlert];
        [row[@"values"] enumerateObjectsUsingBlock:^(id value, NSUInteger i, BOOL *stop) {
            [alert addAction:[UIAlertAction actionWithTitle:[self localized:row[@"labels"][i]] style:UIAlertActionStyleDefault
                handler:^(UIAlertAction *action) { [self setSetting:[value isEqual:@(-1)] ? nil : value key:key]; }]];
        }];
        [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"Cancel"] style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    } else if ([type isEqual:@"text"]) {
        [self edit:row];
    } else if ([type isEqual:@"action"]) {
        [self performAction:key anchor:[tableView cellForRowAtIndexPath:index]];
    }
}
- (void)edit:(NSDictionary *)row {
    NSString *key = row[@"key"];
    NSString *hint = [key isEqual:@"dateFormat"] ? @"{weekday} {month} {yyyy} {MM} {dd} {d} {gyyyy} {gMM} {gdd}" : nil;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:[self localized:row[@"title"]]
        message:hint preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.text = [[self valueForSetting:key] description]; }];
    [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"Cancel"] style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"Save"] style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *text = alert.textFields.firstObject.text ?: @"";
        id value = text;
        if ([key isEqual:@"fontSize"]) {
            NSScanner *scanner = [NSScanner scannerWithString:SHMNumber(text, SHMDigitsLatin)];
            NSInteger size;
            if (![scanner scanInteger:&size] || !scanner.isAtEnd || size < 0 || size > 32 || (size && size < 9)) {
                [self show:[self localized:@"Invalid value"] message:@"0, 9–32"];
                return;
            }
            value = @(size);
        }
        NSDictionary *normalized = [SHMPreferences validatedSettings:@{key:value}];
        if (![normalized[key] isEqual:value]) {
            [self show:[self localized:@"Invalid value"] message:hint];
            return;
        }
        [self setSetting:value key:key];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (NSString *)diagnostics {
    struct utsname name;
    uname(&name);
    NSDictionary *settings = SHMPreferences.settings;
    NSString *demo = SHMFormattedDate(NSDate.date, NSDate.date, @{@"mode":@1,@"language":@"en",@"digits":@0}, NO);
    BOOL hooker = [NSFileManager.defaultManager fileExistsAtPath:@"/usr/lib/libhooker.dylib"];
    NSArray *modules = [settings[@"modules"] allKeys];
    modules = [modules filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSString *module, NSDictionary *bindings) {
        return [SHMPreferences isEnabledForModule:module];
    }]];
    return [NSString stringWithFormat:@"Shamsara 1.0.4\niOS %@\nModel %s\nCPU %s\nlibhooker present: %@\n"
        @"Configured modules: %@\nEmergency marker: %@\nFoundation Persian sample: %@\nDataset: %@",
        UIDevice.currentDevice.systemVersion, name.machine,
#if defined(__arm64__)
        "arm64",
#else
        "other",
#endif
        hooker ? @"yes" : @"no", [modules componentsJoinedByString:@", "],
        SHMPreferences.emergencyEnabled ? @"yes" : @"no", demo, SHMHolidays.datasetVersion];
}
- (void)exportData:(NSData *)data file:(NSString *)file anchor:(UIView *)anchor {
    NSError *error = nil;
    NSURL *directory = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString] isDirectory:YES];
    if (![NSFileManager.defaultManager createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:&error]) {
        [self show:[self localized:@"Could not save"] message:error.localizedDescription];
        return;
    }
    NSURL *url = [directory URLByAppendingPathComponent:file];
    if (![data writeToURL:url options:NSDataWritingAtomic error:&error]) {
        [NSFileManager.defaultManager removeItemAtURL:directory error:NULL];
        [self show:[self localized:@"Could not save"] message:error.localizedDescription];
        return;
    }
    UIActivityViewController *activity = [[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil];
    activity.popoverPresentationController.sourceView = anchor ?: self.view;
    activity.popoverPresentationController.sourceRect = (anchor ?: self.view).bounds;
    activity.completionWithItemsHandler = ^(__unused UIActivityType type, __unused BOOL success, __unused NSArray *items, __unused NSError *failure) {
        [NSFileManager.defaultManager removeItemAtURL:directory error:NULL];
    };
    [self presentViewController:activity animated:YES completion:nil];
}
- (void)performAction:(NSString *)key anchor:(UIView *)anchor {
    if ([key isEqual:@"enableAll"]) {
        NSMutableDictionary *settings = [SHMPreferences.settings mutableCopy];
        NSMutableDictionary *modules = [settings[@"modules"] mutableCopy];
        for (NSString *module in modules.allKeys) modules[module] = @YES;
        settings[@"modules"] = modules;
        settings[@"enabled"] = @YES;
        settings[@"nativeCalendarOption"] = @YES;
        if ([settings[@"mode"] integerValue] == SHMCalendarOriginal ||
            [settings[@"mode"] integerValue] == SHMCalendarPerApplication) settings[@"mode"] = @(SHMCalendarPersian);
        [self save:settings];
    } else if ([key isEqual:@"openCalendar"]) {
        [self.navigationController pushViewController:[[SHMCalendarView alloc] initWithSettings:SHMPreferences.settings allowEvents:NO] animated:YES];
    } else if ([key isEqual:@"apps"]) {
        [self showInstalledApplications];
    } else if ([key isEqual:@"rules"]) {
        [self editRules];
    } else if ([key isEqual:@"diagnostics"]) {
        [self show:[self localized:@"Diagnostics"] message:self.diagnostics];
    } else if ([key isEqual:@"exportDiagnostics"]) {
        [self exportData:[self.diagnostics dataUsingEncoding:NSUTF8StringEncoding] file:@"shamsara-diagnostics.txt" anchor:anchor];
    } else if ([key isEqual:@"export"]) {
        NSData *data = [NSPropertyListSerialization dataWithPropertyList:SHMPreferences.settings
            format:NSPropertyListXMLFormat_v1_0 options:0 error:NULL];
        [self exportData:data file:@"shamsara-settings.plist" anchor:anchor];
    } else if ([key isEqual:@"import"] || [key isEqual:@"importHolidays"]) {
        self.importType = key;
        NSString *type = [key isEqual:@"import"] ? @"com.apple.property-list" : @"public.json";
        UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc]
            initWithDocumentTypes:@[type] inMode:UIDocumentPickerModeImport];
        picker.delegate = self;
        [self presentViewController:picker animated:YES completion:nil];
    } else if ([key isEqual:@"uninstall"]) {
        [self show:[self localized:@"Uninstall guidance"] message:[self localized:@"Remove Shamsara in Sileo and restart SpringBoard when prompted."]];
    } else if ([key isEqual:@"reset"] || [key isEqual:@"disable"]) {
        NSString *title = [self localized:[key isEqual:@"reset"] ? @"Reset settings" : @"Disable all modules"];
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:nil preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"Cancel"] style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
            if ([key isEqual:@"reset"]) [self save:SHMPreferences.defaults];
            else {
                NSMutableDictionary *settings = [SHMPreferences.settings mutableCopy];
                NSMutableDictionary *modules = [settings[@"modules"] mutableCopy];
                for (NSString *module in modules.allKeys) modules[module] = @NO;
                settings[@"enabled"] = @NO;
                settings[@"modules"] = modules;
                [self save:settings];
            }
        }]];
        [self presentViewController:alert animated:YES completion:nil];
    } else if ([key isEqual:@"weekend"]) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:[self localized:@"Weekend days"]
            message:nil preferredStyle:UIAlertControllerStyleAlert];
        NSArray *weekend = SHMPreferences.settings[@"weekend"];
        for (NSInteger i = 1; i <= 7; i++) {
            NSNumber *day = @(i);
            BOOL selected = [weekend containsObject:day];
            NSString *title = [NSString stringWithFormat:@"%@%@", selected ? @"✓ " : @"", SHMWeekday(i, SHMPreferences.settings[@"language"])];
            [alert addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
                NSMutableArray *days = [weekend mutableCopy];
                if (selected) [days removeObject:day]; else [days addObject:day];
                [self setSetting:days key:@"weekend"];
            }]];
        }
        [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"Done"] style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    }
}
- (void)showInstalledApplications {
    Class workspaceClass = NSClassFromString(@"LSApplicationWorkspace");
    SEL entry = @selector(defaultWorkspace);
    id workspace = nil;
    if (workspaceClass && SHMMethodAvailable(object_getClass(workspaceClass), entry, '@', "")) {
        workspace = ((id (*)(id, SEL))objc_msgSend)(workspaceClass, entry);
    }
    id proxies = SHMGetter(workspace, @selector(allInstalledApplications));
    if (![proxies isKindOfClass:NSArray.class] || ![proxies count]) {
        [self show:[self localized:@"Installed applications"] message:[self localized:@"Application discovery unavailable"]];
        return;
    }
    NSDictionary *adapters = @{@"com.apple.mobilecal": @"calendar", @"com.apple.mobilesafari": @"safari",
        @"com.apple.reminders": @"reminders", @"com.apple.MobileSMS": @"messages",
        @"com.apple.mobilephone": @"phone", @"com.apple.mobileslideshow": @"photos", @"com.apple.DocumentsApp": @"files"};
    NSMutableArray *rows = [NSMutableArray array];
    NSMutableSet *identifiers = [NSMutableSet set];
    for (id proxy in proxies) {
        NSString *identifier = SHMGetter(proxy, @selector(applicationIdentifier));
        if (![identifier isKindOfClass:NSString.class] || !identifier.length || [identifiers containsObject:identifier]) continue;
        [identifiers addObject:identifier];
        NSString *module = adapters[identifier];
        NSString *name = SHMGetter(proxy, @selector(localizedName));
        if (![name isKindOfClass:NSString.class] || !name.length) name = identifier;
        NSString *status = module ? [self localized:@"Experimental adapter · 1.0.4"] : [self localized:@"No adapter"];
        [rows addObject:@{@"title": name, @"key": module ?: identifier,
            @"type": module ? @"module" : @"info",
            @"detail": [NSString stringWithFormat:@"%@ · %@", identifier, status]}];
    }
    SHMSettingsController *controller = [SHMSettingsController new];
    controller.installedApps = [rows sortedArrayUsingDescriptors:@[
        [NSSortDescriptor sortDescriptorWithKey:@"title" ascending:YES selector:@selector(localizedCaseInsensitiveCompare:)]
    ]];
    controller.title = [self localized:@"Installed applications"];
    [self.navigationController pushViewController:controller animated:YES];
}
- (void)editRules {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:[self localized:@"Application rules"]
        message:[self localized:@"Enter bundle identifiers separated by commas. An empty allowlist permits all available adapters."]
        preferredStyle:UIAlertControllerStyleAlert];
    NSArray *keys = @[@"allow", @"deny"];
    for (NSString *key in keys) {
        [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
            field.placeholder = [self localized:[key isEqual:@"allow"] ? @"Allowlist" : @"Denylist"];
            field.text = [SHMPreferences.settings[key] componentsJoinedByString:@", "];
            field.autocapitalizationType = UITextAutocapitalizationTypeNone;
            field.autocorrectionType = UITextAutocorrectionTypeNo;
        }];
    }
    [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"Cancel"] style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"Save"] style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSMutableDictionary *settings = [SHMPreferences.settings mutableCopy];
        NSCharacterSet *valid = [NSCharacterSet characterSetWithCharactersInString:@"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-."];
        for (NSUInteger i = 0; i < keys.count; i++) {
            NSMutableArray *values = [NSMutableArray array];
            for (NSString *item in [alert.textFields[i].text componentsSeparatedByString:@","]) {
                NSString *value = [item stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
                if (!value.length) continue;
                if (value.length > 160 || values.count >= 256 || [value rangeOfCharacterFromSet:valid.invertedSet].location != NSNotFound) {
                    [self show:[self localized:@"Invalid value"] message:value];
                    return;
                }
                [values addObject:value];
            }
            settings[keys[i]] = values;
        }
        [self save:settings];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) return;
    NSFileHandle *handle = [NSFileHandle fileHandleForReadingFromURL:url error:NULL];
    NSData *data = [handle readDataOfLength:256 * 1024 + 1];
    [handle closeFile];
    NSError *error = nil;
    if ([self.importType isEqual:@"importHolidays"] && [SHMHolidays importDataset:data error:&error]) {
        [self rebuild];
        return;
    }
    if ([self.importType isEqual:@"import"] && data.length && data.length <= 256 * 1024) {
        id plist = [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable format:NULL error:&error];
        if ([plist isKindOfClass:NSDictionary.class] && [plist[@"schema"] isKindOfClass:NSNumber.class] &&
            [plist[@"schema"] integerValue] == 1) {
            [self save:plist];
            return;
        }
    }
    [self show:[self localized:@"Invalid file"] message:error.localizedDescription];
}
@end
