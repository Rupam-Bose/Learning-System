# Swift 5.7 verification container (matches Xcode 14.1 on macOS 13 Ventura,
# and runs consistently on macOS 13+ via Docker Desktop / OrbStack / Colima).
FROM swift:5.7-jammy

WORKDIR /app

COPY docker/SwiftVerify/Package.swift /app/Package.swift
COPY docker/SwiftVerify/Tests /app/Tests
COPY Learning_System/Models.swift /app/Sources/BlogModels/Models.swift

RUN swift build --build-tests

CMD ["swift", "test"]
