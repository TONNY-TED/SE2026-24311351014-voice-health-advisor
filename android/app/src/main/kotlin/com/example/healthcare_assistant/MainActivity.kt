package com.example.healthcare_assistant

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Hosts the Flutter app and exposes one small native bridge:
 * "voicehealth/pdf" -> openPdf(path), used by the Guidelines feature to hand
 * the copied PDF to another installed viewer app via a FileProvider content URI.
 */
class MainActivity : FlutterActivity() {
    private companion object {
        const val PDF_CHANNEL = "voicehealth/pdf"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PDF_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openPdf" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.success("failed")
                        } else {
                            result.success(openPdf(path))
                        }
                    }
                    "getCacheDir" -> result.success(cacheDir.absolutePath)
                    else -> result.notImplemented()
                }
            }
    }

    /** Returns "opened", "noApp" or "failed". */
    private fun openPdf(path: String): String {
        return try {
            val file = File(path)
            if (!file.exists()) return "failed"

            val uri: Uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                file,
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/pdf")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            "opened"
        } catch (_: ActivityNotFoundException) {
            "noApp"
        } catch (_: Exception) {
            "failed"
        }
    }
}
