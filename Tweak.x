#import <UIKit/UIKit.h>
#import <PhotosUI/PhotosUI.h>

@interface BannerStudioEngine : NSObject
@property (class, nonatomic, strong) UIImage *pendingAutoInjectBanner;
+ (NSArray<UIColor *> *)sampleRenderedProfileColorsFrom:(UIWindow *)window bannerBottomY:(CGFloat)bannerBottomY;
+ (UIImage *)renderSeamlessBannerWithBaseImage:(UIImage *)baseImage seamColor:(UIColor *)seamColor fadeStartRatio:(CGFloat)fadeStartRatio shadowDepth:(CGFloat)shadowDepth maskStyle:(NSInteger)maskStyle;
@end

@interface BannerStudioController : UIViewController <PHPickerViewControllerDelegate>
@property (nonatomic, strong) UIColor *sampledSeamColor;
@property (nonatomic, strong) UIImage *selectedBannerImage;
@property (nonatomic, strong) UIImageView *previewImageView;
@property (nonatomic, strong) UIView *fadeHandleLine;
@property (nonatomic, assign) CGFloat fadeRatio;
@property (nonatomic, assign) CGFloat shadowDepth;
@property (nonatomic, assign) NSInteger selectedMaskStyle;
@end

@implementation BannerStudioController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.07 green:0.07 blue:0.10 alpha:1.0];
    self.fadeRatio = 0.48;
    self.shadowDepth = 0.80;
    CGFloat w = self.view.bounds.width - 32, h = w / 2.5;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16, 36, w, h + 95)];
    card.backgroundColor = self.sampledSeamColor;
    card.layer.cornerRadius = 18;
    card.clipsToBounds = YES;
    [self.view addSubview:card];

    self.previewImageView = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, w, h)];
    self.previewImageView.contentMode = UIViewContentModeScaleAspectFill;
    self.previewImageView.clipsToBounds = YES;
    self.previewImageView.userInteractionEnabled = YES;
    [card addSubview:self.previewImageView];

    UIView *pfp = [[UIView alloc] initWithFrame:CGRectMake(16, h - 42, 84, 84)];
    pfp.backgroundColor = [UIColor colorWithWhite:0.18 alpha:1.0];
    pfp.layer.cornerRadius = 42;
    pfp.layer.borderWidth = 6;
    pfp.layer.borderColor = self.sampledSeamColor.CGColor;
    [card addSubview:pfp];

    self.fadeHandleLine = [[UIView alloc] initWithFrame:CGRectMake(0, h * self.fadeRatio, w, 30)];
    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(0, 14, w, 2)];
    line.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.75];
    [self.fadeHandleLine addSubview:line];
    [self.fadeHandleLine addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleFadeDrag:)]];
    [self.previewImageView addSubview:self.fadeHandleLine];

    UIButton *pickBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    pickBtn.frame = CGRectMake(16, CGRectGetMaxY(card.frame) + 18, w, 46);
    [pickBtn setTitle:@"1. Choose Banner Image" forState:UIControlStateNormal];
    pickBtn.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    pickBtn.tintColor = [UIColor whiteColor];
    pickBtn.layer.cornerRadius = 12;
    [pickBtn addTarget:self action:@selector(openPicker) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:pickBtn];

    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(16, CGRectGetMaxY(pickBtn.frame) + 20, w, 32)];
    slider.value = self.shadowDepth;
    slider.tintColor = [UIColor colorWithRed:0.35 green:0.40 blue:0.95 alpha:1.0];
    [slider addTarget:self action:@selector(shadowChanged:) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:slider];

    UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[@"Fade", @"PFP Arc", @"Halftone", @"Clouds"]];
    seg.frame = CGRectMake(16, CGRectGetMaxY(slider.frame) + 18, w, 36);
    seg.selectedSegmentIndex = 0;
    seg.selectedSegmentTintColor = [UIColor colorWithRed:0.35 green:0.40 blue:0.95 alpha:1.0];
    [seg setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor whiteColor]} forState:UIControlStateNormal];
    [seg addTarget:self action:@selector(maskChanged:) forControlEvents:UIControlEventValueChanged];
    [self.view addSubview:seg];

    UIButton *applyBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    applyBtn.frame = CGRectMake(16, CGRectGetMaxY(seg.frame) + 22, w, 52);
    [applyBtn setTitle:@"2. Apply Directly to Discord" forState:UIControlStateNormal];
    applyBtn.backgroundColor = [UIColor colorWithRed:0.35 green:0.40 blue:0.95 alpha:1.0];
    applyBtn.tintColor = [UIColor whiteColor];
    applyBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    applyBtn.layer.cornerRadius = 14;
    [applyBtn addTarget:self action:@selector(exportBanner) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:applyBtn];
}

- (void)handleFadeDrag:(UIPanGestureRecognizer *)pan {
    CGFloat h = self.previewImageView.bounds.height;
    CGFloat y = MIN(MAX([pan locationInView:self.previewImageView].y, h * 0.08), h * 0.88);
    self.fadeHandleLine.center = CGPointMake(self.fadeHandleLine.center.x, y);
    self.fadeRatio = y / h;
    [self updatePreview];
}

- (void)shadowChanged:(UISlider *)s { self.shadowDepth = s.value; [self updatePreview]; }
- (void)maskChanged:(UISegmentedControl *)s { self.selectedMaskStyle = s.selectedSegmentIndex; [self updatePreview]; }

- (void)openPicker {
    PHPickerConfiguration *cfg = [[PHPickerConfiguration alloc] init];
    cfg.filter = [PHPickerFilter imagesFilter];
    PHPickerViewController *p = [[PHPickerViewController alloc] initWithConfiguration:cfg];
    p.delegate = self;
    [self presentViewController:p animated:YES completion:nil];
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    if (!results.count) return;
    [results.firstObject.itemProvider loadObjectOfClass:[UIImage class] completionHandler:^(id obj, NSError *err) {
        if ([obj isKindOfClass:[UIImage class]]) {
            dispatch_async(dispatch_get_main_queue(), ^{ self.selectedBannerImage = obj; [self updatePreview]; });
        }
    }];
}

- (void)updatePreview {
    if (self.selectedBannerImage) {
        self.previewImageView.image = [BannerStudioEngine renderSeamlessBannerWithBaseImage:self.selectedBannerImage seamColor:self.sampledSeamColor fadeStartRatio:self.fadeRatio shadowDepth:self.shadowDepth maskStyle:self.selectedMaskStyle];
    }
}

- (void)exportBanner {
    if (!self.previewImageView.image) return;
    UIImage *lossless = [UIImage imageWithData:UIImagePNGRepresentation(self.previewImageView.image)];
    UIImageWriteToSavedPhotosAlbum(lossless, nil, nil, nil);
    BannerStudioEngine.pendingAutoInjectBanner = lossless;
    [self dismissViewControllerAnimated:YES completion:nil];
}
@end

%hook UIImagePickerController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (BannerStudioEngine.pendingAutoInjectBanner && self.delegate) {
        UIImage *b = BannerStudioEngine.pendingAutoInjectBanner;
        BannerStudioEngine.pendingAutoInjectBanner = nil;
        [self.delegate imagePickerController:self didFinishPickingMediaWithInfo:@{UIImagePickerControllerOriginalImage: b, UIImagePickerControllerEditedImage: b}];
    }
}
%end

static UIButton *studioButton;
%hook UIWindow
- (void)makeKeyAndVisible {
    %orig;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            studioButton = [UIButton buttonWithType:UIButtonTypeCustom];
            studioButton.frame = CGRectMake(self.bounds.size.width - 138, 108, 122, 34);
            studioButton.backgroundColor = [UIColor colorWithRed:0.35 green:0.40 blue:0.95 alpha:0.92];
            [studioButton setTitle:@"Banner Studio" forState:UIControlStateNormal];
            studioButton.titleLabel.font = [UIFont boldSystemFontOfSize:13];
            studioButton.layer.cornerRadius = 17;
            [studioButton addTarget:self action:@selector(openBannerStudio) forControlEvents:UIControlEventTouchUpInside];
            [self addSubview:studioButton];
        });
    });
}
%new
- (void)openBannerStudio {
    studioButton.hidden = YES;
    NSArray<UIColor *> *c = [BannerStudioEngine sampleRenderedProfileColorsFrom:self bannerBottomY:245.0];
    studioButton.hidden = NO;
    BannerStudioController *vc = [[BannerStudioController alloc] init];
    vc.sampledSeamColor = c.firstObject;
    UIViewController *top = self.rootViewController;
    while (top.presentedViewController) top = top.presentedViewController;
    [top presentViewController:vc animated:YES completion:nil];
}
%end
