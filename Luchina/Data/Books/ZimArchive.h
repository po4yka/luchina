#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// The only connection to CoreKiwix. Only `BookReader` uses it, so the library can be removed.
// Each method catches all C++ errors, because a book is untrusted data. `nil` means that the book does not contain a correct value.

@interface ZimPage : NSObject
@property (nonatomic, readonly) NSString *path;
@property (nonatomic, readonly) NSString *title;
@property (nonatomic, readonly) NSString *type;
/// `nil` if the caller did not ask for the content.
@property (nonatomic, readonly, nullable) NSData *data;
@end

@interface ZimArchive : NSObject
@property (nonatomic, readonly) BOOL searchesText;
- (instancetype)init NS_UNAVAILABLE;
/// Loads the search index only for a search, because a damaged index can block the library.
- (nullable instancetype)initWithPath:(NSString *)path forSearch:(BOOL)forSearch NS_DESIGNATED_INITIALIZER;
- (nullable ZimPage *)mainPage;
/// Follows redirects. The path in the result is the path of the last entry.
- (nullable ZimPage *)pageAtPath:(NSString *)path withData:(BOOL)withData;
/// `failed` becomes true after an error. The results before the error stay useful.
- (NSArray<ZimPage *> *)titlesMatching:(NSString *)query limit:(int)limit failed:(BOOL *)failed;
- (NSArray<ZimPage *> *)textMatching:(NSString *)query limit:(int)limit failed:(BOOL *)failed;
@end

NS_ASSUME_NONNULL_END
