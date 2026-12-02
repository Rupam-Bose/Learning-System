import XCTest
@testable import BlogModels

final class BlogLogicTests: XCTestCase {
    func testBlogPermissionsAndOwnership() {
        let blog = Blog(
            id: "blog-1",
            title: "Swift Concurrency Alternatives",
            content: "Using completion handlers cleanly in iOS 16.",
            authorId: "author-1",
            authorEmail: "author@example.com",
            approvedReaderIds: ["reader-1"]
        )

        XCTAssertTrue(blog.canRead(userId: "author-1"))
        XCTAssertTrue(blog.canRead(userId: "reader-1"))
        XCTAssertFalse(blog.canRead(userId: "reader-2"))
        XCTAssertFalse(blog.canRead(userId: nil))
        XCTAssertTrue(blog.isOwned(by: "author-1"))
        XCTAssertFalse(blog.isOwned(by: "reader-1"))
        XCTAssertEqual(blog.previewExcerpt, "Using completion handlers cleanly in iOS 16.")
    }

    func testBlogSearchHelper() {
        let b1 = Blog(id: "1", title: "NavigationStack Deep Dive", content: "Body", authorId: "u1", authorEmail: "alice@example.com")
        let b2 = Blog(id: "2", title: "Firebase Firestore Codable", content: "Body", authorId: "u2", authorEmail: "bob@example.com")

        XCTAssertEqual(BlogSearchHelper.filterBlogs([b1, b2], query: "navigation").map(\.id), ["1"])
        XCTAssertEqual(BlogSearchHelper.filterBlogs([b1, b2], query: "bob@").map(\.id), ["2"])
        XCTAssertEqual(BlogSearchHelper.filterBlogs([b1, b2], query: "  ").count, 2)
    }

    func testCodableModelsRoundTrip() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let request = ReadRequest(
            id: "req-1",
            blogId: "blog-1",
            blogTitle: "Topic",
            requesterId: "u2",
            requesterEmail: "reader@example.com",
            authorId: "u1",
            status: ReadRequestStatus.pending.rawValue
        )

        let data = try encoder.encode(request)
        let decoded = try decoder.decode(ReadRequest.self, from: data)
        XCTAssertEqual(decoded.blogId, "blog-1")
        XCTAssertTrue(decoded.isPending)

        let profile = UserProfile(id: "u1", uid: "u1", email: "alice@example.com", displayName: "Alice")
        let profileData = try encoder.encode(profile)
        let decodedProfile = try decoder.decode(UserProfile.self, from: profileData)
        XCTAssertEqual(decodedProfile.displayName, "Alice")
    }
}
