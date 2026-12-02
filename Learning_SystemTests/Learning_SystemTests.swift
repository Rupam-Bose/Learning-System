//
//  Learning_SystemTests.swift
//  Learning_SystemTests
//
//  Unit tests for value-type models, Codable serialization,
//  permission checks, and search filtering.
//

import XCTest
@testable import Learning_System

final class Learning_SystemTests: XCTestCase {

    func testBlogReadPermissions() {
        let blog = Blog(
            id: "blog-1",
            title: "Swift Value Types",
            content: "Structs are copied when assigned.",
            authorId: "author-1",
            authorEmail: "author@example.com",
            approvedReaderIds: ["reader-approved"]
        )

        XCTAssertTrue(blog.canRead(userId: "author-1"))
        XCTAssertTrue(blog.canRead(userId: "reader-approved"))
        XCTAssertFalse(blog.canRead(userId: "reader-other"))
        XCTAssertFalse(blog.canRead(userId: nil))
        XCTAssertTrue(blog.isOwned(by: "author-1"))
        XCTAssertFalse(blog.isOwned(by: "reader-approved"))
    }

    func testBlogPreviewExcerpt() {
        let shortBlog = Blog(
            title: "Short",
            content: "Brief content here.",
            authorId: "u1",
            authorEmail: "author@test.com"
        )
        XCTAssertEqual(shortBlog.previewExcerpt, "Brief content here.")

        let longContent = String(repeating: "SwiftUI and Firebase are great together. ", count: 10)
        let longBlog = Blog(
            title: "Long",
            content: longContent,
            authorId: "u1",
            authorEmail: "author@test.com"
        )
        XCTAssertTrue(longBlog.previewExcerpt.hasSuffix("..."))
        XCTAssertLessThanOrEqual(longBlog.previewExcerpt.count, 143)
    }

    func testBlogSearchFilteringByTitleAndAuthor() {
        let swiftBlog = Blog(
            id: "1",
            title: "SwiftUI NavigationStack Guide",
            content: "Details",
            authorId: "u1",
            authorEmail: "alice@example.com"
        )
        let firebaseBlog = Blog(
            id: "2",
            title: "Firestore Security Basics",
            content: "Details",
            authorId: "u2",
            authorEmail: "bob@example.com"
        )

        let allBlogs = [swiftBlog, firebaseBlog]

        XCTAssertEqual(BlogSearchHelper.filterBlogs(allBlogs, query: "").count, 2)
        XCTAssertEqual(BlogSearchHelper.filterBlogs(allBlogs, query: "  navigation ").map(\.id), ["1"])
        XCTAssertEqual(BlogSearchHelper.filterBlogs(allBlogs, query: "bob@").map(\.id), ["2"])
        XCTAssertTrue(BlogSearchHelper.filterBlogs(allBlogs, query: "nonexistent").isEmpty)
    }

    func testReadRequestStatusHelpers() {
        let pending = ReadRequest(
            id: "r1",
            blogId: "b1",
            blogTitle: "Topic",
            requesterId: "u2",
            requesterEmail: "reader@example.com",
            authorId: "u1",
            status: ReadRequestStatus.pending.rawValue
        )
        XCTAssertTrue(pending.isPending)
        XCTAssertFalse(pending.isApproved)
        XCTAssertFalse(pending.isRejected)

        var approved = pending
        approved.status = ReadRequestStatus.approved.rawValue
        XCTAssertTrue(approved.isApproved)
    }

    func testCodableRoundTrip() throws {
        let profile = UserProfile(uid: "u1", email: "a@b.com", displayName: "Alice")
        let encodedProfile = try JSONEncoder().encode(profile)
        let decodedProfile = try JSONDecoder().decode(UserProfile.self, from: encodedProfile)
        XCTAssertEqual(decodedProfile.uid, "u1")
        XCTAssertEqual(decodedProfile.displayName, "Alice")

        let blog = Blog(
            title: "Codable Test",
            content: "Body",
            authorId: "u1",
            authorEmail: "a@b.com",
            approvedReaderIds: ["u2"]
        )
        let encodedBlog = try JSONEncoder().encode(blog)
        let decodedBlog = try JSONDecoder().decode(Blog.self, from: encodedBlog)
        XCTAssertEqual(decodedBlog.title, "Codable Test")
        XCTAssertEqual(decodedBlog.approvedReaderIds, ["u2"])
    }
}
