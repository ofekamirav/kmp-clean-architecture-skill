# Repository — Remote-Only

No local persistence. Every method hits remote directly.

**RemoteDataSource contract (unified — see `templates/remote-datasource.kt.md`):** `observe(uid): Flow<List<<Entity>>>` (domain models); suspend CRUD returns `Result<T, Error>` with errors already parsed + mapped inside the data source.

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

    override suspend fun getById(id: String) = remote.getById(id)
    override suspend fun create(entity: <Entity>) = remote.create(entity.toDto())
    override suspend fun update(entity: <Entity>) = remote.update(entity.toDto(), entity.id)
    override suspend fun delete(id: String) = remote.delete(id)
}
```

Skip DAO/SqlDelight scaffolding entirely. The suspend methods forward `Result` untouched — the error pipeline already ran in the remote data source.
