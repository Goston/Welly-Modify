//
//  WLTOTP.m
//  Welly
//

#import "WLTOTP.h"
#import <CommonCrypto/CommonHMAC.h>
#import <Security/Security.h>

// 鑰匙圈項目的服務名稱；自動登入的密碼用的是 "Welly"，兩者以站台位址為帳號各存一筆
static const char *const WLTOTPKeychainService = "Welly 2FA";

static const NSTimeInterval WLTOTPStep = 30;

// 找出這個站台的鑰匙圈項目；passwordLength、passwordData 傳 NULL 時只找項目、不取出內容
static OSStatus WLTOTPFindItem(NSString *address, UInt32 *length, void **data, SecKeychainItemRef *item) {
    const char *account = [address UTF8String];
    if (account == NULL || *account == '\0')
        return errSecItemNotFound;
    return SecKeychainFindGenericPassword(NULL,
                                          (UInt32)strlen(WLTOTPKeychainService), WLTOTPKeychainService,
                                          (UInt32)strlen(account), account,
                                          length, data,
                                          item);
}

// 解開標準寫法的 Base32（RFC 4648，不含補位字元）
static NSData *WLTOTPDecodeBase32(NSString *secret) {
    NSMutableData *data = [NSMutableData data];
    uint32_t buffer = 0;
    int bits = 0;
    for (NSUInteger i = 0; i < [secret length]; i++) {
        unichar ch = [secret characterAtIndex:i];
        uint32_t value;
        if (ch >= 'A' && ch <= 'Z')
            value = ch - 'A';
        else if (ch >= '2' && ch <= '7')
            value = ch - '2' + 26;
        else
            return nil;
        buffer = (buffer << 5) | value;
        bits += 5;
        if (bits >= 8) {
            uint8_t byte = (uint8_t)(buffer >> (bits - 8));
            [data appendBytes:&byte length:1];
            bits -= 8;
        }
    }
    return data;
}

@implementation WLTOTP

+ (NSString *)normalizedSecret:(NSString *)input {
    NSMutableString *secret = [NSMutableString string];
    for (NSUInteger i = 0; i < [input length]; i++) {
        unichar ch = [input characterAtIndex:i];
        if (ch == ' ' || ch == '\t' || ch == '\r' || ch == '\n' || ch == '-')
            continue;
        if (ch == '=')      // 補位字元之後不會再有內容
            break;
        if (ch >= 'a' && ch <= 'z')
            ch = ch - 'a' + 'A';
        if (!((ch >= 'A' && ch <= 'Z') || (ch >= '2' && ch <= '7')))
            return nil;
        [secret appendFormat:@"%C", ch];
    }
    // 至少要能解出一個位元組
    return [secret length] >= 2 ? secret : nil;
}

+ (NSString *)codeWithSecret:(NSString *)secret date:(NSDate *)date {
    NSString *normalized = [self normalizedSecret:secret];
    if (normalized == nil)
        return nil;
    NSData *key = WLTOTPDecodeBase32(normalized);

    // 計數器是 8 個位元組的大端序整數
    uint64_t counter = (uint64_t)floor([date timeIntervalSince1970] / WLTOTPStep);
    uint8_t message[8];
    for (int i = 7; i >= 0; i--) {
        message[i] = (uint8_t)(counter & 0xFF);
        counter >>= 8;
    }

    uint8_t hmac[CC_SHA1_DIGEST_LENGTH];
    CCHmac(kCCHmacAlgSHA1, [key bytes], [key length], message, sizeof(message), hmac);

    // 動態截取（RFC 4226）：最後 4 個位元決定從哪裡取 31 個位元
    int offset = hmac[CC_SHA1_DIGEST_LENGTH - 1] & 0x0F;
    uint32_t truncated = ((uint32_t)(hmac[offset] & 0x7F) << 24) |
                         ((uint32_t)hmac[offset + 1] << 16) |
                         ((uint32_t)hmac[offset + 2] << 8) |
                         (uint32_t)hmac[offset + 3];
    return [NSString stringWithFormat:@"%06u", truncated % 1000000];
}

+ (BOOL)hasSecretForAddress:(NSString *)address {
    SecKeychainItemRef item = NULL;
    OSStatus status = WLTOTPFindItem(address, NULL, NULL, &item);
    if (item)
        CFRelease(item);
    return status == noErr;
}

+ (NSString *)secretForAddress:(NSString *)address {
    UInt32 length = 0;
    void *data = NULL;
    if (WLTOTPFindItem(address, &length, &data, NULL) != noErr)
        return nil;
    NSString *secret = [[[NSString alloc] initWithBytes:data length:length encoding:NSUTF8StringEncoding] autorelease];
    SecKeychainItemFreeContent(NULL, data);
    return secret;
}

+ (void)setSecret:(NSString *)secret forAddress:(NSString *)address {
    const char *account = [address UTF8String];
    if (account == NULL || *account == '\0')
        return;
    // 與設定自動登入密碼的做法相同：先刪掉舊的項目，再新增
    SecKeychainItemRef item = NULL;
    if (WLTOTPFindItem(address, NULL, NULL, &item) == noErr) {
        SecKeychainItemDelete(item);
        CFRelease(item);
    }
    const char *value = [secret UTF8String];
    if (value == NULL || *value == '\0')
        return;
    OSStatus status = SecKeychainAddGenericPassword(NULL,
                                                    (UInt32)strlen(WLTOTPKeychainService), WLTOTPKeychainService,
                                                    (UInt32)strlen(account), account,
                                                    (UInt32)strlen(value), value,
                                                    NULL);
    if (status != noErr)
        NSLog(@"Failed to save the 2FA secret to the keychain: %d", (int)status);
}

@end
