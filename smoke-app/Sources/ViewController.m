#import "ViewController.h"
#import <Metal/Metal.h>
#include <os/proc.h>
#include <sys/utsname.h>

@interface ViewController ()

@property (copy, nonatomic) NSString *reportText;
@property (strong, nonatomic) UILabel *reportLabel;
@property (strong, nonatomic) UIButton *copyButton;

@end

@implementation ViewController

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleLightContent;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.05 green:0.07 blue:0.10 alpha:1.0];

    self.reportText = [self buildDiagnosticsReport];
    [self setupUI];
}

- (void)setupUI {
    UILayoutGuide *safeArea = self.view.safeAreaLayoutGuide;

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    titleLabel.text = @"iOS 15+ Port Pipeline OK";
    titleLabel.textColor = [UIColor colorWithRed:0.35 green:0.88 blue:0.55 alpha:1.0];
    titleLabel.font = [UIFont systemFontOfSize:22.0 weight:UIFontWeightBold];
    titleLabel.numberOfLines = 0;
    [self.view addSubview:titleLabel];

    self.copyButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.copyButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.copyButton setTitle:@"Copy Diagnostics" forState:UIControlStateNormal];
    [self.copyButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.copyButton.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightSemibold];
    self.copyButton.backgroundColor = [UIColor colorWithRed:0.14 green:0.46 blue:0.92 alpha:1.0];
    self.copyButton.layer.cornerRadius = 10.0;
    [self.copyButton addTarget:self action:@selector(copyDiagnosticsTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.copyButton];

    UIScrollView *scrollView = [[UIScrollView alloc] init];
    scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    scrollView.backgroundColor = [UIColor colorWithRed:0.09 green:0.11 blue:0.15 alpha:1.0];
    scrollView.layer.cornerRadius = 12.0;
    scrollView.layer.borderWidth = 1.0;
    scrollView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.10].CGColor;
    [self.view addSubview:scrollView];

    self.reportLabel = [[UILabel alloc] init];
    self.reportLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.reportLabel.text = self.reportText;
    self.reportLabel.textColor = [UIColor colorWithWhite:0.92 alpha:1.0];
    self.reportLabel.font = [UIFont monospacedSystemFontOfSize:13.0 weight:UIFontWeightRegular];
    self.reportLabel.numberOfLines = 0;
    [scrollView addSubview:self.reportLabel];

    [NSLayoutConstraint activateConstraints:@[
        [titleLabel.topAnchor constraintEqualToAnchor:safeArea.topAnchor constant:16.0],
        [titleLabel.leadingAnchor constraintEqualToAnchor:safeArea.leadingAnchor constant:16.0],
        [titleLabel.trailingAnchor constraintEqualToAnchor:safeArea.trailingAnchor constant:-16.0],

        [self.copyButton.bottomAnchor constraintEqualToAnchor:safeArea.bottomAnchor constant:-16.0],
        [self.copyButton.leadingAnchor constraintEqualToAnchor:safeArea.leadingAnchor constant:16.0],
        [self.copyButton.trailingAnchor constraintEqualToAnchor:safeArea.trailingAnchor constant:-16.0],
        [self.copyButton.heightAnchor constraintEqualToConstant:48.0],

        [scrollView.topAnchor constraintEqualToAnchor:titleLabel.bottomAnchor constant:12.0],
        [scrollView.leadingAnchor constraintEqualToAnchor:safeArea.leadingAnchor constant:16.0],
        [scrollView.trailingAnchor constraintEqualToAnchor:safeArea.trailingAnchor constant:-16.0],
        [scrollView.bottomAnchor constraintEqualToAnchor:self.copyButton.topAnchor constant:-14.0],

        [self.reportLabel.topAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.topAnchor constant:14.0],
        [self.reportLabel.leadingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.leadingAnchor constant:14.0],
        [self.reportLabel.trailingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.trailingAnchor constant:-14.0],
        [self.reportLabel.bottomAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.bottomAnchor constant:-14.0],
        [self.reportLabel.widthAnchor constraintEqualToAnchor:scrollView.frameLayoutGuide.widthAnchor constant:-28.0]
    ]];
}

- (void)copyDiagnosticsTapped {
    [UIPasteboard generalPasteboard].string = self.reportText ?: @"";
    [self.copyButton setTitle:@"Copied!" forState:UIControlStateNormal];

    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf.copyButton setTitle:@"Copy Diagnostics" forState:UIControlStateNormal];
    });
}

- (NSString *)buildDiagnosticsReport {
    NSMutableString *lines = [NSMutableString string];

    struct utsname sysInfo;
    uname(&sysInfo);
    NSString *machine = [NSString stringWithUTF8String:sysInfo.machine] ?: @"unknown";

    UIDevice *uiDevice = [UIDevice currentDevice];
    NSProcessInfo *processInfo = [NSProcessInfo processInfo];
    NSDictionary *infoDict = [NSBundle mainBundle].infoDictionary;

    [lines appendString:@"=== App ===\n"];
    [lines appendFormat:@"Bundle ID: %@\n", infoDict[@"CFBundleIdentifier"] ?: @"unknown"];
    [lines appendFormat:@"Min OS:    %@\n", infoDict[@"MinimumOSVersion"] ?: @"unknown"];

    [lines appendString:@"\n=== Device ===\n"];
    [lines appendFormat:@"Hardware:  %@\n", machine];
    [lines appendFormat:@"Model:     %@\n", uiDevice.model];
    [lines appendFormat:@"OS:        %@ %@\n", uiDevice.systemName, uiDevice.systemVersion];
    [lines appendFormat:@"CPU Cores: %lu (active: %lu)\n",
        (unsigned long)processInfo.processorCount,
        (unsigned long)processInfo.activeProcessorCount];

    double totalRamMB = (double)processInfo.physicalMemory / (1024.0 * 1024.0);
    size_t availBytes = os_proc_available_memory();
    double availRamMB = (double)availBytes / (1024.0 * 1024.0);

    [lines appendString:@"\n=== Memory ===\n"];
    [lines appendFormat:@"Physical RAM:  %.0f MB\n", totalRamMB];
    [lines appendFormat:@"App Available: %.0f MB\n", availRamMB];

    [lines appendString:@"\n=== Metal GPU ===\n"];
    id<MTLDevice> mtlDevice = MTLCreateSystemDefaultDevice();
    if (mtlDevice != nil) {
        [lines appendFormat:@"Name:           %@\n", mtlDevice.name];
        [lines appendFormat:@"Unified Memory: %@\n", mtlDevice.hasUnifiedMemory ? @"YES" : @"NO"];
        if (@available(iOS 16.0, *)) {
            double maxWorkingSetMB = (double)mtlDevice.recommendedMaxWorkingSetSize / (1024.0 * 1024.0);
            [lines appendFormat:@"Max WorkingSet: %.0f MB\n", maxWorkingSetMB];
        } else {
            [lines appendString:@"Max WorkingSet: N/A (requires iOS 16.0+)\n"];
        }

        id<MTLCommandQueue> queue = [mtlDevice newCommandQueue];
        [lines appendFormat:@"Command Queue:  %@\n", queue != nil ? @"OK" : @"FAILED"];

        [lines appendFormat:@"Apple5 (A12):   %@\n", [mtlDevice supportsFamily:MTLGPUFamilyApple5] ? @"YES" : @"NO"];
        [lines appendFormat:@"Apple6 (A13):   %@\n", [mtlDevice supportsFamily:MTLGPUFamilyApple6] ? @"YES" : @"NO"];
        [lines appendFormat:@"Apple7 (A14):   %@\n", [mtlDevice supportsFamily:MTLGPUFamilyApple7] ? @"YES" : @"NO"];
        [lines appendFormat:@"Apple8 (A15+):  %@\n", [mtlDevice supportsFamily:MTLGPUFamilyApple8] ? @"YES" : @"NO"];
    } else {
        [lines appendString:@"MTLCreateSystemDefaultDevice() returned nil\n"];
    }

    [lines appendString:@"\n=== Documents I/O Self-Test ===\n"];
    [lines appendString:[self runDocumentsSelfTest]];

    return [lines copy];
}

- (NSString *)runDocumentsSelfTest {
    NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    NSString *docsDir = paths.firstObject;
    if (docsDir.length == 0) {
        return @"Result: FAIL (NSDocumentDirectory not found)\n";
    }

    NSString *testFile = [docsDir stringByAppendingPathComponent:@"port_smoke_test.txt"];
    NSString *payload = @"PortSmokeTest-IO-OK";
    NSError *err = nil;

    if (![payload writeToFile:testFile atomically:YES encoding:NSUTF8StringEncoding error:&err]) {
        return [NSString stringWithFormat:@"Result: FAIL (write: %@)\n", err.localizedDescription];
    }

    NSString *readBack = [NSString stringWithContentsOfFile:testFile encoding:NSUTF8StringEncoding error:&err];
    BOOL contentMatches = [readBack isEqualToString:payload];

    NSError *delErr = nil;
    BOOL deleted = [[NSFileManager defaultManager] removeItemAtPath:testFile error:&delErr];

    if (!contentMatches) {
        return [NSString stringWithFormat:@"Result: FAIL (read mismatch: %@)\n", err.localizedDescription ?: @"unexpected text"];
    }
    if (!deleted) {
        return [NSString stringWithFormat:@"Result: FAIL (delete: %@)\n", delErr.localizedDescription];
    }

    return @"Result: PASS (write/read/delete OK)\n";
}

@end
