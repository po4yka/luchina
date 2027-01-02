#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN


@interface ZimPage : NSObject
@property (nonatomic, readonly) NSString *path;
@property (nonatomic, readonly) NSString *title;
@property (nonatomic, readonly) NSString *type;
@property (nonatomic, readonly, nullable) NSData *data;
@end

@interface ZimArchive : NSObject
@property (nonatomic, readonly) BOOL searchesText;
- (instancetype)init NS_UNAVAILABLE;
- (nullable instancetype)initWithPath:(NSString *)path forSearch:(BOOL)forSearch NS_DESIGNATED_INITIALIZER;
- (nullable ZimPage *)mainPage;
- (nullable ZimPage *)pageAtPath:(NSString *)path withData:(BOOL)withData;
- (NSArray<ZimPage *> *)titlesMatching:(NSString *)query limit:(int)limit failed:(BOOL *)failed;
- (NSArray<ZimPage *> *)textMatching:(NSString *)query limit:(int)limit failed:(BOOL *)failed;
@end

NS_ASSUME_NONNULL_END
