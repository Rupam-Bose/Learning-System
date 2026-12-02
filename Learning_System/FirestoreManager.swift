//
//  FirestoreManager.swift
//  Learning_System
//

import SwiftUI
import FirebaseCore
import FirebaseFirestore

final class FirestoreManager: ObservableObject {
    @Published var blogs: [Blog] = []
    @Published var incomingReadRequests: [ReadRequest] = []
    @Published var outgoingReadRequests: [ReadRequest] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private lazy var db = Firestore.firestore()
    private var blogsListener: ListenerRegistration?
    private var incomingListener: ListenerRegistration?
    private var outgoingListener: ListenerRegistration?
    private var activeUserId: String?

    var sortedBlogs: [Blog] {
        blogs.sorted { ($0.createdAt ?? .distantPast) > ($1.createdAt ?? .distantPast) }
    }

    var pendingIncomingRequests: [ReadRequest] {
        incomingReadRequests.filter { $0.isPending }
    }

    var pendingIncomingRequestsCount: Int {
        pendingIncomingRequests.count
    }

    static var preview: FirestoreManager {
        let manager = FirestoreManager()
        manager.blogs = [
            Blog(
                id: "blog-1",
                title: "Swift Structs vs Classes",
                content: "Structs are value types copied on assignment, while classes are reference types shared across references.",
                authorId: "preview-user-1",
                authorEmail: "alice@example.com",
                approvedReaderIds: ["reader-2"]
            ),
            Blog(
                id: "blog-2",
                title: "NavigationStack in SwiftUI",
                content: "NavigationStack provides type-safe programmatic navigation using NavigationLink(value:) and .navigationDestination.",
                authorId: "author-2",
                authorEmail: "bob@example.com",
                approvedReaderIds: ["preview-user-1"]
            ),
            Blog(
                id: "blog-3",
                title: "Firestore Security Rules Guide",
                content: "Always validate authentication, document ownership, and immutable fields in Firestore rules before deploying to production.",
                authorId: "author-3",
                authorEmail: "charlie@example.com",
                approvedReaderIds: []
            )
        ]
        manager.incomingReadRequests = [
            ReadRequest(
                id: "req-1",
                blogId: "blog-1",
                blogTitle: "Swift Structs vs Classes",
                requesterId: "reader-3",
                requesterEmail: "bob@example.com",
                authorId: "preview-user-1",
                status: ReadRequestStatus.pending.rawValue
            )
        ]
        return manager
    }

    deinit {
        stopListening(clearData: false)
    }

    func startListening(for userId: String) {
        guard FirebaseApp.app() != nil, !userId.isEmpty else { return }
        if activeUserId == userId, blogsListener != nil { return }

        stopListening(clearData: false)
        activeUserId = userId
        isLoading = true

        blogsListener = db.collection(FirestoreCollections.blogs)
            .addSnapshotListener { [weak self] snapshot, error in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    self.isLoading = false
                    if let error = error {
                        self.errorMessage = error.localizedDescription
                        return
                    }
                    self.blogs = (snapshot?.documents ?? []).compactMap { doc in
                        var blog = try? doc.data(as: Blog.self)
                        if blog?.id == nil { blog?.id = doc.documentID }
                        return blog
                    }
                }
            }

        incomingListener = db.collection(FirestoreCollections.readRequests)
            .whereField("authorId", isEqualTo: userId)
            .addSnapshotListener { [weak self] snapshot, error in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    if let error = error {
                        self.errorMessage = error.localizedDescription
                        return
                    }
                    self.incomingReadRequests = (snapshot?.documents ?? []).compactMap { doc in
                        var req = try? doc.data(as: ReadRequest.self)
                        if req?.id == nil { req?.id = doc.documentID }
                        return req
                    }
                }
            }

        outgoingListener = db.collection(FirestoreCollections.readRequests)
            .whereField("requesterId", isEqualTo: userId)
            .addSnapshotListener { [weak self] snapshot, error in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    if let error = error {
                        self.errorMessage = error.localizedDescription
                        return
                    }
                    self.outgoingReadRequests = (snapshot?.documents ?? []).compactMap { doc in
                        var req = try? doc.data(as: ReadRequest.self)
                        if req?.id == nil { req?.id = doc.documentID }
                        return req
                    }
                }
            }
    }

    func stopListening(clearData: Bool = true) {
        blogsListener?.remove()
        incomingListener?.remove()
        outgoingListener?.remove()
        blogsListener = nil
        incomingListener = nil
        outgoingListener = nil
        activeUserId = nil

        if clearData {
            blogs = []
            incomingReadRequests = []
            outgoingReadRequests = []
        }
    }

    func filteredBlogs(matching searchText: String) -> [Blog] {
        BlogSearchHelper.filterBlogs(sortedBlogs, query: searchText)
    }

    func blogsAuthored(by userId: String?) -> [Blog] {
        sortedBlogs.filter { $0.isOwned(by: userId) }
    }

    func existingRequest(for blogId: String?, requesterId: String?) -> ReadRequest? {
        guard let blogId = blogId, let requesterId = requesterId else { return nil }
        return outgoingReadRequests.first { $0.blogId == blogId && $0.requesterId == requesterId }
    }

    // MARK: - Blog CRUD

    func addBlog(
        title: String,
        content: String,
        authorId: String,
        authorEmail: String,
        completion: ((Bool) -> Void)? = nil
    ) {
        let blog = Blog(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            content: content.trimmingCharacters(in: .whitespacesAndNewlines),
            authorId: authorId,
            authorEmail: authorEmail
        )

        do {
            _ = try db.collection(FirestoreCollections.blogs).addDocument(from: blog) { [weak self] error in
                DispatchQueue.main.async {
                    if let error = error {
                        self?.errorMessage = error.localizedDescription
                        completion?(false)
                    } else {
                        completion?(true)
                    }
                }
            }
        } catch {
            errorMessage = error.localizedDescription
            completion?(false)
        }
    }

    func deleteBlog(_ blog: Blog, currentUserId: String?) {
        guard blog.isOwned(by: currentUserId), let blogId = blog.id else { return }
        db.collection(FirestoreCollections.blogs).document(blogId).delete { [weak self] error in
            if let error = error {
                DispatchQueue.main.async { self?.errorMessage = error.localizedDescription }
            }
        }
    }

    // MARK: - Read Requests

    func requestToRead(
        blog: Blog,
        requesterId: String,
        requesterEmail: String,
        completion: ((Bool) -> Void)? = nil
    ) {
        guard let blogId = blog.id, !blog.canRead(userId: requesterId) else {
            completion?(false)
            return
        }

        let request = ReadRequest(
            blogId: blogId,
            blogTitle: blog.title,
            requesterId: requesterId,
            requesterEmail: requesterEmail,
            authorId: blog.authorId
        )

        do {
            _ = try db.collection(FirestoreCollections.readRequests).addDocument(from: request) { [weak self] error in
                DispatchQueue.main.async {
                    if let error = error {
                        self?.errorMessage = error.localizedDescription
                        completion?(false)
                    } else {
                        completion?(true)
                    }
                }
            }
        } catch {
            errorMessage = error.localizedDescription
            completion?(false)
        }
    }

    func approveReadRequest(_ request: ReadRequest) {
        updateRequestStatus(request, to: .approved) { [weak self] in
            self?.unlockBlog(blogId: request.blogId, readerId: request.requesterId)
        }
    }

    func rejectReadRequest(_ request: ReadRequest) {
        updateRequestStatus(request, to: .rejected)
    }

    private func updateRequestStatus(
        _ request: ReadRequest,
        to status: ReadRequestStatus,
        onSuccess: (() -> Void)? = nil
    ) {
        guard let requestId = request.id else { return }
        var updated = request
        updated.status = status.rawValue

        do {
            try db.collection(FirestoreCollections.readRequests)
                .document(requestId)
                .setData(from: updated) { [weak self] error in
                    DispatchQueue.main.async {
                        if let error = error {
                            self?.errorMessage = error.localizedDescription
                        } else {
                            onSuccess?()
                        }
                    }
                }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func unlockBlog(blogId: String, readerId: String) {
        guard var blog = blogs.first(where: { $0.id == blogId }) else { return }
        if !blog.approvedReaderIds.contains(readerId) {
            blog.approvedReaderIds.append(readerId)
        }

        do {
            try db.collection(FirestoreCollections.blogs)
                .document(blogId)
                .setData(from: blog) { [weak self] error in
                    if let error = error {
                        DispatchQueue.main.async { self?.errorMessage = error.localizedDescription }
                    }
                }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
