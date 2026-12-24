package com.example.applauncher

import android.content.ContentProvider
import android.content.ContentValues
import android.content.UriMatcher
import android.database.Cursor
import android.database.MatrixCursor
import android.database.sqlite.SQLiteDatabase
import android.net.Uri
import android.content.Context

/** Read-only, user-controlled bridge for the on-device AppLauncher category catalog. */
class CategoryBridgeProvider : ContentProvider() {
    companion object {
        const val AUTHORITY = "com.altlimit.applauncher.categorybridge"
        const val ACCESS_PREFS = "category_bridge_access"
        const val ACCESS_ENABLED = "allow_external_category_read"
        private const val PATH_CATEGORIES = 1
        private const val PATH_APPS = 2
        private val matcher = UriMatcher(UriMatcher.NO_MATCH).apply {
            addURI(AUTHORITY, "categories", PATH_CATEGORIES)
            addURI(AUTHORITY, "apps/*", PATH_APPS)
        }
        private val categoryColumns = arrayOf("_id", "name", "key", "type", "app_count", "pinned")
        private val appColumns = arrayOf("package", "name")
    }

    override fun onCreate(): Boolean = true

    private fun enforceExternalAccessEnabled() {
        val ctx = context ?: throw IllegalStateException("Provider is detached")
        val enabled = ctx.getSharedPreferences(ACCESS_PREFS, Context.MODE_PRIVATE)
            .getBoolean(ACCESS_ENABLED, false)
        if (!enabled) {
            throw SecurityException("External category access is disabled in AppLauncher+")
        }
    }

    private fun openCatalog(): SQLiteDatabase? {
        val ctx = context ?: return null
        val file = ctx.getDatabasePath("apps.db")
        if (!file.exists()) return null
        return try { SQLiteDatabase.openDatabase(file.path, null, SQLiteDatabase.OPEN_READONLY) }
        catch (_: Exception) { null }
    }

    override fun query(uri: Uri, projection: Array<out String>?, selection: String?, selectionArgs: Array<out String>?, sortOrder: String?): Cursor {
        enforceExternalAccessEnabled()
        val db = openCatalog() ?: return MatrixCursor(if (matcher.match(uri) == PATH_APPS) appColumns else categoryColumns)
        try {
            return when (matcher.match(uri)) {
                PATH_CATEGORIES -> queryCategories(db)
                PATH_APPS -> queryApps(db, uri.lastPathSegment ?: "")
                else -> throw IllegalArgumentException("Unknown category bridge URI: $uri")
            }
        } finally { db.close() }
    }

    private fun queryCategories(db: SQLiteDatabase): Cursor {
        val out = MatrixCursor(categoryColumns)
        val rows = db.rawQuery("SELECT _id,name,key,info,type,pinned,hidden FROM category ORDER BY pinned DESC,name COLLATE NOCASE", null)
        rows.use {
            while (it.moveToNext()) {
                val id = it.getLong(0)
                val name = it.getString(1) ?: ""
                val key = it.getString(2) ?: ""
                val info = it.getString(3) ?: ""
                val type = it.getInt(4)
                val pinned = it.getInt(5)
                val hidden = it.getInt(6) != 0
                if (hidden || key == "--Recent--" || key == "--Frequent--") continue
                val count = countApps(db, id, key, info, type)
                if (count > 0 || type == 2) {
                    out.addRow(arrayOf(id, name, key, type, count, pinned))
                }
            }
        }
        return out
    }

    private fun queryApps(db: SQLiteDatabase, rawId: String): Cursor {
        val id = rawId.toLongOrNull() ?: return MatrixCursor(appColumns)
        val category = db.rawQuery("SELECT _id,key,info,type FROM category WHERE _id=? AND hidden=0", arrayOf(id.toString()))
        if (!category.moveToFirst()) { category.close(); return MatrixCursor(appColumns) }
        val key = category.getString(1) ?: ""
        val info = category.getString(2) ?: ""
        val type = category.getInt(3)
        category.close()
        if (key == "--Recent--" || key == "--Frequent--") return MatrixCursor(appColumns)
        val (where, args) = appFilter(id, key, info, type)
        val source = db.rawQuery("SELECT package,name FROM app WHERE hidden=0 AND ($where) ORDER BY name COLLATE NOCASE", args)
        val out = MatrixCursor(appColumns)
        source.use {
            while (it.moveToNext()) {
                out.addRow(arrayOf(it.getString(0), it.getString(1)))
            }
        }
        return out
    }

    private fun countApps(db: SQLiteDatabase, id: Long, key: String, info: String, type: Int): Int {
        val (where, args) = appFilter(id, key, info, type)
        val cursor = db.rawQuery("SELECT COUNT(*) FROM app WHERE hidden=0 AND ($where)", args)
        return cursor.use { if (it.moveToFirst()) it.getInt(0) else 0 }
    }

    private fun appFilter(id: Long, key: String, info: String, type: Int): Pair<String, Array<String>> {
        if (type == 1) {
            if (key == "--Games--") {
                return "category_id IN (SELECT _id FROM category WHERE UPPER(key) LIKE '%GAME%')" to emptyArray()
            }
            val keys = if (info.isBlank()) emptyList() else info.split(',').map { it.trim() }.filter { it.isNotEmpty() }
            if (keys.isNotEmpty()) return "category_id IN (SELECT _id FROM category WHERE key IN (${keys.joinToString(",") { "?" }}))" to keys.toTypedArray()
        }
        if (type == 2) {
            val fragments = if (info.isBlank()) emptyList() else info.split(',').map { it.trim() }.filter { it.isNotEmpty() }
            if (fragments.isNotEmpty()) return fragments.joinToString(" OR ") { "package LIKE ?" } to fragments.map { "%$it%" }.toTypedArray()
        }
        return "category_id = ?" to arrayOf(id.toString())
    }

    override fun getType(uri: Uri): String? = when (matcher.match(uri)) {
        PATH_CATEGORIES -> "vnd.android.cursor.dir/vnd.$AUTHORITY.category"
        PATH_APPS -> "vnd.android.cursor.dir/vnd.$AUTHORITY.app"
        else -> null
    }

    override fun insert(uri: Uri, values: ContentValues?): Uri? = throw UnsupportedOperationException("Read-only bridge")
    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int = throw UnsupportedOperationException("Read-only bridge")
    override fun update(uri: Uri, values: ContentValues?, selection: String?, selectionArgs: Array<out String>?): Int = throw UnsupportedOperationException("Read-only bridge")
}
