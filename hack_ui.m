#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

extern int hack_patch_count(void);
extern int hack_il2cpp_ready(void);
extern const char *hack_log_path(void);

@interface HackPanel : UIView
@property(nonatomic,strong) UILabel *status;
@property(nonatomic,strong) UILabel *patches;
@property(nonatomic,strong) UIView *body;
@property(nonatomic,strong) UIView *header;
@property(nonatomic,strong) UIButton *collapse;
@property(nonatomic,strong) UIButton *logsButton;
@property(nonatomic,strong) UIButton *hideButton;
@property(nonatomic,assign) BOOL minimized;
@end

@implementation HackPanel
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.backgroundColor=[UIColor colorWithWhite:0.075 alpha:0.94];
        self.layer.cornerRadius=16;
        self.layer.borderWidth=1;
        self.layer.borderColor=[UIColor colorWithWhite:1 alpha:0.14].CGColor;
        self.layer.shadowColor=UIColor.blackColor.CGColor;
        self.layer.shadowOpacity=.35;
        self.layer.shadowRadius=14;
        self.layer.shadowOffset=CGSizeMake(0,5);

        self.header=[[UIView alloc] initWithFrame:CGRectMake(0,0,250,46)];
        self.header.backgroundColor=UIColor.clearColor;
        UILabel *name=[[UILabel alloc] initWithFrame:CGRectMake(15,0,175,46)];
        name.text=@"HACK  /  IL2CPP";
        name.textColor=UIColor.whiteColor;
        name.font=[UIFont systemFontOfSize:13 weight:UIFontWeightBold];
        name.userInteractionEnabled=NO;
        [self.header addSubview:name];

        self.collapse=[UIButton buttonWithType:UIButtonTypeSystem];
        self.collapse.frame=CGRectMake(208,5,34,34);
        [self.collapse setTitle:@"−" forState:UIControlStateNormal];
        self.collapse.titleLabel.font=[UIFont systemFontOfSize:22 weight:UIFontWeightMedium];
        [self.collapse setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        [self.collapse addTarget:self action:@selector(toggle) forControlEvents:UIControlEventTouchUpInside];
        [self.header addSubview:self.collapse];
        [self addSubview:self.header];

        UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)];
        [self.header addGestureRecognizer:pan];

        self.body=[[UIView alloc] initWithFrame:CGRectMake(0,46,250,130)];
        self.body.userInteractionEnabled=YES;
        [self addSubview:self.body];

        self.status=[[UILabel alloc] initWithFrame:CGRectMake(15,8,220,24)];
        self.status.font=[UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
        self.status.userInteractionEnabled=NO;
        [self.body addSubview:self.status];

        self.patches=[[UILabel alloc] initWithFrame:CGRectMake(15,34,220,22)];
        self.patches.textColor=[UIColor colorWithWhite:.78 alpha:1];
        self.patches.font=[UIFont systemFontOfSize:12];
        self.patches.userInteractionEnabled=NO;
        [self.body addSubview:self.patches];

        self.logsButton=[UIButton buttonWithType:UIButtonTypeSystem];
        self.logsButton.frame=CGRectMake(15,68,105,34);
        [self.logsButton setTitle:@"View log" forState:UIControlStateNormal];
        [self.logsButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        self.logsButton.backgroundColor=[UIColor colorWithRed:.18 green:.38 blue:.72 alpha:1];
        self.logsButton.layer.cornerRadius=8;
        [self.logsButton addTarget:self action:@selector(showLog) forControlEvents:UIControlEventTouchUpInside];
        [self.body addSubview:self.logsButton];

        self.hideButton=[UIButton buttonWithType:UIButtonTypeSystem];
        self.hideButton.frame=CGRectMake(130,68,105,34);
        [self.hideButton setTitle:@"Hide menu" forState:UIControlStateNormal];
        [self.hideButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        self.hideButton.backgroundColor=[UIColor colorWithWhite:.22 alpha:1];
        self.hideButton.layer.cornerRadius=8;
        [self.hideButton addTarget:self action:@selector(hideMenu) forControlEvents:UIControlEventTouchUpInside];
        [self.body addSubview:self.hideButton];

        [self refresh];
    }
    return self;
}

// Only the draggable header and actual buttons intercept game touches.
// The transparent panel background and status labels pass touches through.
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    if (CGRectContainsPoint(self.header.frame,point)) return YES;
    if (!self.minimized) {
        CGRect logRect=[self.logsButton convertRect:self.logsButton.bounds toView:self];
        CGRect hideRect=[self.hideButton convertRect:self.hideButton.bounds toView:self];
        if (CGRectContainsPoint(logRect,point) || CGRectContainsPoint(hideRect,point)) return YES;
    }
    return NO;
}
- (void)refresh {
    BOOL ready=hack_il2cpp_ready();
    self.status.text=ready?@"●  IL2CPP symbols resolved":@"○  Waiting for IL2CPP symbols";
    self.status.textColor=ready?[UIColor colorWithRed:.30 green:.88 blue:.55 alpha:1]:UIColor.systemYellowColor;
    self.patches.text=[NSString stringWithFormat:@"Patched methods: %d",hack_patch_count()];
}
- (void)toggle {
    self.minimized=!self.minimized;
    self.body.hidden=self.minimized;
    self.frame=CGRectMake(self.frame.origin.x,self.frame.origin.y,250,self.minimized?46:176);
    [self.collapse setTitle:self.minimized?@"+":@"−" forState:UIControlStateNormal];
}
- (void)drag:(UIPanGestureRecognizer *)g {
    UIView *v=self.superview;
    CGPoint p=[g translationInView:v];
    if (g.state==UIGestureRecognizerStateChanged) {
        self.center=CGPointMake(self.center.x+p.x,self.center.y+p.y);
        [g setTranslation:CGPointZero inView:v];
        CGFloat minX=8, minY=8;
        CGFloat maxX=MAX(minX,v.bounds.size.width-self.bounds.size.width-8);
        CGFloat maxY=MAX(minY,v.bounds.size.height-self.bounds.size.height-8);
        self.center=CGPointMake(MIN(MAX(self.center.x,minX+self.bounds.size.width/2),maxX+self.bounds.size.width/2),
                                MIN(MAX(self.center.y,minY+self.bounds.size.height/2),maxY+self.bounds.size.height/2));
    }
}
- (void)hideMenu {
    self.hidden=YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(4*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ self.hidden=NO; });
}
- (void)showLog {
    const char *p=hack_log_path();
    NSString *path=p?[NSString stringWithUTF8String:p]:nil;
    NSString *s=path?[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil]:nil;
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"hack.log" message:(s.length?s:@"No log entries yet.") preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleCancel handler:nil]];
    UIViewController *top=UIApplication.sharedApplication.keyWindow.rootViewController;
    while(top.presentedViewController) top=top.presentedViewController;
    [top presentViewController:a animated:YES completion:nil];
}
@end

// A separate overlay window must not consume touches outside the panel's controls.
@interface HackPassthroughWindow : UIWindow @end
@implementation HackPassthroughWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit=[super hitTest:point withEvent:event];
    if (hit==self.rootViewController.view || hit==nil) return nil;
    return hit;
}
@end

@interface HackOverlayController : UIViewController @end
@implementation HackOverlayController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor=UIColor.clearColor;
    self.view.userInteractionEnabled=YES;
    CGSize s=self.view.bounds.size;
    CGFloat x=MAX(8,s.width-262);
    HackPanel *panel=[[HackPanel alloc] initWithFrame:CGRectMake(x,12,250,176)];
    panel.autoresizingMask=UIViewAutoresizingFlexibleLeftMargin|UIViewAutoresizingFlexibleBottomMargin;
    [self.view addSubview:panel];
    [NSTimer scheduledTimerWithTimeInterval:1 target:panel selector:@selector(refresh) userInfo:nil repeats:YES];
}
- (BOOL)prefersStatusBarHidden { return YES; }
- (BOOL)shouldAutorotate { return YES; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskAll; }
@end

static HackPassthroughWindow *hackWindow;
__attribute__((constructor)) static void hack_ui_start(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (@available(iOS 13.0,*)) {
            UIWindowScene *scene=(UIWindowScene *)UIApplication.sharedApplication.connectedScenes.anyObject;
            if (!scene) return;
            hackWindow=[[HackPassthroughWindow alloc] initWithWindowScene:scene];
        } else {
            hackWindow=[[HackPassthroughWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
        }
        hackWindow.frame=UIScreen.mainScreen.bounds;
        hackWindow.windowLevel=UIWindowLevelAlert+1;
        hackWindow.backgroundColor=UIColor.clearColor;
        hackWindow.rootViewController=[HackOverlayController new];
        // Do not make the overlay the key window; leave the game as the key window.
        hackWindow.hidden=NO;
    });
}
