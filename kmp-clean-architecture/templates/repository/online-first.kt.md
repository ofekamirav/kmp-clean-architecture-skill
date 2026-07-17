# Repository — Online-First Strategy

Remote is source of truth. No sync state. When offline, calls fail and surface as `Result.Failure` whose message comes from the `ErrorParser` + `<Entity>ErrorMapper` pipeline (e.g. `UNAVAILABLE` → "Check your network connection and try again.").

**RemoteDataSource contract (unified — see `templates/remote-datasource.kt.md`):**
- `observe(uid): Flow<List<<Entity>>>` — domain models, parsing + snapshot-error swallowing inside the data source.
- Suspend CRUD returns `Result<T, Error>` — the data source catches → `ErrorParser.parse` → `<Entity>ErrorMapper` → `Result.Failure`. It never throws.

## Interface

```kotlin
interface <Entity>Repository {
    fun observeAll(): Flow<Result<List<<Entity>>, Error>>
    suspend fun getById(id: String): Result<<Entity>, Error>
    suspend fun create(entity: <Entity>): Result<<Entity>, Error>
    suspend fun update(entity: <Entity>): Result<<Entity>, Error>
    suspend fun delete(id: String): Result<Boolean, Error>
}
```

## Impl

```kotlin
class <Entity>RepositoryImpl(
    private val remote: <Entity>RemoteDataSource,
    private val sessionManager: SessionManager,
) : <Entity>Repository {

    override fun observeAll(): Flow<Result<List<<Entity>>, Error>> =
        sessionManager.observeUid().flatMapLatest { uid ->
            if (uid == null) flowOf(Result.Failure(<Entity>Error(message = "Not signed in")))
            else remote.observe(uid)
                .map<List<<Entity>>, Result<List<<Entity>>, Error>> { Result.Success(it) }
                .catch { emit(Result.Failure(<entity>Error(ErrorParser.parse(it), <Entity>Operation.FETCH))) }
        }

    // Remote already returns Result with parsed + mapped errors — just forward.
    override suspend fun getById(id: String) = remote.getById(id)
    override suspend fun create(entity: <Entity>) = remote.create(entity.toDto())
    override suspend fun update(entity: <Entity>) = remote.update(entity.toDto(), entity.id)
    override suspend fun delete(id: String) = remote.delete(id)
}
```

## Notes

- No DAO. No sync state. Skip SqlDelight scaffolding for this feature.
- No raw `Throwable.message` anywhere — the only `catch` (on the observe flow) routes through `ErrorParser` + `<Entity>ErrorMapper` via the `<entity>Error(parsed, op)` factory from `templates/error-handling.kt.md`.
- "Not signed in" is an authored user-facing message, not an exception leak.
