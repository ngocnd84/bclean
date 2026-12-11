package vn.bentic.bclean.core

import android.app.Activity
import android.content.Context
import com.android.billingclient.api.AcknowledgePurchaseParams
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClient.BillingResponseCode
import com.android.billingclient.api.BillingClient.ProductType
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.PurchasesUpdatedListener
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/** Một gói hiển thị trên paywall (giá lấy từ Google Play theo đúng tiền tệ của người dùng). */
data class PlanInfo(
    val productId: String,
    val formattedPrice: String,
    val priceMicros: Long,
    val isSubscription: Boolean,
    val billingPeriod: String?,   // ISO 8601, ví dụ P1W, P1Y
    val freeTrialDays: Int?,
)

sealed interface PurchaseEvent {
    data object Success : PurchaseEvent
    data object Pending : PurchaseEvent
    data object Cancelled : PurchaseEvent
    data class Failed(val message: String) : PurchaseEvent
}

/**
 * Google Play Billing Library 8 — không cần server.
 * Product ID phải trùng với Play Console (giống iOS để dễ quản lý):
 *  - vn.bentic.bclean.lifetime  (sản phẩm mua 1 lần)
 *  - vn.bentic.bclean.yearly    (gói thuê bao, 1 base plan theo năm)
 *  - vn.bentic.bclean.weekly    (gói thuê bao, 1 base plan theo tuần + ưu đãi dùng thử)
 */
class BillingManager(context: Context) : PurchasesUpdatedListener {

    companion object {
        const val LIFETIME = "vn.bentic.bclean.lifetime"
        const val YEARLY = "vn.bentic.bclean.yearly"
        const val WEEKLY = "vn.bentic.bclean.weekly"
        val ORDER = listOf(LIFETIME, YEARLY, WEEKLY)
        private val SUBS = listOf(YEARLY, WEEKLY)
    }

    private val client: BillingClient = BillingClient.newBuilder(context.applicationContext)
        .setListener(this)
        .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
        .enableAutoServiceReconnection()
        .build()

    private val details = HashMap<String, ProductDetails>()
    private var ownedInApp = emptySet<String>()
    private var ownedSubs = emptySet<String>()

    private val _plans = MutableStateFlow<List<PlanInfo>>(emptyList())
    val plans: StateFlow<List<PlanInfo>> = _plans.asStateFlow()

    private val _owned = MutableStateFlow<Set<String>>(emptySet())
    val owned: StateFlow<Set<String>> = _owned.asStateFlow()

    private val _ready = MutableStateFlow(false)
    val ready: StateFlow<Boolean> = _ready.asStateFlow()

    var onEvent: ((PurchaseEvent) -> Unit)? = null

    fun start() {
        client.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(billingResult: BillingResult) {
                if (billingResult.responseCode == BillingResponseCode.OK) {
                    _ready.value = true
                    queryProducts()
                    refreshPurchases()
                }
            }

            override fun onBillingServiceDisconnected() {
                _ready.value = false
            }
        })
    }

    // region Sản phẩm

    fun queryProducts() {
        val inApp = QueryProductDetailsParams.newBuilder()
            .setProductList(
                listOf(
                    QueryProductDetailsParams.Product.newBuilder()
                        .setProductId(LIFETIME)
                        .setProductType(ProductType.INAPP)
                        .build()
                )
            )
            .build()
        val subs = QueryProductDetailsParams.newBuilder()
            .setProductList(
                SUBS.map {
                    QueryProductDetailsParams.Product.newBuilder()
                        .setProductId(it)
                        .setProductType(ProductType.SUBS)
                        .build()
                }
            )
            .build()
        client.queryProductDetailsAsync(inApp) { billingResult, result ->
            if (billingResult.responseCode == BillingResponseCode.OK) store(result.productDetailsList)
        }
        client.queryProductDetailsAsync(subs) { billingResult, result ->
            if (billingResult.responseCode == BillingResponseCode.OK) store(result.productDetailsList)
        }
    }

    @Synchronized
    private fun store(list: List<ProductDetails>) {
        list.forEach { details[it.productId] = it }
        _plans.value = ORDER.mapNotNull { id -> details[id]?.let { toPlan(it) } }
    }

    /** Ưu đãi một lần rẻ nhất mà người dùng được hưởng (nếu Play Console có tạo ưu đãi giảm giá). */
    private fun bestOneTime(pd: ProductDetails): ProductDetails.OneTimePurchaseOfferDetails? {
        val list = pd.oneTimePurchaseOfferDetailsList
        if (!list.isNullOrEmpty()) return list.minByOrNull { it.priceAmountMicros }
        return pd.oneTimePurchaseOfferDetails
    }

    /** Ưu tiên ưu đãi có dùng thử miễn phí, nếu không thì lấy gói cơ bản. */
    private fun bestSubOffer(pd: ProductDetails): ProductDetails.SubscriptionOfferDetails? {
        val offers = pd.subscriptionOfferDetails ?: return null
        return offers.firstOrNull { o -> o.pricingPhases.pricingPhaseList.any { it.priceAmountMicros == 0L } }
            ?: offers.firstOrNull()
    }

    private fun toPlan(pd: ProductDetails): PlanInfo? {
        return if (pd.productType == ProductType.INAPP) {
            val o = bestOneTime(pd) ?: return null
            PlanInfo(pd.productId, o.formattedPrice, o.priceAmountMicros, false, null, null)
        } else {
            val offer = bestSubOffer(pd) ?: return null
            val phases = offer.pricingPhases.pricingPhaseList
            val recurring = phases.lastOrNull() ?: return null
            val trial = phases.firstOrNull { it.priceAmountMicros == 0L }?.billingPeriod?.let { periodDays(it) }
            PlanInfo(pd.productId, recurring.formattedPrice, recurring.priceAmountMicros, true, recurring.billingPeriod, trial)
        }
    }

    private fun periodDays(iso: String): Int? {
        val m = Regex("P(\\d+)([DWMY])").find(iso) ?: return null
        val n = m.groupValues[1].toInt()
        return when (m.groupValues[2]) {
            "D" -> n
            "W" -> n * 7
            "M" -> n * 30
            else -> n * 365
        }
    }

    // endregion

    // region Mua & khôi phục

    /** Mở màn hình thanh toán Google Play. Trả về false nếu chưa có thông tin sản phẩm. */
    fun launch(activity: Activity, productId: String): Boolean {
        val pd = synchronized(this) { details[productId] } ?: return false
        val token = if (pd.productType == ProductType.INAPP) bestOneTime(pd)?.offerToken else bestSubOffer(pd)?.offerToken
        val params = BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(pd)
        if (token != null) params.setOfferToken(token)
        val flow = BillingFlowParams.newBuilder().setProductDetailsParamsList(listOf(params.build())).build()
        val r = client.launchBillingFlow(activity, flow)
        return r.responseCode == BillingResponseCode.OK
    }

    override fun onPurchasesUpdated(billingResult: BillingResult, purchases: MutableList<Purchase>?) {
        when (billingResult.responseCode) {
            BillingResponseCode.OK -> purchases?.forEach { handle(it, notify = true) }
            BillingResponseCode.USER_CANCELED -> onEvent?.invoke(PurchaseEvent.Cancelled)
            BillingResponseCode.ITEM_ALREADY_OWNED -> {
                refreshPurchases()
                onEvent?.invoke(PurchaseEvent.Success)
            }
            else -> onEvent?.invoke(PurchaseEvent.Failed(billingResult.debugMessage.ifBlank { "Billing error ${billingResult.responseCode}" }))
        }
    }

    private fun handle(purchase: Purchase, notify: Boolean) {
        when (purchase.purchaseState) {
            Purchase.PurchaseState.PURCHASED -> {
                acknowledge(purchase)
                refreshPurchases()
                if (notify) onEvent?.invoke(PurchaseEvent.Success)
            }
            Purchase.PurchaseState.PENDING -> if (notify) onEvent?.invoke(PurchaseEvent.Pending)
            else -> Unit
        }
    }

    /** Google yêu cầu xác nhận (acknowledge) trong 3 ngày, nếu không giao dịch bị hoàn tiền tự động. */
    private fun acknowledge(purchase: Purchase) {
        if (purchase.purchaseState != Purchase.PurchaseState.PURCHASED || purchase.isAcknowledged) return
        val params = AcknowledgePurchaseParams.newBuilder().setPurchaseToken(purchase.purchaseToken).build()
        client.acknowledgePurchase(params) { }
    }

    /** Đọc lại các gói đã mua (dùng khi mở app và khi bấm "Khôi phục giao dịch"). */
    fun refreshPurchases(onDone: ((Boolean) -> Unit)? = null) {
        client.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(ProductType.INAPP).build()) { r, list ->
            if (r.responseCode == BillingResponseCode.OK) {
                ownedInApp = list.filter { it.purchaseState == Purchase.PurchaseState.PURCHASED }.flatMap { it.products }.toSet()
                list.forEach { acknowledge(it) }
            }
            client.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(ProductType.SUBS).build()) { r2, list2 ->
                if (r2.responseCode == BillingResponseCode.OK) {
                    ownedSubs = list2.filter { it.purchaseState == Purchase.PurchaseState.PURCHASED }.flatMap { it.products }.toSet()
                }
                val all = (ownedInApp + ownedSubs).filter { it in ORDER }.toSet()
                _owned.value = all
                onDone?.invoke(all.isNotEmpty())
            }
        }
    }

    // endregion
}
