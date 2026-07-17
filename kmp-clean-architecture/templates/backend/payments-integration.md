# Payments Integration Template (three-lane architecture)

Stripe-style payments in a KMP app split into three lanes. The invariant that makes it safe: **the client never writes payment state.** It renders UI, calls orchestrators, and *reads* Firestore docs that only the backend writes.

```
Lane 1: native SDK        Lane 2: callables            Lane 3: webhooks
(payment UI only)         (prepare / finalize / retry)  (source of truth for money)
Android PaymentSheet  ->  prepareCard, finalizeCard  <- provider events, signature-
iOS PaymentSheet          retryCharge orchestrators     verified, idempotent handlers
        \                     |                           |
         \                    v                           v
          reads <------- Firestore payment docs (written ONLY by lanes 2+3)
```

## Lane 1 — Native client SDK (UI only)

The provider's native SDK (Stripe PaymentSheet etc.) runs in `androidApp`/`iosApp`, not in shared code. Shared code hands it a platform-agnostic params object:

```kotlin
// domain/model/payment/
sealed interface PaymentPreparation {
    data class HasSavedCard(val customerId: String) : PaymentPreparation
    data class NeedsCardSetup(val params: PaymentSheetParams) : PaymentPreparation
}
data class PaymentSheetParams(
    val setupIntentClientSecret: String,
    val ephemeralKeySecret: String,
    val customerId: String,
    val publishableKey: String,   // publishable = safe on client
)
```

The SDK collects the card and confirms the SetupIntent/PaymentIntent directly with the provider — raw card data never touches your backend or shared code.

## Lane 2 — Callable orchestrators (prepare / finalize / retry)

Server-side `withCallable` functions (see `firebase-functions.md`) own every provider-API call that needs the secret key. Repository is a thin caller:

```kotlin
class PaymentRepositoryImpl(private val functions: FirebaseFunctions) : PaymentRepository {

    override suspend fun preparePaymentMethod(forceNew: Boolean): Result<PaymentPreparation, Error> = try {
        val res = functions.httpsCallable("prepareRenterCard").invoke(mapOf("forceNew" to forceNew))
        val data = res.data<PrepareRenterCardResponse>()
        if (data.hasSavedCard && !forceNew) {
            Result.Success(PaymentPreparation.HasSavedCard(data.customerId ?: ""))
        } else {
            Result.Success(PaymentPreparation.NeedsCardSetup(PaymentSheetParams(
                setupIntentClientSecret = data.setupIntentClientSecret ?: return Result.Failure(PaymentError("Missing client secret")),
                ephemeralKeySecret = data.ephemeralKeySecret ?: return Result.Failure(PaymentError("Missing ephemeral key")),
                customerId = data.customerId ?: return Result.Failure(PaymentError("Missing customerId")),
                publishableKey = data.publishableKey ?: return Result.Failure(PaymentError("Missing publishableKey")),
            )))
        }
    } catch (e: CancellationException) { throw e }
    catch (t: Throwable) { Result.Failure(toPaymentError(t, PaymentOperation.PREPARE_CARD)) }

    override suspend fun finalizeCardSetup(setupIntentId: String): Result<String, Error> = /* callable "finalizeCardSetup" */
    override suspend fun retryCharge(bookingId: String): Result<RetryResult, Error> = /* callable "retryDepositReauth" */
}
```

Orchestrator conventions (`functions/src/payments/orchestrators/*.ts`):
- **prepare**: get-or-create customer, reuse saved payment method if present, else create SetupIntent + ephemeral key; return flat fields (Android/iOS-compatible JSON).
- **finalize**: verify the intent status with the provider, persist `hasDefaultPaymentMethod` etc. to Firestore.
- **retry**: re-attempt a failed authorization; return structured `{ ok, errorCode, requiresAuthentication, alreadyResolved }` rather than throwing, so the UI can branch.
- Idempotency keys: unique-per-attempt (`{uid}_setupIntent_{timestamp}`) when params vary per call; static keys conflict and 500 on retry.
- Payment-path entry points may set `minInstances: 1` to avoid cold-start before the payment sheet.

## Lane 3 — Webhook side-channel (source of truth)

Money state (charge succeeded/failed, dispute opened) is only trusted when the provider says so via webhook. Skeleton:

```ts
// functions/src/payments/webhooks/webhookRouter.ts — called from an onRequest handler
export async function handleProviderWebhook(req, res, { webhookSecret }) {
  // 1. Signature verification — reject anything unsigned
  const sig = req.headers["provider-signature"];
  if (!sig) { res.status(400).send("Missing signature"); return; }
  let event;
  try { event = provider.webhooks.constructEvent(req.rawBody, sig, webhookSecret); }
  catch (err) { res.status(400).send(`Webhook Error: ${err.message}`); return; }

  // 2. Idempotency — claim event.id BEFORE processing (Firestore create-if-absent)
  const claimed = await claimWebhookEvent(event.id, event.type);
  if (!claimed) { res.json({ received: true, skipped: true }); return; }

  // 3. Route by type; each handler writes Firestore payment docs transactionally
  try {
    switch (event.type) {
      case "payment_intent.succeeded":       await handlePaymentSucceeded(event.data.object, event.id); break;
      case "payment_intent.payment_failed":  await handlePaymentFailed(event.data.object, event.id); break;
      case "charge.dispute.created":         await handleDisputeCreated(event.data.object); break;
      default: log.warn("Unhandled webhook event", { type: event.type });
    }
    await markWebhookEventProcessed(event.id);
    res.json({ received: true });
  } catch (error) {
    res.status(500).json({ error: error.message }); // provider retries -> claim/process split matters
  }
}
```

Use `event.id` as the correlationId in every handler log line.

## Rules

1. **Client never writes payment state.** No Firestore writes to payment/booking-money fields from shared code; security rules should reject them.
2. **Client reads money state** from Firestore docs written by orchestrators and webhook handlers (snapshot listeners give free realtime "payment confirmed" UI).
3. **Callable success != money moved.** The callable returns "intent created"; the webhook confirms. Design UI states around both (`pending` until webhook lands).
4. Publishable key can live in BuildKonfig or be returned by the prepare callable; the **secret key exists only in Secret Manager** (`defineSecret`).
5. All provider errors are mapped server-side to stable business codes; the client's `PaymentErrorMapper` turns them into copy (see `templates/error-handling.kt.md`).
