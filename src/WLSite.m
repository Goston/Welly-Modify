//
//  WLSite.h
//  Welly
//
//  YLSite.m
//  MacBlueTelnet
//
//  Created by Lan Yung-Luen on 11/20/07.
//  Copyright 2007 yllan.org. All rights reserved.
//

#import "WLSite.h"
#import "WLGlobalConfig.h"
#import "WLTOTP.h"

// 站台已設定 2FA 密鑰時，欄位顯示的遮罩字串（不是合法的 Base32，不會與真正的密鑰混淆）
static NSString *const WLSiteTotpSecretMask = @"••••••••••••••••";

NSString *const YLSiteNameAttributeName = @"name";
NSString *const YLSiteAddressAttributeName = @"address";
NSString *const YLSiteEncodingAttributeName = @"encoding";
NSString *const YLSiteAnsiColorKeyAttributeName = @"ansicolorkey";
NSString *const YLSiteDetectDoubleByteAttributeName = @"detectdoublebyte";
NSString *const YLSiteEnableMouseAttributeName = @"enablemouse";
NSString *const YLSiteAutoReplyStringAttributeName = @"autoreplystring";
NSString *const WLSiteIdBlackListAttributeName = @"idblacklist";
NSString *const WLSiteProxyTypeAttributeName = @"proxytype";
NSString *const WLSiteProxyAddressAttributeName = @"proxyaddress";
NSString *const WLSiteAlertBeepAttributeName = @"alertbeep";

NSString *const WLDefaultAutoReplyString = @"DefaultAutoReplyString";
NSString *const WLDefaultSiteName = @"DefaultSiteName";

@implementation WLSite
@synthesize name = _name;
@synthesize address = _address;
@synthesize encoding = _encoding;
@synthesize ansiColorKey = _ansiColorKey;
@synthesize shouldDetectDoubleByte = _shouldDetectDoubleByte;
@synthesize shouldAutoReply = _shouldAutoReply;
@synthesize autoReplyString = _autoReplyString;
@synthesize shouldEnableMouse = _shouldEnableMouse;
@synthesize proxyType = _proxyType;
@synthesize proxyAddress = _proxyAddress;
@synthesize idBlacklist = _idBlacklist;
@synthesize shouldBeep = _shouldBeep;

- (id)init {
	self = [super init];
    if (self) {
        [self setName:NSLocalizedString(WLDefaultSiteName, @"Site")];

        [self setAddress:@""];
        [self setIdBlacklist:@""];

        [self setEncoding:[[WLGlobalConfig sharedInstance] defaultEncoding]];
        [self setShouldDetectDoubleByte:[[WLGlobalConfig sharedInstance] shouldDetectDoubleByte]];
        [self setShouldBeep:YES];
        [self setShouldEnableMouse:[[WLGlobalConfig sharedInstance] shouldEnableMouse]];
        [self setAnsiColorKey:[[WLGlobalConfig sharedInstance] defaultANSIColorKey]];
        [self setShouldAutoReply:NO];
        [self setAutoReplyString:NSLocalizedString(WLDefaultAutoReplyString, @"Site")];
        [self setProxyType:0];
        [self setProxyAddress:@""];
    }
    return self;
}

- (void)dealloc {
    [_name release];
    [_address release];
    [_idBlacklist release];
    [_proxyAddress release];
    [_autoReplyString release];
    [_totpSecret release];
    
    [super dealloc];
}

#pragma mark -
#pragma mark 2FA Secret
// 鑰匙圈項目以位址區分，位址一改，欄位要跟著重新顯示
+ (NSSet *)keyPathsForValuesAffectingTotpSecret {
    return [NSSet setWithObject:@"address"];
}

- (NSString *)totpSecret {
    if (_totpSecretEdited)
        return _totpSecret;
    return [WLTOTP hasSecretForAddress:_address] ? WLSiteTotpSecretMask : nil;
}

- (void)setTotpSecret:(NSString *)value {
    // 欄位內容仍是遮罩，表示使用者沒有改動
    if ([value isEqualToString:WLSiteTotpSecretMask])
        return;
    NSString *secret = nil;
    if ([value length] > 0) {
        secret = [WLTOTP normalizedSecret:value];
        if (secret == nil) {
            // 不是合法的 Base32 密鑰：不接受。欄位在送出內容的當下不會理會模型的變更通知，
            // 所以等這次編輯結束後再通知一次，讓它回到原本的內容
            NSBeep();
            [self performSelector:@selector(totpSecretDidChange) withObject:nil afterDelay:0 inModes:[NSArray arrayWithObject:NSRunLoopCommonModes]];
            return;
        }
    }
    [_totpSecret release];
    _totpSecret = [secret copy];
    _totpSecretEdited = YES;
}

// 讓站台面板的欄位重新讀取 totpSecret
- (void)totpSecretDidChange {
    [self willChangeValueForKey:@"totpSecret"];
    [self didChangeValueForKey:@"totpSecret"];
}

- (void)commitTotpSecret {
    if (!_totpSecretEdited)
        return;
    [WLTOTP setSecret:_totpSecret forAddress:_address];
    [_totpSecret release];
    _totpSecret = nil;
    _totpSecretEdited = NO;
    // 欄位改為顯示鑰匙圈裡的狀態（遮罩或空白）
    [self totpSecretDidChange];
}

+ (WLSite *)site {
    return [[WLSite new] autorelease];
}

+ (WLSite *)siteWithDictionary:(NSDictionary *)d {
    WLSite *s = [WLSite site];
    [s setName:[d valueForKey:YLSiteNameAttributeName] ?: @""];
    [s setAddress:[d valueForKey:YLSiteAddressAttributeName] ?: @""];
    [s setEncoding:(WLEncoding)[[d valueForKey:YLSiteEncodingAttributeName] unsignedShortValue]];
    [s setAnsiColorKey:(YLANSIColorKey)[[d valueForKey:YLSiteAnsiColorKeyAttributeName] unsignedShortValue]];
    [s setShouldDetectDoubleByte:[[d valueForKey:YLSiteDetectDoubleByteAttributeName] boolValue]];
    [s setShouldBeep:[[d valueForKey:WLSiteAlertBeepAttributeName] boolValue]];
	[s setShouldEnableMouse:[[d valueForKey:YLSiteEnableMouseAttributeName] boolValue]];
	[s setShouldAutoReply:NO];
	[s setAutoReplyString:[d valueForKey:YLSiteAutoReplyStringAttributeName] ?: NSLocalizedString(WLDefaultAutoReplyString, @"Site")];
    [s setIdBlacklist:[d valueForKey:WLSiteIdBlackListAttributeName] ?: @""];
    [s setProxyType:[[d valueForKey:WLSiteProxyTypeAttributeName] unsignedShortValue]];
    [s setProxyAddress:[d valueForKey:WLSiteProxyAddressAttributeName] ?: @""];
    return s;
}

- (NSDictionary *)dictionaryOfSite {
    return [NSDictionary dictionaryWithObjectsAndKeys:[self name] ?: @"",YLSiteNameAttributeName, [self address], YLSiteAddressAttributeName,
            [NSNumber numberWithUnsignedShort:[self encoding]], YLSiteEncodingAttributeName, 
            [NSNumber numberWithUnsignedShort:[self ansiColorKey]], YLSiteAnsiColorKeyAttributeName, 
            [NSNumber numberWithBool:[self shouldDetectDoubleByte]], YLSiteDetectDoubleByteAttributeName,
			[NSNumber numberWithBool:[self shouldEnableMouse]], YLSiteEnableMouseAttributeName,
            [NSNumber numberWithBool:[self shouldBeep]], WLSiteAlertBeepAttributeName,
			[self autoReplyString] ?: @"", YLSiteAutoReplyStringAttributeName,
            [self idBlacklist] ?: @"", WLSiteIdBlackListAttributeName,
            [NSNumber numberWithUnsignedShort:[self proxyType]], WLSiteProxyTypeAttributeName,
            [self proxyAddress] ?: @"", WLSiteProxyAddressAttributeName, nil];
}

- (BOOL)isDummy {
    return [_address length] == 0;
}

- (NSString *)description {
    return [NSString stringWithFormat:@"%@:%@", [self name], [self address]];
}

- (id)copyWithZone:(NSZone *)zone {
    WLSite *s = [[WLSite allocWithZone:zone] init];
    [s setName:[self name]];
    [s setAddress:[self address]];
    [s setEncoding:[self encoding]];
    [s setAnsiColorKey:[self ansiColorKey]];
    [s setShouldDetectDoubleByte:[self shouldDetectDoubleByte]];
    [s setShouldBeep:[self shouldBeep]];
	[s setShouldAutoReply:NO];
	[s setAutoReplyString:[self autoReplyString]];
	[s setShouldEnableMouse:[self shouldEnableMouse]];
    [s setProxyType:[self proxyType]];
    [s setProxyAddress:[self proxyAddress]];
    [s setIdBlacklist:[self idBlacklist]];
    return s;
}

@end
