//
//  WLSite.h
//  Welly
//
//  YLSite.h
//  MacBlueTelnet
//
//  Created by Lan Yung-Luen on 11/20/07.
//  Copyright 2007 yllan.org. All rights reserved.
//

#import <Cocoa/Cocoa.h>
#import "CommonType.h"

@interface WLSite : NSObject {
    NSString *_name;
    NSString *_address;
    WLEncoding _encoding;
    YLANSIColorKey _ansiColorKey;
    BOOL _shouldDetectDoubleByte;
	BOOL _shouldAutoReply;
    BOOL _shouldBeep;
	BOOL _shouldEnableMouse;
	NSString *_autoReplyString;
    NSString *_idBlacklist;
    WLProxyType _proxyType;
    NSString *_proxyAddress;
    // 在站台面板輸入、還沒寫進鑰匙圈的 2FA 密鑰
    NSString *_totpSecret;
    BOOL _totpSecretEdited;
}

@property (readwrite, copy) NSString *name;
@property (readwrite, copy) NSString *address;
@property (readwrite, assign) WLEncoding encoding;
@property (readwrite, assign) YLANSIColorKey ansiColorKey;
@property (readwrite, assign) BOOL shouldDetectDoubleByte;
@property (readwrite, assign) BOOL shouldBeep;
@property (readwrite, assign) BOOL shouldAutoReply;
@property (readwrite, copy) NSString *autoReplyString;
@property (readwrite, copy) NSString *idBlacklist;
@property (readwrite, assign) BOOL shouldEnableMouse;
@property (readwrite, assign) WLProxyType proxyType;
@property (readwrite, copy) NSString *proxyAddress;
// 2FA 密鑰，給站台面板的欄位用。密鑰存放在鑰匙圈（見 WLTOTP）而不是偏好設定：
// 讀取時不會取出真正的密鑰，已設定就回傳固定的遮罩字串；
// 設定的值只是暫存，呼叫 commitTotpSecret 才會寫進鑰匙圈
@property (readwrite, copy, nonatomic) NSString *totpSecret;
- (void)commitTotpSecret;

+ (WLSite *)site;
+ (WLSite *)siteWithDictionary:(NSDictionary *)d;
- (NSDictionary *)dictionaryOfSite ;

- (BOOL)isDummy;
@end
