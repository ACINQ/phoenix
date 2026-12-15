import Foundation
import PhoenixShared

struct MinerFeeInfo {
	let pubKeyScript: Bitcoin_kmpByteVector? // For targets: .spliceOut, .rejectedSwapIn
	let transaction: Bitcoin_kmpTransaction? // For targets: .expiredSwapIn, .rejectedSwapIn (unsigned), .finalWallet
	let feerate: Lightning_kmpFeeratePerKw
	let minerFee: Bitcoin_kmpSatoshi
}
