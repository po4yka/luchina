#import "ZimArchive.h"

#include <memory>
#include <zim/archive.h>
#include <zim/item.h>
#include <zim/search.h>
#include <zim/suggestion.h>

// A page of a book has some hundred kilobytes. The limits stop a damaged or hostile file from using all memory.
static const zim::size_type pageLimit = 64 << 20;
static const size_t cacheLimit = 16 << 20;

static NSString *_Nullable text(const std::string &value) {
    return [[NSString alloc] initWithBytes:value.data() length:value.size() encoding:NSUTF8StringEncoding];
}

@implementation ZimPage

- (nullable instancetype)initWithItem:(const zim::Item &)item withData:(BOOL)withData {
    if (!(self = [super init])) { return nil; }
    NSString *path = text(item.getPath()), *title = text(item.getTitle()), *type = text(item.getMimetype());
    if (!path || !title || !type) { return nil; }
    _path = path;
    _title = title.length ? title : path;
    _type = type;
    if (withData) {
        if (item.getSize() > pageLimit) { return nil; }
        const zim::Blob blob = item.getData();
        _data = [NSData dataWithBytes:blob.data() length:blob.size()];
    }
    return self;
}

@end

@implementation ZimArchive {
    std::unique_ptr<zim::Archive> _archive;
}

- (nullable instancetype)initWithPath:(NSString *)path forSearch:(BOOL)forSearch {
    if (!(self = [super init])) { return nil; }
    try {
        zim::setClusterCacheMaxSize(cacheLimit);
        _archive = std::make_unique<zim::Archive>(std::string(path.fileSystemRepresentation), zim::OpenConfig().preloadXapianDb(forSearch));
        _searchesText = _archive->hasFulltextIndex();
    } catch (...) {
        return nil;
    }
    return self;
}

- (nullable ZimPage *)mainPage {
    try {
        return [[ZimPage alloc] initWithItem:_archive->getMainEntry().getItem(true) withData:NO];
    } catch (...) {
        return nil;
    }
}

- (nullable ZimPage *)pageAtPath:(NSString *)path withData:(BOOL)withData {
    const char *name = path.UTF8String;
    if (!name) { return nil; }
    try {
        return [[ZimPage alloc] initWithItem:_archive->getEntryByPath(std::string(name)).getItem(true) withData:withData];
    } catch (...) {
        return nil;
    }
}

- (NSArray<ZimPage *> *)titlesMatching:(NSString *)query limit:(int)limit failed:(BOOL *)failed {
    NSMutableArray<ZimPage *> *found = [NSMutableArray array];
    const char *words = query.UTF8String;
    if (!words) { return found; }
    try {
        const auto results = zim::SuggestionSearcher(*_archive).suggest(words).getResults(0, limit);
        for (auto item = results.begin(); item != results.end(); ++item) {
            ZimPage *page = [[ZimPage alloc] initWithItem:item.getEntry().getItem(true) withData:NO];
            if (page) { [found addObject:page]; }
        }
    } catch (...) {
        *failed = YES;
    }
    return found;
}

- (NSArray<ZimPage *> *)textMatching:(NSString *)query limit:(int)limit failed:(BOOL *)failed {
    NSMutableArray<ZimPage *> *found = [NSMutableArray array];
    const char *words = query.UTF8String;
    if (!words || !_searchesText) { return found; }
    try {
        const auto results = zim::Searcher(*_archive).search(zim::Query(words)).getResults(0, limit);
        for (auto item = results.begin(); item != results.end(); ++item) {
            ZimPage *page = [[ZimPage alloc] initWithItem:(*item).getItem(true) withData:NO];
            if (page) { [found addObject:page]; }
        }
    } catch (...) {
        *failed = YES;
    }
    return found;
}

@end
