import Foundation

enum ShortLinkError: Error, LocalizedError {
    case tooManyRedirects
    case invalidResponse
    case unsupportedURL

    var errorDescription: String? {
        switch self {
        case .tooManyRedirects:
            return L10n.text("shortLink.error.tooManyRedirects")
        case .invalidResponse:
            return L10n.text("shortLink.error.invalidResponse")
        case .unsupportedURL:
            return L10n.text("shortLink.error.unsupportedURL")
        }
    }
}

enum ShortLinkExpander {
    static let shortLinkHosts: Set<String> = [
        "b23.tv",
        "xhslink.com",
        "rednotelink.com",
        "v.douyin.com",
        "t.cn",
        "t.co",
        "bit.ly",
        "tinyurl.com",
        "dwz.cn",
        "u.jd.com",
        "m.tb.cn",
        "tb.cn",
        "amzn.to",
        "youtu.be",
        "s.click.taobao.com",
        "3.cn",
        "url.cn"
    ]

    static func isShortLink(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              var host = url.host?.lowercased(),
              !host.isEmpty else {
            return false
        }
        while host.hasSuffix(".") {
            host.removeLast()
        }
        return shortLinkHosts.contains(host)
            || shortLinkHosts.contains { host.hasSuffix("." + $0) }
    }

    static func expand(_ url: URL, maxHops: Int = 5) async throws -> URL {
        guard let initialScheme = url.scheme?.lowercased(),
              initialScheme == "http" || initialScheme == "https",
              let initialHost = url.host,
              !initialHost.isEmpty else {
            throw ShortLinkError.unsupportedURL
        }
        guard maxHops >= 0 else {
            throw ShortLinkError.tooManyRedirects
        }

        let config = URLSessionConfiguration.ephemeral
        config.httpShouldSetCookies = false
        config.httpCookieAcceptPolicy = .never
        config.urlCache = nil
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.timeoutIntervalForRequest = 8
        config.timeoutIntervalForResource = 16

        let delegate = NoRedirectDelegate()
        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
        defer { session.invalidateAndCancel() }

        var currentURL = url
        for hop in 0...maxHops {
            try Task.checkCancellation()
            let response = try await probe(currentURL, session: session)
            if (300...399).contains(response.statusCode),
               let location = response.value(forHTTPHeaderField: "Location")?
                   .trimmingCharacters(in: .whitespacesAndNewlines),
               !location.isEmpty {
                if hop == maxHops {
                    throw ShortLinkError.tooManyRedirects
                }
                guard let nextURL = URL(string: location, relativeTo: currentURL)?.absoluteURL,
                      let nextScheme = nextURL.scheme?.lowercased(),
                      nextScheme == "http" || nextScheme == "https",
                      let nextHost = nextURL.host,
                      !nextHost.isEmpty else {
                    return currentURL
                }
                currentURL = nextURL
                continue
            }
            return currentURL
        }

        throw ShortLinkError.tooManyRedirects
    }

    private static func probe(_ url: URL, session: URLSession) async throws -> HTTPURLResponse {
        let headRequest = makeRequest(url: url, method: "HEAD")
        let (_, headResponse) = try await session.data(for: headRequest)
        guard let httpResponse = headResponse as? HTTPURLResponse else {
            throw ShortLinkError.invalidResponse
        }
        if httpResponse.statusCode == 405 {
            var getRequest = makeRequest(url: url, method: "GET")
            getRequest.setValue("bytes=0-0", forHTTPHeaderField: "Range")
            let (_, getResponse) = try await session.data(for: getRequest)
            guard let getHTTPResponse = getResponse as? HTTPURLResponse else {
                throw ShortLinkError.invalidResponse
            }
            return getHTTPResponse
        }
        return httpResponse
    }

    private static func makeRequest(url: URL, method: String) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(nil, forHTTPHeaderField: "Referer")
        request.httpShouldHandleCookies = false
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        return request
    }
}

private final class NoRedirectDelegate: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}
