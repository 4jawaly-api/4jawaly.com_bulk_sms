import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

final class JawalySMSService {
    private let session: URLSession
    private let authorization: String?
    private let base = "https://api-sms.4jawaly.com/api/v1/account/area/"

    init(appID: String, appSecret: String, session: URLSession = .shared) {
        self.session = session
        let valid = !appID.isEmpty && !appSecret.isEmpty
        authorization = valid ? "Basic " + Data("\(appID):\(appSecret)".utf8).base64EncodedString() : nil
    }

    private static func failure(_ message: String, code: Int = -1) -> NSError {
        NSError(domain: "com.4jawaly.sms", code: code, userInfo: [NSLocalizedDescriptionKey: message])
    }

    private func request<T>(_ path: String, body: [String: Any]? = nil,
                            decode: @escaping @Sendable ([String: Any]) throws -> T,
                            completion: @escaping @Sendable (Result<T, Error>) -> Void) {
        guard let url = URL(string: base + path), let header = authorization else {
            completion(.failure(Self.failure("Invalid URL or missing credentials")))
            return
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        request.setValue(header, forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body = body {
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            do { request.httpBody = try JSONSerialization.data(withJSONObject: body) }
            catch { completion(.failure(error)); return }
        }
        session.dataTask(with: request) { data, response, error in
            completion(Result {
                if let error = error { throw error }
                guard let http = response as? HTTPURLResponse else { throw Self.failure("Missing HTTP response") }
                guard (200..<300).contains(http.statusCode) else {
                    throw Self.failure("HTTP \(http.statusCode)", code: http.statusCode)
                }
                guard let data = data, let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
                else { throw Self.failure("Expected a JSON object") }
                if let code = json["code"], String(describing: code) != "200" {
                    throw Self.failure(json["message"] as? String ?? "API error")
                }
                return try decode(json)
            })
        }.resume()
    }

    func sendSMS(message: String, numbers: [String], sender: String,
                 completion: @escaping @Sendable (Result<String, Error>) -> Void) {
        guard !numbers.isEmpty, ([message, sender] + numbers).allSatisfy({
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }) else {
            completion(.failure(Self.failure("Message, sender and recipients are required")))
            return
        }
        let sms: [String: Any] = ["text": message, "numbers": numbers, "sender": sender]
        request("sms/send", body: ["messages": [sms]], decode: { json in
            if let messages = json["messages"] as? [[String: Any]],
               let error = messages.first?["err_text"] as? String, !error.isEmpty {
                throw Self.failure(error)
            }
            let job = json["job_id"] as? String ?? (json["job_id"] as? Int).map(String.init)
            guard let id = job, !id.isEmpty else { throw Self.failure("Missing job_id") }
            return id
        }, completion: completion)
    }

    func checkBalance(completion: @escaping @Sendable (Result<Double, Error>) -> Void) {
        request("me/packages", decode: { json in
            guard let value = json["total_balance"], let balance = Double(String(describing: value)),
                  balance.isFinite else { throw Self.failure("Missing or invalid total_balance") }
            return balance
        }, completion: completion)
    }

    func getSenders(completion: @escaping @Sendable (Result<[String], Error>) -> Void) {
        request("senders", decode: { json in
            guard let items = json["items"] as? [[String: Any]] else { throw Self.failure("Missing items") }
            return try items.map { item in
                guard let name = item["sender_name"] as? String else { throw Self.failure("Missing sender_name") }
                return name
            }
        }, completion: completion)
    }
}
