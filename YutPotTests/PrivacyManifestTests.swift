import Foundation
import Testing

/// The App Store reads this file out of the app.
@Test func thePrivacyManifestIsInTheAppAndNamesWhatItUses() throws {
    let url = try #require(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
    let manifest = try #require(PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any])
    #expect(manifest["NSPrivacyTracking"] as? Bool == false)
    #expect((manifest["NSPrivacyTrackingDomains"] as? [Any])?.isEmpty == true)
    // The answers in App Store Connect and the privacy policy have to say the same.
    let collected = try #require(manifest["NSPrivacyCollectedDataTypes"] as? [[String: Any]])
    #expect(Set(collected.compactMap { $0["NSPrivacyCollectedDataType"] as? String }) == Set(["ProductInteraction", "DeviceID", "CoarseLocation", "OtherDiagnosticData"].map { "NSPrivacyCollectedDataType" + $0 }))
    #expect(collected.allSatisfy { $0["NSPrivacyCollectedDataTypeTracking"] as? Bool == false && $0["NSPrivacyCollectedDataTypeLinked"] as? Bool == false })
    let used = try #require(manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
    let reasons = Dictionary(uniqueKeysWithValues: used.map { ($0["NSPrivacyAccessedAPIType"] as! String, $0["NSPrivacyAccessedAPITypeReasons"] as! [String]) })
    #expect(reasons == ["NSPrivacyAccessedAPICategoryUserDefaults": ["CA92.1"], "NSPrivacyAccessedAPICategorySystemBootTime": ["35F9.1"]])
}
