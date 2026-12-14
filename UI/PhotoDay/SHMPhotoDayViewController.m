#import "SHMPhotoDayViewController.h"
#import <Photos/Photos.h>
#import "../../Core/Calendar/SHMCalendar.h"
#import "../../Core/Formatting/SHMFormat.h"
#import "../../Core/Preferences/SHMPreferences.h"

@interface SHMPhotoDayCell : UICollectionViewCell
@property(nonatomic) UIImageView *imageView;
@property(nonatomic) PHImageRequestID requestID;
@end

@implementation SHMPhotoDayCell
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _imageView = [[UIImageView alloc] initWithFrame:self.contentView.bounds];
        _imageView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _imageView.contentMode = UIViewContentModeScaleAspectFill;
        _imageView.clipsToBounds = YES;
        [self.contentView addSubview:_imageView];
    }
    return self;
}
- (void)prepareForReuse {
    [super prepareForReuse];
    if (self.requestID != PHInvalidImageRequestID) [[PHImageManager defaultManager] cancelImageRequest:self.requestID];
    self.requestID = PHInvalidImageRequestID;
    self.imageView.image = nil;
}
@end

@interface SHMPhotoDayViewController : UICollectionViewController
@property(nonatomic) NSDate *day;
@property(nonatomic) NSArray<PHAsset *> *assets;
@property(nonatomic) PHCachingImageManager *imageManager;
- (instancetype)initWithDate:(NSDate *)date;
@end

@interface SHMPhotoViewerController : UIViewController
@property(nonatomic) PHAsset *asset;
@property(nonatomic) UIImageView *imageView;
- (instancetype)initWithAsset:(PHAsset *)asset;
@end

@implementation SHMPhotoViewerController
- (instancetype)initWithAsset:(PHAsset *)asset {
    if ((self = [super init])) _asset = asset;
    return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.blackColor;
    self.imageView = [[UIImageView alloc] initWithFrame:self.view.bounds];
    self.imageView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.imageView.contentMode = UIViewContentModeScaleAspectFit;
    [self.view addSubview:self.imageView];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
        target:self action:@selector(close)];
    PHImageRequestOptions *options = [PHImageRequestOptions new];
    options.networkAccessAllowed = NO;
    options.deliveryMode = PHImageRequestOptionsDeliveryModeHighQualityFormat;
    [[PHImageManager defaultManager] requestImageForAsset:self.asset targetSize:CGSizeMake(1600, 1600)
        contentMode:PHImageContentModeAspectFit options:options resultHandler:^(UIImage *image, NSDictionary *info) {
            dispatch_async(dispatch_get_main_queue(), ^{ self.imageView.image = image; });
        }];
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
@end

@implementation SHMPhotoDayViewController
- (instancetype)initWithDate:(NSDate *)date {
    UICollectionViewFlowLayout *layout = [UICollectionViewFlowLayout new];
    layout.minimumInteritemSpacing = 2;
    layout.minimumLineSpacing = 2;
    if ((self = [super initWithCollectionViewLayout:layout])) {
        _day = date;
        _imageManager = [PHCachingImageManager new];
        self.title = SHMFormattedDate(date, NSDate.date, [SHMPreferences settingsForModule:@"photos"], NO);
    }
    return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.collectionView.backgroundColor = UIColor.whiteColor;
    [self.collectionView registerClass:SHMPhotoDayCell.class forCellWithReuseIdentifier:@"photo"];
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
        target:self action:@selector(close)];
    NSDictionary *settings = [SHMPreferences settingsForModule:@"photos"];
    SHMCalendar *display = [[SHMCalendar alloc] initWithTimeZone:SHMDisplayZone(settings) firstWeekday:7];
    NSDate *start = [display.gregorian startOfDayForDate:self.day];
    NSDate *end = [display.gregorian dateByAddingUnit:NSCalendarUnitDay value:1 toDate:start options:0];
    PHFetchOptions *fetch = [PHFetchOptions new];
    fetch.predicate = [NSPredicate predicateWithFormat:@"creationDate >= %@ AND creationDate < %@", start, end];
    fetch.sortDescriptors = @[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:YES]];
    PHFetchResult<PHAsset *> *result = [PHAsset fetchAssetsWithOptions:fetch];
    NSMutableArray *assets = [NSMutableArray arrayWithCapacity:MIN(result.count, 500)];
    [result enumerateObjectsUsingBlock:^(PHAsset *asset, NSUInteger idx, BOOL *stop) {
        if (assets.count >= 500) { *stop = YES; return; }
        [assets addObject:asset];
    }];
    self.assets = [assets copy];
    NSString *count = result.count > self.assets.count ? @"500+" : [NSString stringWithFormat:@"%lu", (unsigned long)self.assets.count];
    self.navigationItem.prompt = self.assets.count ? [NSString stringWithFormat:@"%@ · %@", SHMLocal(@"Photos on this day", settings[@"language"]),
        SHMNumber(count, [settings[@"digits"] integerValue])] :
        SHMLocal(@"No photos for this day", settings[@"language"]);
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = CGRectGetWidth(self.collectionView.bounds);
    NSInteger columns = width >= 600 ? 5 : 3;
    CGFloat spacing = 2;
    CGFloat side = floor((width - spacing * (columns - 1)) / columns);
    ((UICollectionViewFlowLayout *)self.collectionViewLayout).itemSize = CGSizeMake(side, side);
}
- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.assets.count;
}
- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)index {
    SHMPhotoDayCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"photo" forIndexPath:index];
    PHAsset *asset = self.assets[index.item];
    PHImageRequestOptions *options = [PHImageRequestOptions new];
    options.networkAccessAllowed = NO;
    options.deliveryMode = PHImageRequestOptionsDeliveryModeOpportunistic;
    cell.requestID = [self.imageManager requestImageForAsset:asset targetSize:CGSizeMake(240, 240)
        contentMode:PHImageContentModeAspectFill options:options resultHandler:^(UIImage *image, NSDictionary *info) {
            if (!image) return;
            dispatch_async(dispatch_get_main_queue(), ^{
                if ([self.collectionView.indexPathsForVisibleItems containsObject:index] &&
                    [self.collectionView cellForItemAtIndexPath:index] == cell) cell.imageView.image = image;
            });
        }];
    return cell;
}
- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)index {
    SHMPhotoViewerController *viewer = [[SHMPhotoViewerController alloc] initWithAsset:self.assets[index.item]];
    [self.navigationController presentViewController:[[UINavigationController alloc] initWithRootViewController:viewer]
        animated:YES completion:nil];
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
@end

static UIViewController *SHMTopViewController(UIViewController *controller) {
    UIViewController *visible = controller;
    while (visible.presentedViewController) visible = visible.presentedViewController;
    if ([visible isKindOfClass:UINavigationController.class]) return SHMTopViewController(((UINavigationController *)visible).topViewController);
    if ([visible isKindOfClass:UITabBarController.class]) return SHMTopViewController(((UITabBarController *)visible).selectedViewController);
    return visible;
}

static void SHMPresentPhotoDay(NSDate *date, NSUInteger attempts) {
    UIWindow *window = UIApplication.sharedApplication.keyWindow;
    UIViewController *top = SHMTopViewController(window.rootViewController);
    if (!top && attempts < 10) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            SHMPresentPhotoDay(date, attempts + 1);
        });
        return;
    }
    if (!top) return;
    SHMPhotoDayViewController *browser = [[SHMPhotoDayViewController alloc] initWithDate:date];
    [top presentViewController:[[UINavigationController alloc] initWithRootViewController:browser] animated:YES completion:nil];
}

void SHMShowPhotoDay(NSDate *date) {
    if (![date isKindOfClass:NSDate.class] || ![NSBundle.mainBundle.bundleIdentifier isEqual:@"com.apple.mobileslideshow"]) return;
    dispatch_async(dispatch_get_main_queue(), ^{ SHMPresentPhotoDay(date, 0); });
}
