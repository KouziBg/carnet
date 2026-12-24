import Foundation
import HealthKit
import Observation

/// Lecture seule des pas dans Santé. Rien n'est écrit ni conservé.
@MainActor @Observable
final class StepCounter {
    enum State: Equatable {
        case idle
        case count(Int)
        /// iOS ne dit pas si la lecture a été refusée ou s'il n'y a simplement aucun pas.
        case nothing
        case unavailable
    }

    private(set) var state: State = .idle
    @ObservationIgnored private let health = HKHealthStore()
    @ObservationIgnored private var latest = 0

    init(state: State = .idle) { self.state = state }

    func requestAccess() async {
        guard HKHealthStore.isHealthDataAvailable() else { state = .unavailable; return }
        try? await health.requestAuthorization(toShare: [], read: [HKQuantityType(.stepCount)])
    }

    func refresh(day: DayKey) async {
        guard HKHealthStore.isHealthDataAvailable() else { state = .unavailable; return }
        latest += 1
        let request = latest
        let total = await total(from: day.start(), to: day.adding(days: 1).start())
        // Une réponse tardive ne remplace pas celle du jour affiché.
        guard request == latest else { return }
        state = total.map { .count($0) } ?? .nothing
    }

    private func total(from start: Date, to end: Date) async -> Int? {
        let health = health
        return await withCheckedContinuation { continuation in
            let range = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
            // La somme cumulée de HealthKit gère les doublons entre sources.
            let query = HKStatisticsQuery(quantityType: HKQuantityType(.stepCount), quantitySamplePredicate: range,
                                          options: .cumulativeSum) { _, result, _ in
                continuation.resume(returning: result?.sumQuantity().map { Int($0.doubleValue(for: .count()).rounded()) })
            }
            health.execute(query)
        }
    }
}
