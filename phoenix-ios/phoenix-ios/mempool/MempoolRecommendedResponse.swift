import Foundation
import PhoenixShared


enum MinerFeePriority {
	case none
	case low
	case medium
	case high
}

struct MempoolRecommendedResponse: Equatable, Codable {
	let fastestFee: Double
	let halfHourFee: Double
	let hourFee: Double
	let economyFee: Double
	let minimumFee: Double
	
	let timestamp: Date = Date.now // always using our own timestamp here
	
	// Tell compiler to ignore `timestamp` property when decoding
	private enum CodingKeys: String, CodingKey {
		case fastestFee
		case halfHourFee
		case hourFee
		case economyFee
		case minimumFee
	}
	
	func feeForPriority(_ priority: MinerFeePriority) -> Double {
		switch priority {
			case .none   : return economyFee
			case .low    : return hourFee
			case .medium : return halfHourFee
			case .high   : return fastestFee
		}
	}
	
	enum FetchError: Error {
		case network(underlying: Error)
		case decoding(underlying: Error)
		case invalidValues
	}
	
	/// Upper bound for a plausible feerate (sat/vB). Values above this, negative or non-finite values
	/// mean the response is broken or hostile, and it is rejected.
	private static let maxPlausibleFeerate: Double = 10_000
	
	var hasPlausibleValues: Bool {
		return [fastestFee, halfHourFee, hourFee, economyFee, minimumFee].allSatisfy {
			$0.isFinite && $0 >= 0 && $0 <= Self.maxPlausibleFeerate
		}
	}
	
	@MainActor
	static func fetch() async -> Result<MempoolRecommendedResponse, FetchError> {
		
		let url = URL(string: "https://mempool.space/api/v1/fees/recommended")!
		let request = URLRequest(url: url)
		
		let data: Data
		do {
			(data, _) = try await URLSession.shared.data(for: request)
		} catch {
			return .failure(.network(underlying: error))
		}
		
		let response: MempoolRecommendedResponse
		do {
			response = try JSONDecoder().decode(MempoolRecommendedResponse.self, from: data)
		} catch {
			return .failure(.decoding(underlying: error))
		}
		
		guard response.hasPlausibleValues else {
			return .failure(.invalidValues)
		}
		
		return .success(response)
	}
	
	/// Converts a feerate from the (untrusted) mempool.space response to an integer.
	/// `Int64(Double)` traps on NaN, infinity or an out-of-range value, which a hostile or broken
	/// response could use to crash the app. `fetch` already rejects such responses: clamping is a
	/// backstop in case an instance is created another way.
	private static func toSats(_ value: Double) -> Int64 {
		guard value.isFinite else { return 0 }
		return Int64(min(max(value, 0), 1_000_000))
	}
	
	func toKotlin() -> MempoolFeerate {
		
		return MempoolFeerate(
			fastest: Lightning_kmpFeeratePerByte(feerate: Bitcoin_kmpSatoshi(sat: Self.toSats(fastestFee))),
			halfHour: Lightning_kmpFeeratePerByte(feerate: Bitcoin_kmpSatoshi(sat: Self.toSats(halfHourFee))),
			hour: Lightning_kmpFeeratePerByte(feerate: Bitcoin_kmpSatoshi(sat: Self.toSats(hourFee))),
			economy: Lightning_kmpFeeratePerByte(feerate: Bitcoin_kmpSatoshi(sat: Self.toSats(economyFee))),
			minimum: Lightning_kmpFeeratePerByte(feerate: Bitcoin_kmpSatoshi(sat: Self.toSats(minimumFee))),
			timestamp: timestamp.toMilliseconds()
		)
	}
	
	func swapEstimationFee(hasNoChannels: Bool) -> Bitcoin_kmpSatoshi {
		
		return self.toKotlin().swapEstimationFee(hasNoChannels: hasNoChannels)
	}
	
	func payToOpenEstimationFee(amount: Lightning_kmpMilliSatoshi, hasNoChannels: Bool) -> Bitcoin_kmpSatoshi {
		
		return self.toKotlin().payToOpenEstimationFee(amount: amount, hasNoChannels: hasNoChannels)
	}
}
