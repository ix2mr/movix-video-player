package com.movix.movix_player

import android.Manifest
import android.app.PictureInPictureParams
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.media.AudioManager
import android.media.MediaMetadataRetriever
import android.media.ThumbnailUtils
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import android.util.Rational
import android.util.Size
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.security.MessageDigest
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val NATIVE_CHANNEL = "com.movix.player/native"
        private const val HEADSET_CHANNEL = "com.movix.player/headset"
        private const val PERMISSION_REQ_CODE = 9042
    }

    private val executor = Executors.newFixedThreadPool(3)
    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var headsetSink: EventChannel.EventSink? = null
    private var noisyReceiverRegistered = false

    private val becomingNoisyReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == AudioManager.ACTION_AUDIO_BECOMING_NOISY) {
                mainHandler.post { headsetSink?.success("disconnected") }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NATIVE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasStoragePermission" -> {
                        result.success(hasVideoPermission())
                    }
                    "requestStoragePermission" -> {
                        if (hasVideoPermission()) {
                            result.success(true)
                        } else {
                            pendingPermissionResult = result
                            val perm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                Manifest.permission.READ_MEDIA_VIDEO
                            } else {
                                Manifest.permission.READ_EXTERNAL_STORAGE
                            }
                            ActivityCompat.requestPermissions(this, arrayOf(perm), PERMISSION_REQ_CODE)
                        }
                    }
                    "scanVideos" -> {
                        executor.execute {
                            val videos = queryLocalVideos()
                            mainHandler.post { result.success(videos) }
                        }
                    }
                    "getThumbnail" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrEmpty()) {
                            result.success(null)
                        } else {
                            executor.execute {
                                val thumb = extractOrGetCachedThumbnail(path)
                                mainHandler.post { result.success(thumb) }
                            }
                        }
                    }
                    "enterPip" -> {
                        result.success(enterPipMode())
                    }
                    "getVolume" -> {
                        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        val current = am.getStreamVolume(AudioManager.STREAM_MUSIC)
                        val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC).coerceAtLeast(1)
                        result.success(current.toDouble() / max.toDouble())
                    }
                    "setVolume" -> {
                        val vol = (call.argument<Double>("volume") ?: 0.5).coerceIn(0.0, 1.0)
                        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC).coerceAtLeast(1)
                        val target = (vol * max).toInt().coerceIn(0, max)
                        am.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
                        result.success(null)
                    }
                    "getBrightness" -> {
                        val current = window.attributes.screenBrightness
                        if (current >= 0f) {
                            result.success(current.toDouble())
                        } else {
                            val sys = try {
                                Settings.System.getInt(contentResolver, Settings.System.SCREEN_BRIGHTNESS) / 255.0
                            } catch (_: Exception) {
                                0.5
                            }
                            result.success(sys.coerceIn(0.05, 1.0))
                        }
                    }
                    "setBrightness" -> {
                        val b = (call.argument<Double>("brightness") ?: 0.5).toFloat().coerceIn(0.01f, 1.0f)
                        val lp = window.attributes
                        lp.screenBrightness = b
                        window.attributes = lp
                        result.success(null)
                    }
                    "resetBrightness" -> {
                        val lp = window.attributes
                        lp.screenBrightness = WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                        window.attributes = lp
                        result.success(null)
                    }
                    "openCastSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_CAST_SETTINGS).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, HEADSET_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    headsetSink = events
                    if (!noisyReceiverRegistered) {
                        registerReceiver(
                            becomingNoisyReceiver,
                            IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY)
                        )
                        noisyReceiverRegistered = true
                    }
                }

                override fun onCancel(arguments: Any?) {
                    headsetSink = null
                    if (noisyReceiverRegistered) {
                        try {
                            unregisterReceiver(becomingNoisyReceiver)
                        } catch (_: Exception) {}
                        noisyReceiverRegistered = false
                    }
                }
            })
    }

    override fun onDestroy() {
        if (noisyReceiverRegistered) {
            try {
                unregisterReceiver(becomingNoisyReceiver)
            } catch (_: Exception) {}
            noisyReceiverRegistered = false
        }
        executor.shutdown()
        super.onDestroy()
    }

    private fun hasVideoPermission(): Boolean {
        val perm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Manifest.permission.READ_MEDIA_VIDEO
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }
        return ContextCompat.checkSelfPermission(this, perm) == PackageManager.PERMISSION_GRANTED
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == PERMISSION_REQ_CODE) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun enterPipMode(): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val params = PictureInPictureParams.Builder()
                    .setAspectRatio(Rational(16, 9))
                    .build()
                enterPictureInPictureMode(params)
            } else {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun queryLocalVideos(): List<Map<String, Any?>> {
        val results = mutableListOf<Map<String, Any?>>()
        if (!hasVideoPermission()) return results

        val projection = arrayOf(
            MediaStore.Video.Media._ID,
            MediaStore.Video.Media.DATA,
            MediaStore.Video.Media.DISPLAY_NAME,
            MediaStore.Video.Media.TITLE,
            MediaStore.Video.Media.DURATION,
            MediaStore.Video.Media.SIZE,
            MediaStore.Video.Media.WIDTH,
            MediaStore.Video.Media.HEIGHT,
            MediaStore.Video.Media.MIME_TYPE,
            MediaStore.Video.Media.DATE_ADDED,
            MediaStore.Video.Media.BUCKET_DISPLAY_NAME
        )

        val sortOrder = "${MediaStore.Video.Media.DATE_ADDED} DESC"
        try {
            contentResolver.query(
                MediaStore.Video.Media.EXTERNAL_CONTENT_URI,
                projection,
                null,
                null,
                sortOrder
            )?.use { cursor ->
                val idCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media._ID)
                val dataCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DATA)
                val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DISPLAY_NAME)
                val titleCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.TITLE)
                val durCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DURATION)
                val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.SIZE)
                val widthCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.WIDTH)
                val heightCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.HEIGHT)
                val mimeCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.MIME_TYPE)
                val dateCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DATE_ADDED)
                val bucketCol = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.BUCKET_DISPLAY_NAME)

                while (cursor.moveToNext()) {
                    val path = cursor.getString(dataCol) ?: continue
                    val file = File(path)
                    if (!file.exists()) continue

                    val displayName = cursor.getString(nameCol) ?: file.name
                    val title = cursor.getString(titleCol)?.takeIf { it.isNotBlank() }
                        ?: displayName.substringBeforeLast('.')
                    val folderPath = file.parent ?: ""
                    val folderName = cursor.getString(bucketCol)?.takeIf { it.isNotBlank() }
                        ?: File(folderPath).name.ifBlank { "Internal Storage" }

                    results.add(
                        mapOf(
                            "id" to cursor.getLong(idCol).toString(),
                            "path" to path,
                            "title" to title,
                            "folderName" to folderName,
                            "folderPath" to folderPath,
                            "duration" to cursor.getLong(durCol),
                            "size" to cursor.getLong(sizeCol),
                            "width" to cursor.getInt(widthCol),
                            "height" to cursor.getInt(heightCol),
                            "mimeType" to (cursor.getString(mimeCol) ?: "video/mp4"),
                            "dateAdded" to cursor.getLong(dateCol)
                        )
                    )
                }
            }
        } catch (_: Exception) {}
        return results
    }

    private fun extractOrGetCachedThumbnail(videoPath: String): String? {
        return try {
            val cacheDir = File(cacheDir, "movix_thumbs").apply { if (!exists()) mkdirs() }
            val hash = MessageDigest.getInstance("MD5")
                .digest(videoPath.toByteArray())
                .joinToString("") { "%02x".format(it) }
            val outFile = File(cacheDir, "$hash.jpg")
            if (outFile.exists() && outFile.length() > 0) {
                return outFile.absolutePath
            }

            val file = File(videoPath)
            if (!file.exists()) return null

            var bitmap: Bitmap? = null
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                try {
                    bitmap = ThumbnailUtils.createVideoThumbnail(file, Size(480, 270), null)
                } catch (_: Exception) {}
            }
            if (bitmap == null) {
                val retriever = MediaMetadataRetriever()
                try {
                    retriever.setDataSource(videoPath)
                    bitmap = retriever.getFrameAtTime(2_000_000L, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
                        ?: retriever.frameAtTime
                } catch (_: Exception) {
                } finally {
                    try { retriever.release() } catch (_: Exception) {}
                }
            }

            if (bitmap != null) {
                FileOutputStream(outFile).use { fos ->
                    bitmap.compress(Bitmap.CompressFormat.JPEG, 82, fos)
                }
                bitmap.recycle()
                outFile.absolutePath
            } else {
                null
            }
        } catch (_: Exception) {
            null
        }
    }
}
