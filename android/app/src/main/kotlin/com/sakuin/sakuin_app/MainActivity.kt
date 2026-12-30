package com.sakuin.sakuin_app

import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val MODEL_DOWNLOAD_CHANNEL = "com.sakuin.app/model_downloader"
        private const val APP_UPDATER_CHANNEL = "com.sakuin.app/app_updater"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MODEL_DOWNLOAD_CHANNEL)
            .setMethodCallHandler { call, result ->
                val dm = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
                when (call.method) {
                    "startBackgroundDownload" -> {
                        val url = call.argument<String>("url")
                        val fileName = call.argument<String>("fileName")
                        val title = call.argument<String>("title") ?: "Sakuin AI Model"
                        if (url.isNullOrBlank() || fileName.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "url and fileName are required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val targetDir = File(
                                getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS),
                                "models"
                            )
                            if (!targetDir.exists()) targetDir.mkdirs()
                            val existing = File(targetDir, fileName)
                            if (existing.exists()) existing.delete()

                            val request = DownloadManager.Request(Uri.parse(url))
                                .setTitle(title)
                                .setDescription("Downloading on-device AI model...")
                                .setNotificationVisibility(
                                    DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED
                                )
                                .setAllowedOverMetered(true)
                                .setAllowedOverRoaming(true)
                                .setDestinationInExternalFilesDir(
                                    this,
                                    Environment.DIRECTORY_DOWNLOADS,
                                    "models/$fileName"
                                )
                            val id = dm.enqueue(request)
                            result.success(id)
                        } catch (e: Exception) {
                            result.error("ENQUEUE_FAILED", e.message, null)
                        }
                    }

                    "queryDownload" -> {
                        val id = call.argument<Number>("downloadId")?.toLong()
                        val fileName = call.argument<String>("fileName")
                        if (id == null) {
                            result.error("INVALID_ARGS", "downloadId is required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val query = DownloadManager.Query().setFilterById(id)
                            dm.query(query).use { cursor ->
                                if (cursor != null && cursor.moveToFirst()) {
                                    val statusIdx = cursor.getColumnIndex(DownloadManager.COLUMN_STATUS)
                                    val dlIdx = cursor.getColumnIndex(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR)
                                    val totalIdx = cursor.getColumnIndex(DownloadManager.COLUMN_TOTAL_SIZE_BYTES)
                                    val uriIdx = cursor.getColumnIndex(DownloadManager.COLUMN_LOCAL_URI)
                                    val reasonIdx = cursor.getColumnIndex(DownloadManager.COLUMN_REASON)

                                    val statusCode = if (statusIdx >= 0) cursor.getInt(statusIdx) else -1
                                    val status = when (statusCode) {
                                        DownloadManager.STATUS_PENDING -> "pending"
                                        DownloadManager.STATUS_RUNNING -> "running"
                                        DownloadManager.STATUS_PAUSED -> "paused"
                                        DownloadManager.STATUS_SUCCESSFUL -> "successful"
                                        DownloadManager.STATUS_FAILED -> "failed"
                                        else -> "unknown"
                                    }
                                    val localUri = if (uriIdx >= 0) cursor.getString(uriIdx) else null
                                    val localPath = when {
                                        !localUri.isNullOrBlank() && localUri.startsWith("file://") ->
                                            Uri.parse(localUri).path
                                        !fileName.isNullOrBlank() ->
                                            File(
                                                getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS),
                                                "models/$fileName"
                                            ).absolutePath
                                        else -> null
                                    }

                                    result.success(
                                        mapOf(
                                            "status" to status,
                                            "downloadedBytes" to (if (dlIdx >= 0) cursor.getLong(dlIdx) else 0L),
                                            "totalBytes" to (if (totalIdx >= 0) cursor.getLong(totalIdx) else 0L),
                                            "localPath" to localPath,
                                            "reason" to (if (reasonIdx >= 0) cursor.getInt(reasonIdx) else 0)
                                        )
                                    )
                                } else {
                                    result.success(mapOf("status" to "missing"))
                                }
                            }
                        } catch (e: Exception) {
                            result.error("QUERY_FAILED", e.message, null)
                        }
                    }

                    "cancelDownload" -> {
                        val id = call.argument<Number>("downloadId")?.toLong()
                        if (id != null) {
                            dm.remove(id)
                        }
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, APP_UPDATER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSupportedAbis" -> {
                        result.success(Build.SUPPORTED_ABIS.toList())
                    }

                    "installApk" -> {
                        val filePath = call.argument<String>("filePath")
                        if (filePath.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "filePath is required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val file = File(filePath)
                            if (!file.exists()) {
                                result.error("NOT_FOUND", "APK file not found", null)
                                return@setMethodCallHandler
                            }
                            val apkUri = FileProvider.getUriForFile(
                                this,
                                "$packageName.fileprovider",
                                file
                            )
                            val intent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(apkUri, "application/vnd.android.package-archive")
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("INSTALL_FAILED", e.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
