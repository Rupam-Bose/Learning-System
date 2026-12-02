//
//  MainFeedView.swift
//  Learning_System
//

import SwiftUI

struct MainFeedView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var firestoreManager: FirestoreManager

    @State private var searchText = ""
    @State private var showAddBlog = false

    private var filteredBlogs: [Blog] {
        firestoreManager.filteredBlogs(matching: searchText)
    }

    var body: some View {
        NavigationStack {
            List {
                if let error = firestoreManager.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundColor(.red)
                }

                if filteredBlogs.isEmpty {
                    Text(searchText.isEmpty ? "No blogs yet. Tap + to publish one." : "No matching blogs.")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(filteredBlogs) { blog in
                        NavigationLink(value: blog) {
                            blogRow(blog)
                        }
                        .swipeActions {
                            if blog.isOwned(by: authViewModel.currentUserId) {
                                Button(role: .destructive) {
                                    firestoreManager.deleteBlog(blog, currentUserId: authViewModel.currentUserId)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Blogs")
            .searchable(text: $searchText, prompt: "Search by title or author")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    NavigationLink(value: FeedDestination.profileAndRequests) {
                        Image(systemName: "person.circle")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddBlog = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .navigationDestination(for: Blog.self) { blog in
                BlogDetailView(blog: blog)
            }
            .navigationDestination(for: FeedDestination.self) { _ in
                ProfileAndRequestsView()
            }
            .sheet(isPresented: $showAddBlog) {
                AddBlogView(
                    firestoreManager: firestoreManager,
                    authViewModel: authViewModel,
                    isPresented: $showAddBlog
                )
            }
        }
    }

    private func blogRow(_ blog: Blog) -> some View {
        let canRead = blog.canRead(userId: authViewModel.currentUserId)

        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(blog.title)
                    .font(.headline)
                Spacer()
                Image(systemName: canRead ? "lock.open" : "lock")
                    .font(.caption)
                    .foregroundColor(canRead ? .green : .orange)
            }

            Text(blog.authorEmail)
                .font(.caption)
                .foregroundColor(.secondary)

            Text(canRead ? blog.content : blog.previewExcerpt)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .padding(.vertical, 2)
    }
}

struct MainFeedView_Previews: PreviewProvider {
    static var previews: some View {
        MainFeedView()
            .environmentObject(AuthViewModel.preview)
            .environmentObject(FirestoreManager.preview)
    }
}
