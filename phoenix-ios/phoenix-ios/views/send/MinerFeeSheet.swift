import SwiftUI
import PhoenixShared

fileprivate let filename = "MinerFeeSheet"
#if DEBUG && true
fileprivate var log = LoggerFactory.shared.logger(filename, .trace)
#else
fileprivate var log = LoggerFactory.shared.logger(filename, .warning)
#endif

struct MinerFeeSheet: View {
	
	enum Target {
		case spliceOut(btcAddress: String, amount: Bitcoin_kmpSatoshi)
		case expiredSwapIn(btcAddress: String)
		case rejectedSwapIn(btcAddress: String)
		case finalWallet(btcAddress: String)
		case simpleClose(channelIds: [Bitcoin_kmpByteVector32])
	}
	
	let target: Target
	
	@Binding var minerFeeInfo: MinerFeeInfo?
	@Binding var satsPerByte: String
	@Binding var parsedSatsPerByte: Result<NSNumber, TextFieldNumberStylerError>
	@Binding var mempoolRecommendedResponse: MempoolRecommendedResponse?
	
	@State var explicitlySelectedPriority: MinerFeePriority? = nil
	@State var feeBelowMinimum: Bool = false
	@State var showLowMinerFeeWarning: Bool = false
	
	@ObservedObject var currencyPrefs = CurrencyPrefs.current
	
	@Environment(\.colorScheme) var colorScheme: ColorScheme
	
	@EnvironmentObject var deviceInfo: DeviceInfo
	@EnvironmentObject var smartModalState: SmartModalState
	
	enum Field: Hashable {
		case satsPerByteTextField
	}
	@FocusState private var focusedField: Field?
	
	enum PriorityBoxWidth: Preference {}
	let priorityBoxWidthReader = GeometryPreferenceReader(
		key: AppendValue<PriorityBoxWidth>.self,
		value: { [$0.size.width] }
	)
	@State var priorityBoxWidth: CGFloat? = nil
	
	enum PriorityBoxHeight: Preference {}
	let priorityBoxHeightReader = GeometryPreferenceReader(
		key: AppendValue<PriorityBoxWidth>.self,
		value: { [$0.size.height] }
	)
	@State var priorityBoxHeight: CGFloat? = nil
	
	enum FooterContentHeight: Preference {}
	let footerContentHeightReader = GeometryPreferenceReader(
		key: AppendValue<FooterContentHeight>.self,
		value: { [$0.size.height] }
	)
	@State var footerContentHeight: CGFloat? = nil
	
	// --------------------------------------------------
	// MARK: View Builders
	// --------------------------------------------------
	
	@ViewBuilder
	var body: some View {
		
		if showLowMinerFeeWarning {
			LowMinerFeeWarning(showLowMinerFeeWarning: $showLowMinerFeeWarning)
				.onAppear {
					smartModalState.dismissable = false
				}
		} else {
			main()
				.onAppear {
					smartModalState.dismissable = true
				}
		}
	}
	
	@ViewBuilder
	func main() -> some View {
		
		VStack(alignment: HorizontalAlignment.center, spacing: 0) {
			header()
			ScrollView(.vertical) {
				content()
				footer()
			}
			.frame(maxHeight: scrollViewMaxHeight)
		}
		.onChange(of: satsPerByte) { _ in
			satsPerByteChanged()
		}
		.onChange(of: mempoolRecommendedResponse) { _ in
			mempoolRecommendedResponseChanged()
		}
	}
	
	@ViewBuilder
	func header() -> some View {
		
		HStack(alignment: VerticalAlignment.center, spacing: 0) {
			Text("Miner fee")
				.font(.title3)
				.accessibilityAddTraits(.isHeader)
				.accessibilitySortPriority(100)
			Spacer()
			Button {
				closeButtonTapped()
			} label: {
				Image("ic_cross")
					.resizable()
					.frame(width: 30, height: 30)
			}
			.accessibilityLabel("Close")
			.accessibilityHidden(smartModalState.dismissable)
		}
		.padding(.horizontal)
		.padding(.vertical, 8)
		.background(
			Color(UIColor.secondarySystemBackground)
				.cornerRadius(15, corners: [.topLeft, .topRight])
		)
		.padding(.bottom, 4)
	}
	
	@ViewBuilder
	func content() -> some View {
		
		VStack(alignment: HorizontalAlignment.center, spacing: 0) {
			
			priorityBoxes()
				.padding(.horizontal, 8)
				.padding(.top)
				.padding(.bottom, 30)
			minerFeeFormula()
				.padding(.horizontal)
		}
	}
	
	@ViewBuilder
	func priorityBoxes() -> some View {
		
		ViewThatFits {
			priorityBoxes_normal()
			priorityBoxes_accessibility()
		}
		.assignMaxPreference(for: priorityBoxWidthReader.key, to: $priorityBoxWidth)
		.assignMaxPreference(for: priorityBoxHeightReader.key, to: $priorityBoxHeight)
	}
	
	@ViewBuilder
	func priorityBoxes_normal() -> some View {
		
		Grid(horizontalSpacing: 8, verticalSpacing: 8) {
			GridRow(alignment: VerticalAlignment.center) {
				priorityBox_economy()
				priorityBox_low()
				
			}
			GridRow(alignment: VerticalAlignment.center) {
				priorityBox_medium()
				priorityBox_high()
			}
		} // </Grid>
	}
	
	@ViewBuilder
	func priorityBoxes_accessibility() -> some View {
		
		Grid(horizontalSpacing: 8, verticalSpacing: 8) {
			GridRow(alignment: VerticalAlignment.center) {
				priorityBox_economy()
			}
			GridRow(alignment: VerticalAlignment.center) {
				priorityBox_low()
			}
			GridRow(alignment: VerticalAlignment.center) {
				priorityBox_medium()
			}
			GridRow(alignment: VerticalAlignment.center) {
				priorityBox_high()
			}
		} // </Grid>
	}
	
	@ViewBuilder
	func priorityBox_economy() -> some View {
		
		GroupBox {
			VStack(alignment: HorizontalAlignment.center, spacing: 4) {
				Text("\(satsPerByteString(.none)) sats/vByte")
					.font(.subheadline)
					.foregroundColor(.secondary)
				Text("≈ 1+ days")
			}
		} label: {
			Text("No Priority")
		}
		.groupBoxStyle(PriorityBoxStyle(
			width: priorityBoxWidth,
			height: priorityBoxHeight,
			disabled: isPriorityDisabled(),
			selected: isPrioritySelected(.none),
			tapped: { priorityTapped(.none) }
		))
		.read(priorityBoxWidthReader)
		.read(priorityBoxHeightReader)
	}
	
	@ViewBuilder
	func priorityBox_low() -> some View {
		
		GroupBox {
			VStack(alignment: HorizontalAlignment.center, spacing: 4) {
				Text("\(satsPerByteString(.low)) sats/vByte")
					.font(.subheadline)
					.foregroundColor(.secondary)
				Text("≈ 1 hour")
			}
		} label: {
			Text("Low Priority")
		}
		.groupBoxStyle(PriorityBoxStyle(
			width: priorityBoxWidth,
			height: priorityBoxHeight,
			disabled: isPriorityDisabled(),
			selected: isPrioritySelected(.low),
			tapped: { priorityTapped(.low) }
		))
		.read(priorityBoxWidthReader)
		.read(priorityBoxHeightReader)
	}
	
	@ViewBuilder
	func priorityBox_medium() -> some View {
		
		GroupBox {
			VStack(alignment: HorizontalAlignment.center, spacing: 4) {
				Text("\(satsPerByteString(.medium)) sats/vByte")
					.font(.subheadline)
					.foregroundColor(.secondary)
				Text("≈ 30 minutes")
			}
		} label: {
			Text("Medium Priority")
		}
		.groupBoxStyle(PriorityBoxStyle(
			width: priorityBoxWidth,
			height: priorityBoxHeight,
			disabled: isPriorityDisabled(),
			selected: isPrioritySelected(.medium),
			tapped: { priorityTapped(.medium) }
		))
		.read(priorityBoxWidthReader)
		.read(priorityBoxHeightReader)
	}
	
	@ViewBuilder
	func priorityBox_high() -> some View {
		
		GroupBox {
			VStack(alignment: HorizontalAlignment.center, spacing: 4) {
				Text("\(satsPerByteString(.high)) sats/vByte")
					.font(.subheadline)
					.foregroundColor(.secondary)
				Text("≈ 10 minutes")
			}
		} label: {
			Text("High Priority")
		}
		.groupBoxStyle(PriorityBoxStyle(
			width: priorityBoxWidth,
			height: priorityBoxHeight,
			disabled: isPriorityDisabled(),
			selected: isPrioritySelected(.high),
			tapped: { priorityTapped(.high) }
		))
		.read(priorityBoxWidthReader)
		.read(priorityBoxHeightReader)
	}
	
	@ViewBuilder
	func minerFeeFormula() -> some View {
		
		HStack(alignment: VerticalAlignment.center, spacing: 12) {
			satsPerByteTextField()
			minerFeeAmounts()
		}
	}
	
	@ViewBuilder
	func satsPerByteTextField() -> some View {
		
		HStack(alignment: VerticalAlignment.firstTextBaseline, spacing: 0) {
			
			HStack(alignment: VerticalAlignment.center, spacing: 0) {
				
				TextField("", text: satsPerByteStyler().amountProxy)
					.keyboardType(.numberPad)
					.focused($focusedField, equals: .satsPerByteTextField)
					.frame(maxWidth: 40)
			}
			.padding(.vertical, 8)
			.padding(.horizontal, 12)
			.overlay(
				RoundedRectangle(cornerRadius: 8)
					.stroke(isInvalidSatsPerByte ? Color.appNegative : Color.textFieldBorder, lineWidth: 1)
			)
			
			Text(verbatim: "sats/vByte")
				.font(.callout)
				.foregroundColor(.secondary)
				.padding(.leading, 4)
		}
	}
	
	@ViewBuilder
	func minerFeeAmounts() -> some View {
		
		VStack(alignment: HorizontalAlignment.leading, spacing: 8) {
			
			let (btc, fiat) = minerFeeStrings()
			
			Text(verbatim: "= \(btc.string)")
			Text(verbatim: "≈ \(fiat.string)")
		}
		.font(.callout)
	}
	
	@ViewBuilder
	func footer() -> some View {
		
		ZStack {
			
			Button {
				reviewTransactionButtonTapped()
			} label: {
				Text("Review Transaction")
			}
			.font(.title3)
			.read(footerContentHeightReader)
			.frame(height: footerContentHeight, alignment: .bottom)
			.disabled(minerFeeInfo == nil)
			.isHidden(feeBelowMinimum)
			
			Group {
				if let mrr = mempoolRecommendedResponse {
					Text("Feerate below minimum allowed by mempool: \(satsPerByteString(mrr.minimumFee)) sats/vByte")
				} else {
					Text("Feerate below minimum allowed by mempool.")
				}
			}
			.font(.callout)
			.foregroundColor(.appNegative)
			.multilineTextAlignment(.center)
			.read(footerContentHeightReader)
			.frame(height: footerContentHeight, alignment: .bottom)
			.isHidden(!feeBelowMinimum)
		}
		.padding()
		.padding(.top)
	}
	
	// --------------------------------------------------
	// MARK: View Helpers
	// --------------------------------------------------
	
	var scrollViewMaxHeight: CGFloat {
		
		if deviceInfo.isShortHeight {
			return CGFloat.infinity
		} else {
			return deviceInfo.windowSize.height * 0.6
		}
	}
	
	var isInvalidSatsPerByte: Bool {
		switch parsedSatsPerByte {
		case .success(_):
			return false
			
		case .failure(let reason):
			switch reason {
				case .emptyInput   : return false
				case .invalidInput : return true
			}
		}
	}
	
	func satsPerByteStyler() -> TextFieldNumberStyler {
		
		let formatter = NumberFormatter()
		formatter.numberStyle = .decimal
		
		return TextFieldNumberStyler(
			formatter: formatter,
			amount: $satsPerByte,
			parsedAmount: $parsedSatsPerByte,
			userDidEdit: userDidEditSatsPerByteField
		)
	}
	
	func satsPerByte(_ priority: MinerFeePriority) -> (Double, String)? {
		
		guard let mempoolRecommendedResponse else {
			return nil
		}
		
		let doubleValue = mempoolRecommendedResponse.feeForPriority(priority)
		let stringValue = satsPerByteString(doubleValue)
		
		return (doubleValue, stringValue)
	}
	
	func satsPerByteString(_ value: Double) -> String {
		
		let nf = NumberFormatter()
		nf.numberStyle = .decimal
		nf.minimumFractionDigits = 0
		nf.maximumFractionDigits = 1
		
		return nf.string(from: NSNumber(value: value)) ?? "?"
	}
	
	func satsPerByteString(_ priority: MinerFeePriority) -> String {
		
		let tuple = satsPerByte(priority)
		return tuple?.1 ?? "?"
	}
	
	func isPriorityDisabled() -> Bool {
		
		return (mempoolRecommendedResponse == nil)
	}
	
	func isPrioritySelected(_ priority: MinerFeePriority) -> Bool {
		
		guard let mempoolRecommendedResponse else {
			return false
		}
		
		if let explicitlySelectedPriority {
			return explicitlySelectedPriority == priority
		}
			
		guard let amount = try? parsedSatsPerByte.get() else {
			return false
		}
		
		switch priority {
			case .none:
				return amount.doubleValue == mempoolRecommendedResponse.feeForPriority(.none)
			
			case .low:
				return amount.doubleValue == mempoolRecommendedResponse.feeForPriority(.low) &&
				       amount.doubleValue != mempoolRecommendedResponse.feeForPriority(.none)
			
			case .medium:
				return amount.doubleValue == mempoolRecommendedResponse.feeForPriority(.medium) &&
				       amount.doubleValue != mempoolRecommendedResponse.feeForPriority(.high)
			
			case .high:
				return amount.doubleValue == mempoolRecommendedResponse.feeForPriority(.high) &&
				       amount.doubleValue != mempoolRecommendedResponse.feeForPriority(.medium)
		}
	}
	
	func minerFeeStrings() -> (FormattedAmount, FormattedAmount) {
		
		guard let minerFeeInfo else {
			let btc = Utils.unknownBitcoinAmount(bitcoinUnit: currencyPrefs.bitcoinUnit)
			let fiat = Utils.unknownFiatAmount(fiatCurrency: currencyPrefs.fiatCurrency)
			return (btc, fiat)
		}
		
		let btc = Utils.formatBitcoin(currencyPrefs, sat: minerFeeInfo.minerFee)
		let fiat = Utils.formatFiat(currencyPrefs, sat: minerFeeInfo.minerFee)
		return (btc, fiat)
	}
	
	func requiresLowMinerFeeWarning() -> Bool {
		
		guard
			let satsPerByte_number = try? parsedSatsPerByte.get(),
			let mrr = mempoolRecommendedResponse
		else {
			return false
		}
		
		return satsPerByte_number.doubleValue < mrr.economyFee
	}
	
	// --------------------------------------------------
	// MARK: Actions
	// --------------------------------------------------
	
	func priorityTapped(_ priority: MinerFeePriority) {
		log.trace("priorityTapped()")
		
		guard let tuple = satsPerByte(priority) else {
			return
		}
		
		explicitlySelectedPriority = priority
		parsedSatsPerByte = .success(NSNumber(value: tuple.0))
		satsPerByte = tuple.1
	}
	
	func userDidEditSatsPerByteField() {
		log.trace("userDidEditSatsPerByteField()")
		
		explicitlySelectedPriority = nil
	}
	
	func satsPerByteChanged() {
		log.trace("satsPerByteChanged(): \(satsPerByte)")
		
		minerFeeInfo = nil
		guard let satsPerByte_number = try? parsedSatsPerByte.get() else {
			return
		}
		
		if let mrr = mempoolRecommendedResponse, mrr.minimumFee > satsPerByte_number.doubleValue {
			feeBelowMinimum = true
		} else {
			feeBelowMinimum = false
			
			let satsPerByte_satoshi = Bitcoin_kmpSatoshi(sat: satsPerByte_number.int64Value)
			updateMinerFeeInfo(satsPerByte_satoshi)
		}
	}
	
	func mempoolRecommendedResponseChanged() {
		log.trace("mempoolRecommendedResponseChanged()")
		
		// The UI will change, so we need to reset the geometry measurements
		priorityBoxWidth = nil
		
		// Might need to display an error (if minimumFee increased)
		satsPerByteChanged()
	}
	
	func closeButtonTapped() {
		log.trace("closeButtonTapped()")
		showWarningOrClose()
	}
	
	func reviewTransactionButtonTapped() {
		log.trace("reviewTransactionButtonTapped()")
		showWarningOrClose()
	}
	
	func showWarningOrClose() {
		log.trace("showWarningOrClose()")
		
		if requiresLowMinerFeeWarning() {
			showLowMinerFeeWarning = true
		} else {
			smartModalState.close()
		}
	}
	
	// --------------------------------------------------
	// MARK: Utilities
	// --------------------------------------------------
	
	func updateMinerFeeInfo(_ satsPerByte_satoshi: Bitcoin_kmpSatoshi) {
		
		let feePerByte = Lightning_kmpFeeratePerByte(feerate: satsPerByte_satoshi)
		let feePerKw = Lightning_kmpFeeratePerKw(feeratePerByte: feePerByte)
		
		switch target {
		case .spliceOut(let btcAddress, let amount):
			updateMinerFeeInfo_SpliceOut(feePerKw, btcAddress, amount)
		case .expiredSwapIn(let btcAddress):
			updateMinerFeeInfo_ExpiredSwapIn(feePerKw, btcAddress)
		case .rejectedSwapIn(let btcAddress):
			updateMinerFeeInfo_RejectedSwapIn(feePerKw, btcAddress)
		case .finalWallet(let btcAddress):
			updateMinerFeeInfo_FinalWallet(feePerKw, btcAddress)
		case .simpleClose(let channelIds):
			updateMinerFeeInfo_SimpleClose(feePerKw, channelIds)
		}
	}
	
	func updateMinerFeeInfo_SpliceOut(
		_ feePerKw: Lightning_kmpFeeratePerKw,
		_ btcAddress: String,
		_ amount: Bitcoin_kmpSatoshi
	) {
		log.trace("updateMinerFeeInfo_SpliceOut()")
		
		let chain = Biz.business.chain
		guard
			let peer = Biz.business.peerManager.peerStateValue(),
			let scriptVector = Parser.shared.addressToPublicKeyScriptOrNull(chain: chain, address: btcAddress)
		else {
			return
		}
		
		let originalSatsPerByte = satsPerByte
		Task { @MainActor in
			do {
				let pair = try await peer.estimateFeeForSpliceOut(
					amount: amount,
					scriptPubKey: scriptVector,
					targetFeerate: feePerKw
				)
				
				if let pair = pair,
					let updatedFeePerKw: Lightning_kmpFeeratePerKw = pair.first,
					let fees: Lightning_kmpChannelManagementFees = pair.second
				{
					if self.satsPerByte == originalSatsPerByte {
						self.minerFeeInfo = MinerFeeInfo(
							pubKeyScript: scriptVector,
							transaction: nil,
							feerate: updatedFeePerKw,
							minerFee: fees.miningFee
						)
					}
				} else {
					log.error("Error: peer.estimateFeeForSpliceOut() == nil")
				}
				
			} catch {
				log.error("Error: \(error)")
			}
			
		} // </Task>
	}
	
	func updateMinerFeeInfo_ExpiredSwapIn(
		_ feePerKw: Lightning_kmpFeeratePerKw,
		_ btcAddress: String
	) {
		log.trace("updateMinerFeeInfo_ExpiredSwapIn()")
		
		let chain = Biz.business.chain
		guard
			let keyManager = Biz.business.walletManager.keyManagerValue(),
			let scriptVector = Parser.shared.addressToPublicKeyScriptOrNull(chain: chain, address: btcAddress)
		else {
			return
		}
		
	#if DEBUG
		let siw = Biz.business.balanceManager.swapInWalletValue()
	//	let swapInWallet = siw.fakeBlockHeight(plus: Int32(144 * 30 * 6)) // 6 months: test readyForRefund
		let swapInWallet = siw
	#else
		let swapInWallet = Biz.business.balanceManager.swapInWalletValue()
	#endif
		
		let pair: KotlinPair<Bitcoin_kmpTransaction, Bitcoin_kmpSatoshi>? =
			swapInWallet._spendExpiredSwapIn(
				swapInKeys: keyManager.swapInOnChainWallet,
				scriptPubKey: scriptVector,
				feerate: feePerKw
			)
		
		guard
			let tx = pair?.first,
			let minerFee = pair?.second
		else {
			log.debug("updateMinerFeeInfo_ExpiredSwapIn: swapInWallet.spendExpiredSwapIn() returned null")
			return
		}
		
		minerFeeInfo = MinerFeeInfo(
			pubKeyScript: nil,
			transaction: tx,
			feerate: feePerKw,
			minerFee: minerFee
		)
	}
	
	func updateMinerFeeInfo_RejectedSwapIn(
		_ feePerKw: Lightning_kmpFeeratePerKw,
		_ btcAddress: String
	) {
		log.trace("updateMinerFeeInfo_RejectedSwapIn()")
		
		let chain = Biz.business.chain
		guard
			let peer = Biz.business.peerManager.peerStateValue(),
			let scriptVector = Parser.shared.addressToPublicKeyScriptOrNull(chain: chain, address: btcAddress)
		else {
			return
		}
		
		// The transaction is not signed yet: it must be co-signed by the server when sending.
		let pair: KotlinPair<Bitcoin_kmpTransaction, Bitcoin_kmpSatoshi>? =
			peer.estimateFeeForRejectedSwapInRefund(
				scriptPubKey: scriptVector,
				feerate: feePerKw
			)
		
		guard
			let tx = pair?.first,
			let minerFee = pair?.second
		else {
			log.debug("updateMinerFeeInfo_RejectedSwapIn: peer.estimateFeeForRejectedSwapInRefund() returned null")
			return
		}
		
		minerFeeInfo = MinerFeeInfo(
			pubKeyScript: scriptVector,
			transaction: tx,
			feerate: feePerKw,
			minerFee: minerFee
		)
	}
	
	func updateMinerFeeInfo_FinalWallet(
		_ feePerKw: Lightning_kmpFeeratePerKw,
		_ btcAddress: String
	) {
		log.trace("updateMinerFeeInfo_FinalWallet()")
		
		guard
			let peer = Biz.business.peerManager.peerStateValue(),
			let finalWallet = peer.finalWallet
		else {
			return
		}
		
		let pair: KotlinPair<Bitcoin_kmpTransaction, Bitcoin_kmpSatoshi>? =
			finalWallet.buildSendAllTransaction(
				bitcoinAddress: btcAddress,
				feerate: feePerKw
			)
		
		guard
			let tx = pair?.first,
			let minerFee = pair?.second
		else {
			log.debug("updateMinerFeeInfo_FinalWallet: finalWallet.buildSendAllTransaction() returned null")
			return
		}
		
		minerFeeInfo = MinerFeeInfo(
			pubKeyScript: nil,
			transaction: tx,
			feerate: feePerKw,
			minerFee: minerFee
		)
	}
	
	func updateMinerFeeInfo_SimpleClose(
		_ feePerKw: Lightning_kmpFeeratePerKw,
		_ channelIds: [Bitcoin_kmpByteVector32]
	) {
		log.trace("updateMinerFeeInfo_SimpleClose()")
		
		guard let peer = Biz.business.peerManager.peerStateValue() else {
			return
		}
		
		var sats: Int64 = 0
		for channelId in channelIds {
			if let result = peer.estimateFeeForMutualClose(channelId: channelId, targetFeerate: feePerKw) {
				sats += result.total.sat
			} else {
				log.info("No fee estimate for channel \(channelId.toHex())")
			}
		}
		
		minerFeeInfo = MinerFeeInfo(
			pubKeyScript: nil,
			transaction: nil,
			feerate: feePerKw,
			minerFee: Bitcoin_kmpSatoshi(sat: sats)
		)
	}
}
