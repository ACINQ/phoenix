/*
 * Copyright 2026 ACINQ SAS
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

package fr.acinq.phoenix.android.components

import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.material.MaterialTheme
import androidx.compose.material.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import fr.acinq.phoenix.PhoenixBusiness
import fr.acinq.phoenix.android.R
import fr.acinq.phoenix.android.components.layouts.Card
import fr.acinq.phoenix.android.utils.converters.AmountFormatter.toPrettyString
import fr.acinq.phoenix.data.BitcoinUnit
import fr.acinq.phoenix.utils.transactions.UnsignedTxSummaryHelper

/**
 * A card with a short summary of [rawTx], a transaction that the wallet did not build: where the funds go.
 * Meant to be shown below the signature produced by a debugging tool, so the user can see what they signed.
 * Shows nothing if the transaction cannot be decoded.
 */
@Composable
fun UnsignedTxDetails(
    business: PhoenixBusiness,
    rawTx: String,
) {
    val outputs = remember(rawTx) { UnsignedTxSummaryHelper.outputs(business, rawTx) } ?: return

    Card(internalPadding = PaddingValues(16.dp)) {
        Text(text = stringResource(R.string.unsignedtx_details_title), style = MaterialTheme.typography.body2)
        Spacer(modifier = Modifier.height(4.dp))
        outputs.forEach { output ->
            Text(
                text = stringResource(
                    R.string.unsignedtx_details_output,
                    output.amount.toPrettyString(BitcoinUnit.Sat, withUnit = true),
                    output.address ?: stringResource(R.string.unsignedtx_details_unknown_script),
                )
            )
        }
    }
}
