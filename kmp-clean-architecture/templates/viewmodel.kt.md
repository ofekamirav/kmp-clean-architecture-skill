# ViewModel + State + Event + UseCases Bundle

**Location:** `shared/src/commonMain/kotlin/<pkg>/features/<feat>/`

Files:
- `<Feature>State.kt`
- `<Feature>Event.kt`
- `<Feature>UseCases.kt`
- `<Feature>ViewModel.kt`

## BaseViewModel (one-time setup, shared module)

**`shared/src/commonMain/kotlin/<pkg>/features/BaseViewModel.kt`**
```kotlin
expect open class BaseViewModel() : KoinComponent {
    val scope: CoroutineScope
    fun clear()
}
```

**`shared/src/androidMain/.../BaseViewModel.android.kt`**
```kotlin
actual open class BaseViewModel : ViewModel(), KoinComponent {
    actual val scope: CoroutineScope = viewModelScope

    // No-op: the Android lifecycle cancels viewModelScope via onCleared().
    actual fun clear() {}
}
```

**`shared/src/iosMain/.../BaseViewModel.ios.kt`**
```kotlin
actual open class BaseViewModel : KoinComponent {
    // SupervisorJob so one failing child coroutine doesn't cancel the whole
    // ViewModel scope (matches Android's viewModelScope semantics).
    actual val scope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.Main)

    // Swift MUST call clear() when the hosting ObservableObject deinits,
    // otherwise the scope (and its Firestore listeners) leaks.
    actual fun clear() { scope.cancel() }
}
```

## State

```kotlin
sealed class <Feature>State {
    data object Loading : <Feature>State()
    data class Loaded(val items: List<<Entity>>) : <Feature>State()
    data class Error(val message: String) : <Feature>State()
}
```

## Event

```kotlin
sealed interface <Feature>Event {
    data object Refresh : <Feature>Event
    data class ItemClicked(val id: String) : <Feature>Event
    data class Create(val input: <Entity>Input) : <Feature>Event
    data class Delete(val id: String) : <Feature>Event
}
```

## UseCases Bundle

```kotlin
data class <Feature>UseCases(
    val observe: Observe<Entities>UseCase,
    val create: Create<Entity>UseCase,
    val delete: Delete<Entity>UseCase,
)
```

## ViewModel

```kotlin
class <Feature>ViewModel(
    private val useCases: <Feature>UseCases,
) : BaseViewModel() {

    private val _uiState = MutableStateFlow<<Feature>State>(<Feature>State.Loading)
    val uiState: StateFlow<<Feature>State> = _uiState.asStateFlow()

    private val _events = Channel<String>(Channel.BUFFERED)
    val events = _events.receiveAsFlow()

    init { observe() }

    private fun observe() {
        scope.launch {
            useCases.observe()
                .catch { _uiState.value = <Feature>State.Error(it.message ?: "Unknown") }
                .collect { result ->
                    _uiState.value = when (result) {
                        is Result.Success -> <Feature>State.Loaded(result.data ?: emptyList())
                        is Result.Failure -> <Feature>State.Error(result.error?.message ?: "Unknown")
                    }
                }
        }
    }

    fun onEvent(event: <Feature>Event) {
        when (event) {
            <Feature>Event.Refresh -> observe()
            is <Feature>Event.Create -> create(event.input)
            is <Feature>Event.Delete -> delete(event.id)
            is <Feature>Event.ItemClicked -> {}
        }
    }

    private fun create(input: <Entity>Input) = scope.launch {
        when (val r = useCases.create(input)) {
            is Result.Success -> _events.send("Created")
            is Result.Failure -> _events.send(r.error?.message ?: "Error")
        }
    }

    private fun delete(id: String) = scope.launch {
        when (val r = useCases.delete(id)) {
            is Result.Success -> _events.send("Deleted")
            is Result.Failure -> _events.send(r.error?.message ?: "Error")
        }
    }
}
```