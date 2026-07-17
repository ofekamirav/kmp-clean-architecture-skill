# SessionManager Template

**Location:**
- Interface: `shared/src/commonMain/kotlin/<pkg>/data/session/SessionManager.kt`
- Android impl: `shared/src/androidMain/kotlin/<pkg>/data/session/SessionManager.kt` (`PlatformSessionManager`, Jetpack DataStore)
- iOS impl: `shared/src/iosMain/kotlin/<pkg>/data/session/SessionManager.kt` (`PlatformSessionManager`, NSUserDefaults)

Common **interface** + a per-source-set class with the **same name** (`PlatformSessionManager`), bound in each platform's Koin module — no `expect/actual` needed because only the DI module references the concrete class.

## Interface (commonMain)

```kotlin
package org.example.app.data.session

import kotlinx.coroutines.flow.Flow

/** Session/user state: uid, preferences, onboarding hints. FakeSessionManager for tests. */
interface SessionManager {
    suspend fun clearUserData()          // wipe ALL keys on logout

    suspend fun getUid(): String?
    suspend fun setUid(uid: String)
    fun observeUid(): Flow<String?>      // drives MainViewModel auth routing

    suspend fun getUnitsPreference(): String?
    suspend fun setUnitsPreference(units: String)
    fun getUnitsPreferenceFlow(): Flow<String>

    /** Persist mid-flow onboarding progress (JSON snapshot). Cleared on submit success. */
    suspend fun saveOnboardingProgress(payload: String)
    suspend fun getOnboardingProgress(): String?
    suspend fun clearOnboardingProgress()

    /** Local hint that onboarding finished on this device — an optimization hint only;
     *  the remote profile stays the source of truth. Cleared via clearUserData(). */
    suspend fun getOnboardingCompleted(): Boolean
    suspend fun setOnboardingCompleted(value: Boolean)
}
```

## Android impl (Jetpack DataStore)

```kotlin
package org.example.app.data.session

private val Context.dataStore: DataStore<Preferences> by preferencesDataStore(name = "<app>_prefs")

class PlatformSessionManager(context: Any?) : SessionManager {
    private val context = context as Context
    private val uidKey = stringPreferencesKey("uid")
    private val unitsKey = stringPreferencesKey("units_preference")
    private val onboardingProgressKey = stringPreferencesKey("onboarding_progress")
    private val onboardingCompletedKey = booleanPreferencesKey("onboarding_completed")

    override suspend fun clearUserData() {
        context.dataStore.edit { prefs ->
            prefs.remove(uidKey); prefs.remove(unitsKey)
            prefs.remove(onboardingProgressKey); prefs.remove(onboardingCompletedKey)
        }
    }

    override suspend fun getUid(): String? = context.dataStore.data.first()[uidKey]
    override suspend fun setUid(uid: String) { context.dataStore.edit { it[uidKey] = uid } }
    override fun observeUid(): Flow<String?> =
        context.dataStore.data.map { it[uidKey] }     // DataStore is natively observable

    override suspend fun getUnitsPreference(): String? = context.dataStore.data.first()[unitsKey]
    override suspend fun setUnitsPreference(units: String) { context.dataStore.edit { it[unitsKey] = units } }
    override fun getUnitsPreferenceFlow(): Flow<String> =
        context.dataStore.data.map { it[unitsKey] ?: "metric" }

    override suspend fun saveOnboardingProgress(payload: String) { context.dataStore.edit { it[onboardingProgressKey] = payload } }
    override suspend fun getOnboardingProgress(): String? = context.dataStore.data.first()[onboardingProgressKey]
    override suspend fun clearOnboardingProgress() { context.dataStore.edit { it.remove(onboardingProgressKey) } }

    override suspend fun getOnboardingCompleted(): Boolean =
        context.dataStore.data.first()[onboardingCompletedKey] ?: false
    override suspend fun setOnboardingCompleted(value: Boolean) { context.dataStore.edit { it[onboardingCompletedKey] = value } }
}
```

## iOS impl (NSUserDefaults + backing StateFlow)

NSUserDefaults is not observable from Kotlin, so mirror mutable keys into a `MutableStateFlow` seeded from the stored value.

```kotlin
package org.example.app.data.session

import platform.Foundation.NSUserDefaults

class PlatformSessionManager(context: Any?) : SessionManager {
    private val defaults = NSUserDefaults.standardUserDefaults

    private val uidKey = "uid"
    private val unitsKey = "units"
    private val onboardingProgressKey = "onboarding_progress"
    private val onboardingCompletedKey = "onboarding_completed"

    // Backing flows: every write MUST go through setUid/setUnitsPreference so the flow stays in sync.
    private val _uidFlow = MutableStateFlow<String?>(defaults.stringForKey(uidKey))
    private val _unitsFlow = MutableStateFlow(defaults.stringForKey(unitsKey) ?: "metric")

    override fun observeUid(): Flow<String?> = _uidFlow.asStateFlow()
    override suspend fun getUid(): String? = _uidFlow.value
    override suspend fun setUid(uid: String) {
        defaults.setObject(uid, forKey = uidKey)
        _uidFlow.value = uid
    }

    override suspend fun clearUserData() {
        defaults.removeObjectForKey(uidKey); defaults.removeObjectForKey(unitsKey)
        defaults.removeObjectForKey(onboardingProgressKey); defaults.removeObjectForKey(onboardingCompletedKey)
        _uidFlow.value = null                 // triggers MainViewModel logout routing
    }

    override suspend fun getUnitsPreference(): String? = defaults.stringForKey(unitsKey) ?: "metric"
    override suspend fun setUnitsPreference(units: String) {
        defaults.setObject(units, forKey = unitsKey)
        _unitsFlow.value = units
    }
    override fun getUnitsPreferenceFlow(): Flow<String> = _unitsFlow.asStateFlow()

    override suspend fun saveOnboardingProgress(payload: String) { defaults.setObject(payload, forKey = onboardingProgressKey) }
    override suspend fun getOnboardingProgress(): String? = defaults.stringForKey(onboardingProgressKey)
    override suspend fun clearOnboardingProgress() { defaults.removeObjectForKey(onboardingProgressKey) }

    override suspend fun getOnboardingCompleted(): Boolean = defaults.boolForKey(onboardingCompletedKey)
    override suspend fun setOnboardingCompleted(value: Boolean) { defaults.setBool(value, forKey = onboardingCompletedKey) }
}
```

## Koin binding (per-platform module)

```kotlin
// androidMain
single<SessionManager> { PlatformSessionManager(androidContext()) }
// iosMain
single<SessionManager> { PlatformSessionManager(null) }
```

## Security note

Plain DataStore / NSUserDefaults are **unencrypted** and fine ONLY for non-secrets: uid, display preferences, onboarding hints, last location. They must **never** hold:

- auth tokens / refresh tokens
- API keys or client secrets
- anything that grants access on its own

Store those in the **iOS Keychain** (`kSecClass` items, or a KMP wrapper library) and on Android in **EncryptedSharedPreferences** or a **Keystore-backed encrypted DataStore**. If you use Firebase Auth (gitlive), the SDK already persists tokens in platform-secure storage — persist only the uid yourself and treat it as a routing hint, not a credential.

## Notes

- **Transient per-session caches** (e.g. one-time display codes keyed by id) can live as in-memory `mutableMapOf` inside the impl — they die with the process, which is the desired lifetime.
- **`clearUserData()` must remove every key** it ever writes, and on iOS also reset the backing flows — forgetting a key leaks state into the next account on the same device.
- On iOS, `getUid()` reads the flow, not `defaults`, so reads and observers can never disagree.
- `observeUid()` is the single source of auth routing — login flows call `setUid(...)`, logout calls `clearUserData()`, and `MainViewModel` reacts (see `templates/main-viewmodel.kt.md`).
