#import "JawalySMSService.h"
#import <math.h>

static NSError *JawalyError(NSInteger code, NSString *message) {
    return [NSError errorWithDomain:@"com.4jawaly.sms" code:code
                           userInfo:@{NSLocalizedDescriptionKey: message}];
}

static BOOL Blank(id value) {
    if (![value isKindOfClass:NSString.class]) return YES;
    return [value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length == 0;
}

@interface JawalySMSService ()
@property (nonatomic, copy) NSString *authorization;
@end

@implementation JawalySMSService

- (instancetype)initWithAppID:(NSString *)appID appSecret:(NSString *)appSecret {
    self = [super init];
    if (self && !Blank(appID) && !Blank(appSecret)) {
        NSString *credentials = [NSString stringWithFormat:@"%@:%@", appID, appSecret];
        NSData *bytes = [credentials dataUsingEncoding:NSUTF8StringEncoding];
        _authorization = [@"Basic " stringByAppendingString:[bytes base64EncodedStringWithOptions:0]];
    }
    return self;
}

- (void)request:(NSString *)path
           body:(NSDictionary *)body
     completion:(void (^)(NSDictionary *, NSError *))completion {
    if (!self.authorization) {
        completion(nil, JawalyError(-1, @"Missing credentials"));
        return;
    }
    NSString *base = @"https://api-sms.4jawaly.com/api/v1/account/area/";
    NSURL *url = [NSURL URLWithString:[base stringByAppendingString:path]];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
        cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:30];
    [request setValue:self.authorization forHTTPHeaderField:@"Authorization"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    if (body) {
        request.HTTPMethod = @"POST";
        [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
        NSError *error = nil;
        request.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:&error];
        if (error) { completion(nil, error); return; }
    }
    [[NSURLSession.sharedSession dataTaskWithRequest:request completionHandler:
      ^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) { completion(nil, error); return; }
        NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class]
            ? ((NSHTTPURLResponse *)response).statusCode : 0;
        if (status < 200 || status >= 300) {
            completion(nil, JawalyError(status, [NSString stringWithFormat:@"HTTP %ld", (long)status]));
            return;
        }
        NSError *decodeError = nil;
        id json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:&decodeError] : nil;
        if (![json isKindOfClass:NSDictionary.class]) {
            completion(nil, decodeError ?: JawalyError(-1, @"Invalid JSON response"));
            return;
        }
        if (json[@"code"] && ![[json[@"code"] description] isEqualToString:@"200"]) {
            completion(nil, JawalyError(-1, Blank(json[@"message"]) ? @"API error" : json[@"message"]));
            return;
        }
        completion(json, nil);
    }] resume];
}

- (void)sendSMSWithMessage:(NSString *)message
                   numbers:(NSArray<NSString *> *)numbers
                    sender:(NSString *)sender
                completion:(void (^)(NSString * _Nullable, NSError * _Nullable))completion {
    if (Blank(message) || Blank(sender) || numbers.count == 0) {
        completion(nil, JawalyError(-1, @"Message, sender and recipients are required"));
        return;
    }
    for (NSString *number in numbers) {
        if (Blank(number)) { completion(nil, JawalyError(-1, @"Empty recipient")); return; }
    }
    NSDictionary *sms = @{@"text": message, @"sender": sender, @"numbers": numbers};
    [self request:@"sms/send" body:@{@"messages": @[sms]} completion:^(NSDictionary *json, NSError *error) {
        if (error) { completion(nil, error); return; }
        id messages = json[@"messages"];
        id first = [messages isKindOfClass:NSArray.class] ? [messages firstObject] : nil;
        if ([first isKindOfClass:NSDictionary.class] && !Blank(first[@"err_text"])) {
            completion(nil, JawalyError(-1, first[@"err_text"]));
            return;
        }
        id job = json[@"job_id"];
        if ([job isKindOfClass:NSNumber.class]) job = [job stringValue];
        if (Blank(job)) { completion(nil, JawalyError(-1, @"Missing job_id")); return; }
        completion(job, nil);
    }];
}

- (void)checkBalanceWithCompletion:(void (^)(double, NSError * _Nullable))completion {
    [self request:@"me/packages" body:nil completion:^(NSDictionary *json, NSError *error) {
        if (error) { completion(0, error); return; }
        id value = json[@"total_balance"];
        NSScanner *scanner = [NSScanner scannerWithString:[value description] ?: @""];
        scanner.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        double balance;
        if (![scanner scanDouble:&balance] || !scanner.isAtEnd || !isfinite(balance)) {
            completion(0, JawalyError(-1, @"Invalid total_balance"));
            return;
        }
        completion(balance, nil);
    }];
}

- (void)getSendersWithCompletion:(void (^)(NSArray<NSString *> * _Nullable, NSError * _Nullable))completion {
    [self request:@"senders" body:nil completion:^(NSDictionary *json, NSError *error) {
        if (error) { completion(nil, error); return; }
        if (![json[@"items"] isKindOfClass:NSArray.class]) {
            completion(nil, JawalyError(-1, @"Missing items"));
            return;
        }
        NSMutableArray *names = [NSMutableArray array];
        for (id item in json[@"items"]) {
            if (![item isKindOfClass:NSDictionary.class] || Blank(item[@"sender_name"])) {
                completion(nil, JawalyError(-1, @"Missing sender_name"));
                return;
            }
            [names addObject:item[@"sender_name"]];
        }
        completion([names copy], nil);
    }];
}

@end
