//
//  Models.swift
//  Learning_System
//

import Foundation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

#if !canImport(FirebaseFirestore)
@propertyWrapper
public struct DocumentID<Value: Codable & Hashable>: Codable, Hashable {
    public var wrappedValue: Value?
    public init(wrappedValue: Value? = nil) { self.wrappedValue = wrappedValue }
}
#endif

// MARK: - Collection Names (Type Properties)

enum FirestoreCollections {
    static let users = "users"
    static let blogs = "blogs"
    static let readRequests = "readRequests"
}

// MARK: - Protocol

protocol AuthoredContent {
    var authorId: String { get }
    var authorEmail: String { get }
}

extension AuthoredContent {
    func isOwned(by userId: String?) -> Bool {
        guard let userId = userId, !userId.isEmpty else { return false }
        return authorId == userId
    }
}

// MARK: - Timestamp Helper

extension Date {
    static var wholeSecondNow: Date {
        Date(timeIntervalSince1970: Date().timeIntervalSince1970.rounded(.towardZero))
    }
}

// MARK: - Navigation & Status

enum FeedDestination: Hashable {
    case profileAndRequests
}

enum ReadRequestStatus: String, Codable {
    case pending
    case approved
    case rejected
}

// MARK: - Models

struct UserProfile: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var uid: String
    var email: String
    var displayName: String
    var createdAt: Date? = Date.wholeSecondNow

    init(id: String? = nil, uid: String, email: String, displayName: String, createdAt: Date? = Date.wholeSecondNow) {
        self.id = id
        self.uid = uid
        self.email = email
        self.displayName = displayName
        self.createdAt = createdAt
    }
}

struct Blog: Identifiable, Codable, Hashable, AuthoredContent {
    @DocumentID var id: String?
    var title: String
    var content: String
    var authorId: String
    var authorEmail: String
    var approvedReaderIds: [String] = []
    var createdAt: Date? = Date.wholeSecondNow

    init(
        id: String? = nil,
        title: String,
        content: String,
        authorId: String,
        authorEmail: String,
        approvedReaderIds: [String] = [],
        createdAt: Date? = Date.wholeSecondNow
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.authorId = authorId
        self.authorEmail = authorEmail
        self.approvedReaderIds = approvedReaderIds
        self.createdAt = createdAt
    }

    static let sampleBlog = Blog(
        id: "sample-1",
        title: "Swift Structs vs Classes",
        content: "Structs are value types copied on assignment, while classes are reference types.",
        authorId: "author-1",
        authorEmail: "author@example.com"
    )

    var previewExcerpt: String {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.count <= 140 ? trimmed : "\(trimmed.prefix(140))..."
    }

    func canRead(userId: String?) -> Bool {
        guard let userId = userId, !userId.isEmpty else { return false }
        return authorId == userId || approvedReaderIds.contains(userId)
    }

    func matches(query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        return title.localizedCaseInsensitiveContains(trimmed) ||
               authorEmail.localizedCaseInsensitiveContains(trimmed)
    }
}

struct ReadRequest: Identifiable, Codable, Hashable, AuthoredContent {
    @DocumentID var id: String?
    var blogId: String
    var blogTitle: String
    var requesterId: String
    var requesterEmail: String
    var authorId: String
    var status: String = ReadRequestStatus.pending.rawValue
    var createdAt: Date? = Date.wholeSecondNow

    init(
        id: String? = nil,
        blogId: String,
        blogTitle: String,
        requesterId: String,
        requesterEmail: String,
        authorId: String,
        status: String = ReadRequestStatus.pending.rawValue,
        createdAt: Date? = Date.wholeSecondNow
    ) {
        self.id = id
        self.blogId = blogId
        self.blogTitle = blogTitle
        self.requesterId = requesterId
        self.requesterEmail = requesterEmail
        self.authorId = authorId
        self.status = status
        self.createdAt = createdAt
    }

    var authorEmail: String { "" }
    var requestStatus: ReadRequestStatus { ReadRequestStatus(rawValue: status) ?? .pending }
    var isPending: Bool { requestStatus == .pending }
    var isApproved: Bool { requestStatus == .approved }
    var isRejected: Bool { requestStatus == .rejected }
}

typealias AccessRequest = ReadRequest

enum BlogSearchHelper {
    static func filterBlogs(_ blogs: [Blog], query: String) -> [Blog] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? blogs : blogs.filter { $0.matches(query: trimmed) }
    }
}
