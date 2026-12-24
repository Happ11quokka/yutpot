import Foundation
import Testing
import ThrowDetection
@testable import YutPot

/// What the table does with shakes and tosses. How they are recognized is tested in YutPotKit.
@Suite(.serialized) final class ThrowerTests {
    private final class FakePhone: PhoneSource {
        let isAvailable = true
        var receive: (@MainActor (MotionSample) -> Void)?
        func start(_ receive: @escaping @MainActor (MotionSample) -> Void) { self.receive = receive }
        func stop() { receive = nil }
    }
    private final class Clock { var time = 100.0 }

    private let phone = FakePhone(), pods = FakeAirPods(), clock = Clock()
    private let input: ThrowInput, model: YutThrowModel
    private let suite = "ThrowerTests-\(UUID().uuidString)"

    init() {
        let clock = clock
        input = ThrowInput(phone: phone, airPods: pods, defaults: UserDefaults(suiteName: suite)!, now: { clock.time })
        model = YutThrowModel(input: input)
        model.start()
    }

    deinit { UserDefaults.standard.removePersistentDomain(forName: suite) }

    private func phoneMoves(_ seconds: Double, shaking: Bool) {
        for _ in 0..<Int(seconds * 100) {
            clock.time += 0.01
            phone.receive?(MotionSample(time: clock.time, totalG: shaking ? 2.5 : 1, spin: shaking ? 6 : 0.1))
        }
    }

    private func podsRead(_ g: Double, _ spin: Double, times: Int) {
        for _ in 0..<times {
            clock.time += 0.02
            pods.send(.sample(MotionSample(time: clock.time, totalG: g, spin: spin), .right))
        }
    }

    @Test func aShakeThrows() {
        phoneMoves(0.5, shaking: true)
        #expect(model.phase == .shaking)
        phoneMoves(1, shaking: false)
        #expect(model.phase == .rolling)
        model.stop()
    }

    @Test func nothingIsThrownWhileSomethingLiesOverTheTable() {
        var isCovered = true
        model.isCovered = { isCovered }
        phoneMoves(0.5, shaking: true)
        phoneMoves(2, shaking: false)
        #expect(model.phase == .ready && !model.missedThrow)

        isCovered = false
        phoneMoves(0.5, shaking: true)
        isCovered = true
        phoneMoves(2, shaking: false)
        #expect(model.phase == .ready && !model.missedThrow, "covered in the middle of a shake")

        isCovered = false
        phoneMoves(0.5, shaking: true)
        phoneMoves(1, shaking: false)
        #expect(model.phase == .rolling)
        model.stop()
    }

    @Test func openingTheGuideDuringAShakeDoesNotLeaveTheGameWaiting() {
        phoneMoves(0.5, shaking: true)
        #expect(model.phase == .shaking)
        input.beginPractice()
        #expect(model.phase == .ready)
        phoneMoves(2, shaking: false)
        input.endPractice()
        #expect(model.phase == .ready)
        phoneMoves(0.5, shaking: true)
        phoneMoves(1, shaking: false)
        #expect(model.phase == .rolling)
        model.stop()
    }

    @Test func aTossThatWasTooShortIsSaidUntilTheNextOne() {
        input.select(.airPods)
        pods.send(.connected)
        podsRead(1, 0.1, times: 10)
        podsRead(0.3, 8, times: 3)
        podsRead(4, 8, times: 2)
        #expect(model.phase == .ready && model.tossWasTooShort && !model.missedThrow)
        podsRead(1, 0.1, times: 20)
        #expect(model.tossWasTooShort)
        podsRead(0.1, 12, times: 10)
        #expect(model.phase == .shaking && !model.tossWasTooShort)
        podsRead(1, 0.1, times: 10)
        #expect(model.phase == .rolling)
        model.stop()
    }
}
