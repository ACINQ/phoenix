import SwiftUI
import PhoenixShared

/// A section with a short summary of `rawTx`, a transaction that the wallet did not build: where the funds go.
/// Meant to be shown below the signature produced by a debugging tool, so the user can see what they signed.
///
/// Shows nothing if the transaction cannot be decoded. Meant to be used inside a `List`.
///
struct UnsignedTxDetails: View {
	
	let rawTx: String
	
	@ViewBuilder
	var body: some View {
		if let outputs = UnsignedTxSummaryHelper.shared.outputs(business: Biz.business, rawTx: rawTx) {
			Section {
				VStack(alignment: .leading, spacing: 4) {
					Text("Summary of the transaction signed:")
						.font(.callout)
						.foregroundColor(.secondary)
					ForEach(Array(outputs.enumerated()), id: \.offset) { _, output in
						Text("\(Utils.formatBitcoin(sat: output.amount, bitcoinUnit: .sat).string) to \(output.address ?? "a non-standard script")")
					}
				}
				.frame(maxWidth: .infinity, alignment: .leading)
			}
		}
	}
}
