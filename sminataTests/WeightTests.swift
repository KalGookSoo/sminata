//

import Testing
@testable import sminata

@MainActor
struct WeightTests {

    @Test func 숫자_하나와_단위로_된_부하를_읽는다() {
        for (load, weight) in [
            ("100kg", Weight(value: 100, unit: .kg)),
            ("102.5 kg", Weight(value: 102.5, unit: .kg)),
            ("100 KG", Weight(value: 100, unit: .kg)),
            ("100킬로", Weight(value: 100, unit: .kg)),
            ("225lb", Weight(value: 225, unit: .lb)),
            (" 225 lbs\n", Weight(value: 225, unit: .lb)),
            ("225 파운드", Weight(value: 225, unit: .lb)),
            ("0lb", Weight(value: 0, unit: .lb)),
        ] {
            #expect(Weight(load: load) == weight)
            #expect(!Weight.isMissingUnit(load))
        }
    }

    @Test func 하나로_정할_수_없는_부하는_읽지_않는다() {
        for load in ["", "맨몸", "60~70kg", "20kg x 2", "60kg~", "-5kg", "1RM 80%", "100"] {
            #expect(Weight(load: load) == nil)
        }
    }

    @Test func 숫자만_적은_부하에만_단위를_제안한다() {
        #expect(Weight.suggestions(for: "100") == ["100kg", "100lb"])
        #expect(Weight.suggestions(for: " 62.5 ") == ["62.5kg", "62.5lb"])
        for load in ["", "맨몸", "100kg", "0lb", "60~70", "5+"] {
            #expect(Weight.suggestions(for: load).isEmpty)
        }
    }

    @Test func 단위를_바꾸고_소수_첫째_자리까지_보여_준다() {
        #expect(Weight(value: 225, unit: .lb).converted(to: .kg).text == "102.1kg")
        #expect(Weight(value: 100, unit: .kg).converted(to: .lb).text == "220.5lb")
        #expect(Weight(value: 1000, unit: .kg).text == "1000kg")
    }

    @Test func 무게와_횟수로_1RM을_추정한다() {
        let weight = Weight(value: 100, unit: .kg)
        #expect(weight.estimatedOneRepMax(reps: 1) == weight)
        #expect(weight.estimatedOneRepMax(reps: 5).text == "116.7kg")
        #expect(weight.estimatedOneRepMax(reps: 30).text == "200kg")
    }

    @Test func 숫자_칸에는_0_이상의_숫자만_받는다() {
        #expect(Weight.value(from: "102.5") == 102.5)
        #expect(Weight.value(from: "102,5") == 102.5)
        #expect(Weight.value(from: "102.") == 102)
        for input in ["", "-1", "1e3", "abc", "1.2.3", "inf", String(repeating: "9", count: 400)] { #expect(Weight.value(from: input) == nil) }
    }

    @Test func 퍼센트_표는_같은_단위로_5퍼센트_간격의_무게를_보여_준다() throws {
        let weight = try #require(Weight(load: "102.5kg"))
        #expect(PercentageTable.percentages == [100, 95, 90, 85, 80, 75, 70, 65, 60, 55, 50])
        #expect(weight.percentage(100).text == "102.5kg")
        #expect(weight.percentage(80).text == "82kg")
    }
}
