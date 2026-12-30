import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

func finish<T>(_ result: Result<T, Error>) {
    switch result {
    case .success(let value): print(value); exit(0)
    case .failure(let error): fail(error.localizedDescription)
    }
}

let usage = "Usage: jawaly balance | senders | send --confirm SENDER TEXT NUMBER [NUMBER ...]"
let args = Array(CommandLine.arguments.dropFirst())
guard let action = args.first else { fail(usage) }
let env = ProcessInfo.processInfo.environment
guard let id = env["JAWALY_APP_ID"], let secret = env["JAWALY_APP_SECRET"] else {
    fail("Set JAWALY_APP_ID and JAWALY_APP_SECRET")
}
let client = JawalySMSService(appID: id, appSecret: secret)
switch action {
case "balance" where args.count == 1:
    client.checkBalance { finish($0) }
case "senders" where args.count == 1:
    client.getSenders { finish($0) }
case "send" where args.count >= 5 && args[1] == "--confirm":
    client.sendSMS(message: args[3], numbers: Array(args.dropFirst(4)), sender: args[2]) { finish($0) }
default: fail(usage)
}
dispatchMain()
