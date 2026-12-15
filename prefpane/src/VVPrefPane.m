// VirtioVGA 설정 패널 (WI-9.003).
//
// 시스템 설정에서 드라이버 상태(본 kext·보조 kext 버전, 인터럽트 방식, macOS 빌드, 창 크기 자동 전환 에이전트)와
// 라이선스를 보여 준다. 켜고 끌 설정이 없어 스위치는 두지 않는다. 읽기만 하므로 관리자 권한을 쓰지 않는다.
// 화면은 nib 없이 코드로 만든다(빌드를 clang 한 번으로 끝내려고). 문자열은 Localizable.strings(한국어·영어)에 있다.
// 배치는 OSX-VirtioMETAL 설정 패널(0.16.0)과 같다: 표의 폭을 내용에 붙이고, 패널 폭을 고정 폭으로 둔다.
#import <AppKit/AppKit.h>
#import <IOKit/IOKitLib.h>
#import <IOKit/kext/KextManager.h>
#import <PreferencePanes/PreferencePanes.h>
#import <libproc.h>
#import <sys/sysctl.h>

static NSString *const kDriverBundleID = @"local.virtiovga.VirtioVGA";
static NSString *const kHelperBundleID = @"local.virtiovga.NdrvBlocker";  // kext-helper/Info.plist
// 에이전트 실행 파일 이름(packaging/build-vvresize-app.sh). launchd가 실행 파일을 바로 띄우므로 NSRunningApplication 목록에
// 잡히지 않을 때가 있어(0.9.4 시험) 프로세스 경로로 찾는다. pkg(/Library)와 개발용(~/Library) 설치 모두 맞는다.
static NSString *const kAgentExecutableSuffix = @"/VirtioVGA Dynamic Resize.app/Contents/MacOS/VirtioVGA Dynamic Resize";
// 드라이버가 인터럽트 방식(VVIrqMode)을 남기는 장치 클래스(vvstat과 같음)
static const char *const kDeviceClass = "VirtioGpuDevice";
// 패널 폭. 시스템 설정이 옛 방식 패널을 띄우는 영역의 폭에 맞춘다(System Preferences 시절 표준 668pt).
static const CGFloat kPaneWidth = 668;
static const CGFloat kMargin = 20;
static const CGFloat kHelpHeight = 220;
// 라이선스 창의 글 상자 크기
static const CGFloat kLicenseWidth = 620;
static const CGFloat kLicenseHeight = 360;

@interface VVPrefPane : NSPreferencePane
@end

@implementation VVPrefPane {
    NSTextField *_pane;
    NSTextField *_driver;
    NSTextField *_helper;
    NSTextField *_irq;
    NSTextField *_os;
    NSTextField *_agent;
    NSTextField *_notice;
    NSStackView *_stack;
}

static NSString *L(NSString *key)
{
    return [[NSBundle bundleForClass:[VVPrefPane class]] localizedStringForKey:key value:key table:nil];
}

static NSTextField *label(NSString *text, NSFont *font, NSColor *color)
{
    NSTextField *field = [NSTextField wrappingLabelWithString:text];
    field.font = font;
    field.textColor = color;
    field.selectable = YES;
    // 줄바꿈 폭을 패널 안쪽 폭으로 정한다. 정하지 않으면 긴 설명이 한 줄로 늘어나 패널 폭을 넓힌다.
    field.preferredMaxLayoutWidth = kPaneWidth - 2 * kMargin;
    return field;
}

// 상태 표의 칸: 짧은 한 줄 글. 줄바꿈 레이블을 표 칸에 넣으면 행 높이 계산이 흔들려 빈 행이 생겼다(METAL 패널).
static NSTextField *cell(NSString *text, NSFont *font, NSColor *color)
{
    NSTextField *field = [NSTextField labelWithString:text];
    field.font = font;
    field.textColor = color;
    field.selectable = YES;
    return field;
}

// 이 패널(=설치한 패키지)의 버전. 올라와 있는 드라이버와 따로 보여 준다(재부팅 전이나 다른 드라이버가 올라와 있을 때 구분하려고).
static NSString *paneVersion(void)
{
    NSString *version = [NSBundle bundleForClass:[VVPrefPane class]].infoDictionary[@"CFBundleShortVersionString"];
    return version ?: @"?";
}

- (NSView *)loadMainView
{
    NSStackView *stack = [NSStackView stackViewWithViews:@[]];
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeLeading;
    stack.spacing = 10;
    stack.edgeInsets = NSEdgeInsetsMake(kMargin, kMargin, kMargin, kMargin);
    stack.translatesAutoresizingMaskIntoConstraints = NO;

    [stack addView:label(L(@"title"), [NSFont boldSystemFontOfSize:20], NSColor.labelColor) inGravity:NSStackViewGravityTop];
    [stack addView:label(L(@"subtitle"), [NSFont systemFontOfSize:12], NSColor.secondaryLabelColor) inGravity:NSStackViewGravityTop];

    NSFont *body = [NSFont systemFontOfSize:13];
    _pane = cell(paneVersion(), body, NSColor.labelColor);
    _driver = cell(@"", body, NSColor.labelColor);
    _helper = cell(@"", body, NSColor.labelColor);
    _irq = cell(@"", body, NSColor.labelColor);
    _os = cell(@"", body, NSColor.labelColor);
    _agent = cell(@"", body, NSColor.labelColor);
    NSGridView *grid = [NSGridView gridViewWithViews:@[
        @[ cell(L(@"status.pane"), body, NSColor.secondaryLabelColor), _pane ],
        @[ cell(L(@"status.driver"), body, NSColor.secondaryLabelColor), _driver ],
        @[ cell(L(@"status.helper"), body, NSColor.secondaryLabelColor), _helper ],
        @[ cell(L(@"status.irq"), body, NSColor.secondaryLabelColor), _irq ],
        @[ cell(L(@"status.os"), body, NSColor.secondaryLabelColor), _os ],
        @[ cell(L(@"status.agent"), body, NSColor.secondaryLabelColor), _agent ],
    ]];
    grid.rowSpacing = 4;
    grid.columnSpacing = 12;
    // 스택이 남는 높이·폭을 표에 나눠 주지 않게 표를 내용 크기에 붙인다(빈 행, 값 열 위치 흔들림을 막음).
    [grid setContentHuggingPriority:NSLayoutPriorityRequired forOrientation:NSLayoutConstraintOrientationVertical];
    [grid setContentHuggingPriority:NSLayoutPriorityRequired forOrientation:NSLayoutConstraintOrientationHorizontal];
    [grid setContentCompressionResistancePriority:NSLayoutPriorityRequired forOrientation:NSLayoutConstraintOrientationVertical];
    [stack addView:grid inGravity:NSStackViewGravityTop];

    _notice = label(@"", [NSFont systemFontOfSize:12], NSColor.systemOrangeColor);
    [stack addView:_notice inGravity:NSStackViewGravityTop];

    NSButton *refresh = [NSButton buttonWithTitle:L(@"button.refresh") target:self action:@selector(refresh:)];
    NSButton *licenses = [NSButton buttonWithTitle:L(@"button.licenses") target:self action:@selector(showLicenses:)];
    NSStackView *buttons = [NSStackView stackViewWithViews:@[ refresh, licenses ]];
    buttons.spacing = 8;
    [stack addView:buttons inGravity:NSStackViewGravityTop];

    [stack addView:label(L(@"help.heading"), [NSFont boldSystemFontOfSize:14], NSColor.labelColor) inGravity:NSStackViewGravityTop];
    NSScrollView *scroll = [NSTextView scrollableTextView];
    NSTextView *help = scroll.documentView;
    help.editable = NO;
    help.selectable = YES;
    help.drawsBackground = NO;
    help.textContainerInset = NSMakeSize(6, 6);
    help.font = [NSFont systemFontOfSize:12];
    help.textColor = NSColor.labelColor;
    help.string = L(@"help.text");
    scroll.borderType = NSBezelBorder;
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll.heightAnchor constraintEqualToConstant:kHelpHeight].active = YES;
    [scroll.widthAnchor constraintEqualToConstant:kPaneWidth - 2 * kMargin].active = YES;
    [stack addView:scroll inGravity:NSStackViewGravityTop];

    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, kPaneWidth, 10)];
    [root addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:root.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:root.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:root.topAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:root.bottomAnchor],
        [root.widthAnchor constraintEqualToConstant:kPaneWidth],
    ]];
    _stack = stack;
    self.mainView = root;
    [self mainViewDidLoad];  // 기본 loadMainView(nib)를 쓰지 않으므로 직접 알린다. 크기는 refresh가 내용에 맞춘다
    return root;
}

- (void)mainViewDidLoad
{
    [self refresh:nil];
}

- (void)didSelect
{
    [self refresh:nil];
}

// 올라와 있는 kext의 버전. 없으면 nil.
static NSString *loadedKextVersion(NSString *bundleID)
{
    NSDictionary *info = CFBridgingRelease(KextManagerCopyLoadedKextInfo((__bridge CFArrayRef) @[ bundleID ],
                                                                         (__bridge CFArrayRef) @[ @"CFBundleVersion" ]));
    NSDictionary *entry = info[bundleID];
    return [entry[@"CFBundleVersion"] isKindOfClass:NSString.class] ? entry[@"CFBundleVersion"] : nil;
}

// 장치 객체는 registerService를 하지 않아 IOServiceGetMatchingService로 찾을 수 없다. 서비스 평면을 돈다(vvstat과 같음).
static NSString *irqMode(void)
{
    io_iterator_t iterator = IO_OBJECT_NULL;
    if (IORegistryCreateIterator(kIOMainPortDefault, kIOServicePlane, kIORegistryIterateRecursively, &iterator) != KERN_SUCCESS) {
        return nil;
    }
    NSString *mode = nil;
    io_registry_entry_t entry;
    while (mode == nil && (entry = IOIteratorNext(iterator)) != IO_OBJECT_NULL) {
        if (IOObjectConformsTo(entry, kDeviceClass)) {
            CFTypeRef value = IORegistryEntryCreateCFProperty(entry, CFSTR("VVIrqMode"), kCFAllocatorDefault, 0);
            if (value != NULL && CFGetTypeID(value) == CFStringGetTypeID()) {
                mode = [(__bridge NSString *)value copy];
            }
            if (value != NULL) {
                CFRelease(value);
            }
        }
        IOObjectRelease(entry);
    }
    IOObjectRelease(iterator);
    return mode;
}

static NSString *osBuild(void)
{
    char build[32] = "";
    size_t size = sizeof build;
    if (sysctlbyname("kern.osversion", build, &size, NULL, 0) != 0) {
        return @"?";
    }
    NSOperatingSystemVersion v = NSProcessInfo.processInfo.operatingSystemVersion;
    return [NSString stringWithFormat:@"%ld.%ld.%ld (%s)", (long)v.majorVersion, (long)v.minorVersion, (long)v.patchVersion, build];
}

static BOOL agentIsRunning(void)
{
    int count = proc_listallpids(NULL, 0);
    if (count <= 0) {
        return NO;
    }
    NSMutableData *buffer = [NSMutableData dataWithLength:(NSUInteger)count * 2 * sizeof(pid_t)];  // 그사이 늘어날 몫
    count = proc_listallpids(buffer.mutableBytes, (int)buffer.length);
    const pid_t *pids = buffer.bytes;
    char path[PROC_PIDPATHINFO_MAXSIZE];
    for (int i = 0; i < count; i++) {
        if (pids[i] > 0 && proc_pidpath(pids[i], path, sizeof path) > 0 && [@(path) hasSuffix:kAgentExecutableSuffix]) {
            return YES;
        }
    }
    return NO;
}

static NSString *irqText(NSString *mode)
{
    if ([mode isEqualToString:@"msix"]) {
        return L(@"irq.msix");
    }
    if ([mode isEqualToString:@"poll"]) {
        return L(@"irq.poll");
    }
    return mode != nil ? mode : L(@"value.none");
}

- (void)refresh:(id)sender
{
    (void)sender;
    NSString *driver = loadedKextVersion(kDriverBundleID);
    NSString *helper = loadedKextVersion(kHelperBundleID);
    _driver.stringValue = driver ?: L(@"value.notloaded");
    _helper.stringValue = helper ?: L(@"value.notloaded");
    _irq.stringValue = driver != nil ? irqText(irqMode()) : @"—";
    _os.stringValue = osBuild();
    BOOL agentRunning = agentIsRunning();
    _agent.stringValue = agentRunning ? L(@"agent.running") : L(@"agent.stopped");
    if (driver == nil) {
        _notice.stringValue = L(@"notice.notloaded");
    } else if (![driver isEqualToString:paneVersion()]) {
        _notice.stringValue = [NSString stringWithFormat:L(@"notice.pending"), paneVersion(), driver];
    } else if (helper == nil) {
        _notice.stringValue = L(@"notice.nohelper");
    } else if (![driver isEqualToString:helper]) {
        _notice.stringValue = [NSString stringWithFormat:L(@"notice.mismatch"), driver, helper];
    } else {
        _notice.stringValue = @"";
    }
    _notice.hidden = _notice.stringValue.length == 0;  // 빈 알림 줄이 자리를 차지하지 않게
    [self fitToContent];
}

// 알림 줄이 나타나거나 사라지면 내용 높이가 바뀐다. 폭은 늘 패널 폭으로 둔다(오른쪽 여백을 지키려고, METAL 패널).
- (void)fitToContent
{
    NSView *root = self.mainView;
    if (root == nil || _stack == nil) {
        return;
    }
    [root layoutSubtreeIfNeeded];
    const NSSize size = NSMakeSize(kPaneWidth, _stack.fittingSize.height);
    if (!NSEqualSizes(root.frame.size, size)) {
        [root setFrameSize:size];
    }
}

// 이 프로젝트의 MIT 라이선스 전문을 보여 준다(prefpane/build.sh가 LICENSE를 패널에 넣음).
- (void)showLicenses:(id)sender
{
    (void)sender;
    NSString *path = [[NSBundle bundleForClass:[VVPrefPane class]] pathForResource:@"LICENSE" ofType:@"txt"];
    NSString *text = path != nil ? [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL] : nil;
    NSAlert *alert = [NSAlert new];
    alert.messageText = L(@"licenses.title");
    alert.informativeText = text != nil ? L(@"licenses.text") : L(@"licenses.missing");
    if (text != nil) {
        NSScrollView *scroll = [NSTextView scrollableTextView];
        scroll.frame = NSMakeRect(0, 0, kLicenseWidth, kLicenseHeight);
        scroll.borderType = NSBezelBorder;
        NSTextView *view = scroll.documentView;
        view.editable = NO;
        view.selectable = YES;
        view.font = [NSFont monospacedSystemFontOfSize:11 weight:NSFontWeightRegular];
        view.textColor = NSColor.labelColor;
        view.string = text;
        alert.accessoryView = scroll;
    }
    [alert addButtonWithTitle:L(@"button.close")];
    [alert runModal];
}

@end
