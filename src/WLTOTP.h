//
//  WLTOTP.h
//  Welly
//
//  兩階段驗證（2FA）的限時驗證碼（TOTP，RFC 6238）計算，以及各站台密鑰的存放。
//  密鑰放在鑰匙圈，以站台位址區分，與自動登入的密碼相同；不寫進偏好設定。
//

#import <Foundation/Foundation.h>

@interface WLTOTP : NSObject

// 把使用者輸入的 Base32 密鑰整理成標準寫法（去掉空白與連字號、轉成大寫）；
// 不是合法的 Base32 就回傳 nil
+ (NSString *)normalizedSecret:(NSString *)input;

// 以 HMAC-SHA1、30 秒、6 位數算出 date 當下的驗證碼；密鑰不合法時回傳 nil
+ (NSString *)codeWithSecret:(NSString *)secret date:(NSDate *)date;

// 只查這個站台有沒有設定密鑰，不會取出密鑰本身
+ (BOOL)hasSecretForAddress:(NSString *)address;
// 取出這個站台的密鑰；沒有設定就回傳 nil
+ (NSString *)secretForAddress:(NSString *)address;
// 設定這個站台的密鑰；secret 為 nil 或空字串表示移除
+ (void)setSecret:(NSString *)secret forAddress:(NSString *)address;

@end
