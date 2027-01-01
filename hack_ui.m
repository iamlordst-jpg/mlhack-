#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

extern int hack_patch_count(void);
extern int hack_il2cpp_ready(void);
extern const char *hack_log_path(void);

@interface HackPanel : UIView
@property(nonatomic,strong) UILabel *status;
@property(nonatomic,strong) UILabel *patches;
@property(nonatomic,strong) UIView *body;
@property(nonatomic,strong) UIButton *collapse;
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

        UIView *header=[[UIView alloc] initWithFrame:CGRectMake(0,0,250,46)];
        UILabel *name=[[UILabel alloc] initWithFrame:CGRectMake(15,0,175,46)];
        name.text=@"HACK  /  IL2CPP";
        name.textColor=UIColor.whiteColor;
        name.font=[UIFont systemFontOfSize:13 weight:UIFontWeightBold];
        [header addSubview:name];

        self.collapse=[UIButton buttonWithType:UIButtonTypeSystem];
        self.collapse.frame=CGRectMake(208,5,34,34);
        [self.collapse setTitle:@"−" forState:UIControlStateNormal];
        self.collapse.titleLabel.font=[UIFont systemFontOfSize:22 weight:UIFontWeightMedium];
        [self.collapse setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        [self.collapse addTarget:self action:@selector(toggle) forControlEvents:UIControlEventTouchUpInside];
        [header addSubview:self.collapse];
        [self addSubview:header];

        UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)];
        [header addGestureRecognizer:pan];

        self.body=[[UIView alloc] initWithFrame:CGRectMake(0,46,250,130)];
        [self addSubview:self.body];

        self.status=[[UILabel alloc] initWithFrame:CGRectMake(15,8,220,24)];
        self.status.font=[UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
        [self.body addSubview:self.status];

        self.patches=[[UILabel alloc] initWithFrame:CGRectMake(15,34,220,22)];
        self.patches.textColor=[UIColor colorWithWhite:.78 alpha:1];
        self.patches.font=[UIFont systemFontOfSize:12];
        [self.body addSubview:self.patches];

        UIButton *logs=[UIButton buttonWithType:UIButtonTypeSystem];
        logs.frame=CGRectMake(15,68,105,34);
        [logs setTitle:@"View log" forState:UIControlStateNormal];
        [logs setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        logs.backgroundColor=[UIColor colorWithRed:.18 green:.38 blue:.72 alpha:1];
        logs.layer.cornerRadius=8;
        [logs addTarget:self action:@selector(showLog) forControlEvents:UIControlEventTouchUpInside];
        [self.body addSubview:logs];

        UIButton *hide=[UIButton buttonWithType:UIButtonTypeSystem];
        hide.frame=CGRectMake(130,68,105,34);
        [hide setTitle:@"Hide menu" forState:UIControlStateNormal];
        [hide setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        hide.backgroundColor=[UIColor colorWithWhite:.22 alpha:1];
        hide.layer.cornerRadius=8;
        [hide addTarget:self action:@selector(hideMenu) forControlEvents:UIControlEventTouchUpInside];
        [self.body addSubview:hide];

        [self refresh];
    }
    return self;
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

@interface HackOverlayController : UIViewController @end
@implementation HackOverlayController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor=UIColor.clearColor;
    HackPanel *panel=[[HackPanel alloc] initWithFrame:CGRectMake(18,120,250,176)];
    [self.view addSubview:panel];
    [NSTimer scheduledTimerWithTimeInterval:1 target:panel selector:@selector(refresh) userInfo:nil repeats:YES];
}
- (BOOL)prefersStatusBarHidden { return YES; }
@end

static UIWindow *hackWindow;
__attribute__((constructor)) static void hack_ui_start(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (@available(iOS 13.0,*)) {
            UIWindowScene *scene=(UIWindowScene *)UIApplication.sharedApplication.connectedScenes.anyObject;
            if (!scene) return;
            hackWindow=[[UIWindow alloc] initWithWindowScene:scene];
        } else {
            hackWindow=[[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
        }
        hackWindow.frame=UIScreen.mainScreen.bounds;
        hackWindow.windowLevel=UIWindowLevelAlert+1;
        hackWindow.backgroundColor=UIColor.clearColor;
        hackWindow.rootViewController=[HackOverlayController new];
        [hackWindow makeKeyAndVisible];
    });
}
