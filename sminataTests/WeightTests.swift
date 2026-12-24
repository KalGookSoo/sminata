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

    @Test func 무게가_0인_부하는_보여_주지_않는다() {
        for load in ["", "0lb", "0kg", " 0.0 KG ", "0"] {
            #expect(Weight.displayed(load).isEmpty)
        }
        for load in ["60kg", "0.5kg", "10", "맨몸", "0~20kg", "1RM의 80%"] {
            #expect(Weight.displayed(load) == load)
        }
    }

    @Test func 단위를_바꾸고_소수_첫째_자리까지_보여_준다() {
        #expect(Weight(value: 225, unit: .lb).converted(to: .kg).text == "102.1kg")
        #expect(Weight(value: 100, unit: .kg).converted(to: .lb).text == "220.5lb")
        #expect(Weight(value: 1000, unit: .kg).text == "1000kg")
    }

    @Test func 숫자_칸에는_0_이상의_숫자만_받는다() {
        #expect(Weight.value(from: "102.5") == 102.5)
        #expect(Weight.value(from: "102,5") == 102.5)
        #expect(Weight.value(from: "102.") == 102)
        for input in ["", "-1", "1e3", "abc", "1.2.3", "inf", String(repeating: "9", count: 400)] { #expect(Weight.value(from: input) == nil) }
    }

    @Test func 퍼센트_표는_같은_단위로_5퍼센트_간격의_무게를_보여_준다() throws {
        let weight = try #require(Weight(load: "102.5kg"))
        #expect(PercentageRows.percentages == [100, 95, 90, 85, 80, 75, 70, 65, 60, 55, 50])
        #expect(weight.percentage(100).text == "102.5kg")
        #expect(weight.percentage(80).text == "82kg")
    }

    @Test(arguments: [
        ("102.5kg", "102.5", "kg"), ("100 KG", "100", " KG"), ("225lbs", "225", "lbs"), (" 60킬로 ", " 60", "킬로 "),
    ])
    func 숫자와_단위로_된_부하를_적은_그대로_나눈다(load: String, number: String, unit: String) throws {
        let parts = try #require(Weight.parts(of: load))
        #expect(parts.number == number)
        #expect(parts.unit == unit)
    }

    @Test(arguments: ["", "100", "맨몸", "60~70kg", "20kg x 2", "80%", "최고 중량의 80%에서 5kg씩"])
    func 숫자_하나와_단위가_아닌_부하는_나누지_않는다(load: String) {
        #expect(Weight.parts(of: load) == nil)
    }

    @Test func 퍼센트_무게를_고른_방법으로_소수_첫째_자리에_맞춘다() {
        func texts(_ value: Double, _ percentage: Int) -> [String] {
            let weight = Weight(value: value, unit: .kg).percentage(percentage)
            return [Weight.Rounding.nearest, .up, .down].map { weight.rounded($0).text }
        }
        #expect(texts(102.5, 75) == ["76.9kg", "76.9kg", "76.8kg"])
        #expect(texts(101.3, 80) == ["81kg", "81.1kg", "81kg"])
        #expect(texts(101, 75) == ["75.8kg", "75.8kg", "75.7kg"])
        // 나누어떨어지는 값은 방법과 관계없이 같다.
        #expect(texts(102.5, 80) == ["82kg", "82kg", "82kg"])
    }

    @Test func 자는_민_쪽의_눈금에_맞추고_범위를_벗어나지_않는다() {
        #expect(WeightRuler.snapped(100.3, to: .kg) == Weight(value: 100.5, unit: .kg))
        #expect(WeightRuler.snapped(100, to: .lb) == Weight(value: 220, unit: .lb))
        #expect(WeightRuler.snapped(-3, to: .kg) == Weight(value: 0, unit: .kg))
        #expect(WeightRuler.snapped(5000, to: .kg) == Weight(value: 1000, unit: .kg))
    }
}
