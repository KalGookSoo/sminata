//

import Testing
@testable import sminata

@MainActor
struct PlateLoadingTests {
    private func plates(_ loading: PlateLoading) -> [Double] {
        loading.plates.flatMap { Array(repeating: $0.weight, count: $0.count) }
    }

    @Test func 한쪽_원판을_무거운_순서로_구한다() throws {
        let kg = try #require(PlateLoading(target: 142.5, bar: 20, unit: .kg))
        #expect(plates(kg) == [25, 25, 10, 1.25])
        #expect(kg.total == 142.5)
        #expect(kg.remainder == 0)
        let lb = try #require(PlateLoading(target: 275, bar: 45, unit: .lb))
        #expect(plates(lb) == [45, 45, 25])
        #expect(lb.total == 275)
    }

    @Test func 맞출_수_없으면_넘지_않는_가장_가까운_무게와_나머지를_구한다() throws {
        let loading = try #require(PlateLoading(target: 101, bar: 20, unit: .kg))
        #expect(plates(loading) == [25, 15])
        #expect(loading.total == 100)
        #expect(loading.remainder == 1)
        #expect(PlateLoading(target: 15, bar: 20, unit: .kg) == nil)
        #expect(PlateLoading(target: 20, bar: 20, unit: .kg)?.plates == [])
    }
}
