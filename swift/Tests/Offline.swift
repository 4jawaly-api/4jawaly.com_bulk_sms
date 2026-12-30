import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// Intercept every request in this session. No external service or account is required.
private final class Stub: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        guard let url = request.url else { fatalError("Missing URL") }
        precondition(url.host == "api-sms.4jawaly.com")
        precondition(request.value(forHTTPHeaderField: "Authorization") ==
                     "Basic " + Data("demo:demo".utf8).base64EncodedString())
        let body: String
        switch (request.httpMethod, url.path) {
        case ("GET", "/api/v1/account/area/me/packages"):
            body = #"{"code":200,"total_balance":"12.5"}"#
        case ("GET", "/api/v1/account/area/senders"):
            body = #"{"items":[{"sender_name":"Demo"}]}"#
        case ("POST", "/api/v1/account/area/sms/send"):
            precondition(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
            body = #"{"job_id":"sample-job","messages":[{}]}"#
        default: fatalError("Unexpected method or path")
        }
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

@main
enum Offline {
    static func main() {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [Stub.self]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        let client = JawalySMSService(appID: "demo", appSecret: "demo", session: session)
        let done = DispatchGroup()
        done.enter()
        client.checkBalance {
            precondition((try? $0.get()) == 12.5)
            done.leave()
        }
        done.enter()
        client.getSenders {
            precondition((try? $0.get()) == ["Demo"])
            done.leave()
        }
        done.enter()
        client.sendSMS(message: "مرحباً", numbers: ["000"], sender: "Demo") {
            precondition((try? $0.get()) == "sample-job")
            done.leave()
        }
        done.enter()
        client.sendSMS(message: "", numbers: [], sender: "Demo") {
            guard case .failure = $0 else { fatalError("Expected a validation error") }
            done.leave()
        }
        precondition(done.wait(timeout: .now() + 5) == .success)
        print("Swift offline checks passed")
    }
}
