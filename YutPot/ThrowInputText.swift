import Foundation
import ThrowDetection

/// Everything the input controls and the guide say. Setting names are the ones iOS 27.2 shows.
enum ThrowInputText {
    typealias Text = LocalizedStringResource

    static let how = Text("던지는 방법", table: "ThrowInput")
    static let done = Text("완료", table: "ThrowInput")
    static let next = Text("다음", table: "ThrowInput")
    static let start = Text("시작하기", table: "ThrowInput")
    static let close = Text("닫기", table: "ThrowInput")
    static let proceed = Text("계속", table: "ThrowInput")
    static let openSettings = Text("설정 열기", table: "ThrowInput")
    static let showGuide = Text("안내 보기", table: "ThrowInput")
    static let useShake = Text("흔들기로 바꾸기", table: "ThrowInput")
    static let pickAirPods = Text("AirPods 다시 선택하기", table: "ThrowInput")
    static let left = Text("왼쪽", table: "ThrowInput")
    static let right = Text("오른쪽", table: "ThrowInput")

    static func name(_ kind: ThrowInput.Kind) -> LocalizedStringResource {
        kind == .shake ? Text("iPhone 흔들기", table: "ThrowInput") : Text("AirPods", table: "ThrowInput")
    }

    /// The button that opens the guide: what is thrown now.
    static func current(_ input: ThrowInput) -> LocalizedStringResource {
        switch (input.kind, input.airPods.side) {
        case (.airPods, .left): Text("AirPods 왼쪽", table: "ThrowInput")
        case (.airPods, .right): Text("AirPods 오른쪽", table: "ThrowInput")
        case (.airPods, nil): name(.airPods)
        case (.shake, _): name(.shake)
        }
    }

    // MARK: Guide

    static func title(_ step: ThrowPractice.Step) -> LocalizedStringResource {
        switch step {
        case .connect: Text("꺼내서 연결하기", table: "ThrowInput")
        case .hold: Text("iPhone에 붙잡아 두기", table: "ThrowInput")
        case .side: Text("어느 쪽인지 찾기", table: "ThrowInput")
        case .toss: Text("살짝 던져보기", table: "ThrowInput")
        }
    }

    static func line(_ step: ThrowPractice.Step) -> LocalizedStringResource {
        switch step {
        case .connect: Text("한쪽만 꺼내도 돼요.", table: "ThrowInput")
        case .hold: Text("‘자동으로 착용 감지’를 끄고, 빼서 내려놓으세요.", table: "ThrowInput")
        case .side: Text("흔들어 보세요. 반응하는 쪽을 던지면 돼요.", table: "ThrowInput")
        case .toss: Text("베개나 이불 위, 한 뼘 높이에서 가볍게 던지세요.", table: "ThrowInput")
        }
    }

    static func finished(_ step: ThrowPractice.Step) -> LocalizedStringResource {
        switch step {
        case .connect: Text("연결됐어요", table: "ThrowInput")
        case .hold: Text("내려놓아도 끊기지 않아요", table: "ThrowInput")
        case .side: Text("찾았어요", table: "ThrowInput")
        case .toss: Text("성공! 이제 윷을 던져요", table: "ThrowInput")
        }
    }

    /// What the step still waits for while the AirPods work.
    static func waiting(_ step: ThrowPractice.Step) -> LocalizedStringResource {
        switch step {
        case .connect: Text("연결을 확인하고 있어요", table: "ThrowInput")
        case .hold: Text("내려놓고 5초만 기다려 주세요", table: "ThrowInput")
        case .side: Text("흔들기를 기다리고 있어요", table: "ThrowInput")
        case .toss: Text("던지기를 기다리고 있어요", table: "ThrowInput")
        }
    }

    static let models = Text("AirPods 3 이후 모델과 AirPods Pro에서 쓸 수 있어요. AirPods Max는 던지지 마세요.", table: "ThrowInput")
    static let earDetectionPath = Text("설정 › AirPods 이름 › 자동으로 착용 감지", table: "ThrowInput")
    static let connectPath = Text("자꾸 넘어가면 설정 › AirPods 이름 › 이 iPhone에 연결에서 ‘마지막 연결 기기가 이 iPhone인 경우’를 고르세요.", table: "ThrowInput")
    static let voiceOver = Text("VoiceOver 소리도 AirPods에서 나와요. 던지는 동안 잘 들리지 않으면 iPhone을 흔들거나 버튼을 누르세요.", table: "ThrowInput")
    static let missedToss = Text("던지기를 읽지 못했어요. 한 번 더 던져 보세요.", table: "ThrowInput")

    /// Never asks for a harder or a high throw.
    static let shortToss = Text("조금 짧았어요. 한 뼘쯤 들고 가볍게 놓아 보세요.", table: "ThrowInput")

    static let shakeLine = Text("꼭 쥐고 가볍게 흔들었다가 멈추세요.", table: "ThrowInput")
    static let shakeWaiting = Text("흔들어 보세요", table: "ThrowInput")
    static let shakeFinished = Text("잘 읽혔어요", table: "ThrowInput")
    static let shakeMissed = Text("흔들기를 읽지 못했어요. 한 번 더 흔들어 보세요.", table: "ThrowInput")
    static let cannotShake = Text("이 기기에서는 흔들기를 읽을 수 없어요. 버튼으로 던지세요.", table: "ThrowInput")

    // MARK: Trouble

    /// Nil when nothing is wrong.
    static func trouble(_ status: AirPodsLink.Status) -> LocalizedStringResource? {
        switch status {
        case .streaming, .waiting: nil
        case .permissionNotAsked: Text("움직임을 읽으려면 권한이 필요해요.", table: "ThrowInput")
        case .permissionDenied: Text("동작 권한이 꺼져 있어요. 설정에서 ‘동작 및 피트니스’를 켜 주세요.", table: "ThrowInput")
        case .fitnessTrackingOff: Text("설정 › 개인정보 보호 및 보안 › 동작 및 피트니스에서 ‘피트니스 추적’을 켜 주세요.", table: "ThrowInput")
        case .notConnected: Text("연결된 AirPods이 없어요. 케이스에서 꺼내 주세요.", table: "ThrowInput")
        case .disconnected: Text("연결이 끊겼어요. 케이스에 넣었거나 다른 기기로 넘어갔을 수 있어요.", table: "ThrowInput")
        case .noData: Text("연결됐지만 움직임이 오지 않아요. 귀에 꽂았다 빼거나 다시 선택해 보세요.", table: "ThrowInput")
        case .unsupportedHeadphones: Text("이 이어폰은 움직임을 보내지 않아요. iPhone을 흔들어 던지세요.", table: "ThrowInput")
        case .takenByOtherDevice: Text("소리가 AirPods에서 나오지 않아요. Mac 같은 다른 기기로 넘어갔을 수 있어요.", table: "ThrowInput")
        }
    }
}
