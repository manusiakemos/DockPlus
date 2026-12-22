// Checks an update the way an installed DockPlus does: the DMG must match the EdDSA signature in
// the appcast, using the public key built into the app.
// Usage: swift scripts/verify-update.swift <Info.plist of the app> <appcast.xml> <dmg>
import CryptoKit
import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))
    exit(1)
}

guard CommandLine.arguments.count == 4 else { fail("expected <Info.plist> <appcast.xml> <dmg>") }
let paths = CommandLine.arguments.dropFirst().map(URL.init(fileURLWithPath:))

guard let info = NSDictionary(contentsOf: paths[0]),
    let version = info["CFBundleVersion"] as? String,
    let keyText = info["SUPublicEDKey"] as? String,
    let keyData = Data(base64Encoded: keyText)
else { fail("the app has no version or SUPublicEDKey") }

let appcast = try XMLDocument(contentsOf: paths[1])
func text(_ xpath: String) throws -> String? {
    try appcast.nodes(forXPath: xpath).first?.stringValue
}

let item = "/rss/channel/item[1]"
let enclosure = "\(item)/enclosure"
guard try text("\(item)/*[local-name()='version']") == version else {
    fail("the appcast does not offer version \(version)")
}
guard try text("\(enclosure)/@url")?.hasSuffix("/v\(version)/\(paths[2].lastPathComponent)") == true else {
    fail("the appcast does not link to \(paths[2].lastPathComponent)")
}
guard let signatureText = try text("\(enclosure)/@*[local-name()='edSignature']"),
    let signature = Data(base64Encoded: signatureText)
else { fail("the appcast has no EdDSA signature") }

let key = try Curve25519.Signing.PublicKey(rawRepresentation: keyData)
guard key.isValidSignature(signature, for: try Data(contentsOf: paths[2])) else {
    fail("the signature does not match SUPublicEDKey; installed apps would reject this update")
}
print("Update \(version) is signed with the key built into the app")
