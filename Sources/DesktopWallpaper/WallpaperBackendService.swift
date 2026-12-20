import Foundation
import UniformTypeIdentifiers

struct BackendUser: Codable, Sendable {
    let id: Int
    let email: String
    let account: String
}

struct AuthLoginResponse: Codable, Sendable {
    let token: String
    let user: BackendUser
}

struct EmailCodeResponse: Codable, Sendable {
    let expiresIn: Int
    let retryAfter: Int
}

struct BackendWallpaper: Codable, Identifiable, Sendable {
    let id: Int
    let userId: Int
    let uploadTime: String
    let originalName: String
    let imageUrl: String
    let fileSize: Int64
    let dictValue: String?
    let contentUrl: String
    let deduplicated: Bool?

    var formattedFileSize: String {
        ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file)
    }
}

enum WallpaperBackendService {
    static let baseURL = URL(string: "http://106.53.127.34/dwp")!
    private static let uploadDictionaryValue = "UP_DPWALLPAPER"

    static func upload(fileAt url: URL, originalName: String, token: String) async throws -> BackendWallpaper {
        let boundary = "DesktopWallpaper-\(UUID().uuidString)"
        var request = URLRequest(url: baseURL.appendingPathComponent("api/images/dictionary-upload"))
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        let contentType = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType
            ?? "application/octet-stream"
        let safeName = originalName
            .replacingOccurrences(of: "\"", with: "")
            .replacingOccurrences(of: "\r", with: "")
            .replacingOccurrences(of: "\n", with: "")
        let encodedName = safeName.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "image"
        var body = Data()
        append("--\(boundary)\r\n", to: &body)
        append("Content-Disposition: form-data; name=\"dictValue\"\r\n\r\n", to: &body)
        append("\(uploadDictionaryValue)\r\n", to: &body)
        append("--\(boundary)\r\n", to: &body)
        append(
            "Content-Disposition: form-data; name=\"file\"; filename=\"\(safeName)\"; filename*=UTF-8''\(encodedName)\r\n",
            to: &body
        )
        append("Content-Type: \(contentType)\r\n\r\n", to: &body)
        body.append(try Data(contentsOf: url))
        append("\r\n--\(boundary)--\r\n", to: &body)
        request.httpBody = body
        return try await send(request)
    }

    static func sendEmailCode(_ email: String) async throws -> EmailCodeResponse {
        var request = URLRequest(url: baseURL.appendingPathComponent("api/auth/email/code"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["email": email])
        return try await send(request)
    }

    static func login(email: String, code: String) async throws -> AuthLoginResponse {
        var request = URLRequest(url: baseURL.appendingPathComponent("api/auth/login"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["email": email, "code": code])
        return try await send(request)
    }

    static func logout(token: String) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("api/auth/logout"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response, data: data)
    }

    static func randomWallpaper() async throws -> BackendWallpaper {
        try await send(URLRequest(url: baseURL.appendingPathComponent("api/images/random")))
    }

    static func download(_ wallpaper: BackendWallpaper) async throws -> Data {
        let url = baseURL.appendingPathComponent(wallpaper.contentUrl)
        let (data, response) = try await URLSession.shared.data(from: url)
        try validate(response, data: data)
        return data
    }

    private static func send<T: Decodable>(_ request: URLRequest) async throws -> T {
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response, data: data)
        return try JSONDecoder().decode(T.self, from: data)
    }

    private static func validate(_ response: URLResponse, data: Data) throws {
        guard let response = response as? HTTPURLResponse else {
            throw WallpaperBackendError.invalidResponse
        }
        guard (200..<300).contains(response.statusCode) else {
            let message = (try? JSONDecoder().decode([String: String].self, from: data))?["message"]
            throw WallpaperBackendError.http(statusCode: response.statusCode, message: message)
        }
    }

    private static func append(_ string: String, to data: inout Data) {
        data.append(Data(string.utf8))
    }
}

enum WallpaperBackendError: LocalizedError {
    case invalidResponse
    case http(statusCode: Int, message: String?)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            "后端服务返回了无效响应。"
        case let .http(statusCode, message):
            message ?? "后端请求失败（HTTP \(statusCode)）。"
        }
    }
}
