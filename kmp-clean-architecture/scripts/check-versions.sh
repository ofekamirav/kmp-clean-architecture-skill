#!/usr/bin/env bash
set -e

echo "=== KMP Skill Version Freshness Check ==="
echo "Date: $(date -u +%Y-%m-%d)"
echo

mc() {
    local name="$1" group="$2" artifact="$3"
    local latest
    latest=$(curl -s "https://search.maven.org/solrsearch/select?q=g:${group}+AND+a:${artifact}&rows=1&wt=json" \
        | grep -oE '"latestVersion":"[^"]+"' | head -1 | cut -d'"' -f4)
    printf "%-32s %s\n" "$name:" "${latest:-UNKNOWN}"
}

echo "--- Core ---"
mc "Kotlin"                    "org.jetbrains.kotlin" "kotlin-stdlib"
mc "Coroutines"                "org.jetbrains.kotlinx" "kotlinx-coroutines-core"
mc "Serialization"             "org.jetbrains.kotlinx" "kotlinx-serialization-json"
mc "Datetime"                  "org.jetbrains.kotlinx" "kotlinx-datetime"

echo "--- DI ---"
mc "Koin Core"                 "io.insert-koin" "koin-core"
mc "Koin Compose"              "io.insert-koin" "koin-compose"

echo "--- Networking ---"
mc "Ktor Client Core"          "io.ktor" "ktor-client-core"

echo "--- Persistence ---"
mc "SqlDelight Runtime"        "app.cash.sqldelight" "runtime"
mc "Room Runtime"              "androidx.room" "room-runtime"
mc "DataStore Preferences"     "androidx.datastore" "datastore-preferences"

echo "--- Firebase (gitlive) ---"
mc "Firebase Auth"             "dev.gitlive" "firebase-auth"
mc "Firebase Firestore"        "dev.gitlive" "firebase-firestore"

echo "--- Compose Multiplatform ---"
mc "CMP Runtime"               "org.jetbrains.compose.runtime" "runtime"

echo "--- iOS Interop ---"
mc "SKIE Annotations"          "co.touchlab.skie" "configuration-annotations"

echo "--- Build ---"
mc "AGP"                       "com.android.tools.build" "gradle"
mc "BuildKonfig"               "com.codingfeline.buildkonfig" "buildkonfig-gradle-plugin"

echo
echo "Compare against reference/tech-stack.md. Update skill on major-version changes."