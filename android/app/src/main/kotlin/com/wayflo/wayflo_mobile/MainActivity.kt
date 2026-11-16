package com.wayflo.wayflo_mobile

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.graphics.drawable.Icon
import android.graphics.BitmapFactory
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import java.net.URL
import javax.net.ssl.HttpsURLConnection
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pushChannel: MethodChannel? = null
    private var pendingPushOpen: String? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val data = intent.getStringExtra("wayflo_notification_data") ?: return
        pendingPushOpen = data
        pushChannel?.invokeMethod("opened", data)
    }

    private val updatesChannel = "wayflo_updates"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val notifications = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notifications.createNotificationChannel(
                NotificationChannel(updatesChannel, "Thông báo WayFlo", NotificationManager.IMPORTANCE_HIGH)
            )
        }
        pendingPushOpen = intent?.getStringExtra("wayflo_notification_data")
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wayflo/push")
            .also { pushChannel = it }
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "show" -> {
                        val title = call.argument<String>("title").orEmpty()
                        val body = call.argument<String>("body").orEmpty()
                        val tag = call.argument<String>("tag")
                        val data = call.argument<String>("data")
                        val logoUrl = call.argument<String>("logoUrl")
                        Thread {
                            val logo = loadNotificationLogo(logoUrl)
                            runOnUiThread { showNotification(notifications, title, body, tag, data, logo) }
                        }.start()
                        result.success(null)
                    }
                    "consumeOpen" -> {
                        result.success(pendingPushOpen)
                        pendingPushOpen = null
                    }
                    "clear" -> {
                        notifications.cancelAll()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wayflo/place_share")
            .setMethodCallHandler { call, result ->
                if (call.method != "shareText") {
                    result.notImplemented()
                } else {
                    val text = call.argument<String>("text")
                    if (text.isNullOrBlank()) {
                        result.error("INVALID_TEXT", "Missing place information", null)
                    } else {
                        try {
                            val intent = Intent(Intent.ACTION_SEND).apply {
                                type = "text/plain"
                                putExtra(Intent.EXTRA_TEXT, text)
                                putExtra(Intent.EXTRA_SUBJECT, call.argument<String>("title"))
                            }
                            startActivity(Intent.createChooser(intent, null))
                            result.success(null)
                        } catch (error: Exception) {
                            result.error("SHARE_FAILED", "Unable to open share sheet", null)
                        }
                    }
                }
            }
    }

    private fun notificationSmallIcon(): Icon {
        val source = BitmapFactory.decodeResource(resources, R.drawable.wayflo_notification_logo)
        val mask = Bitmap.createBitmap(source.width, source.height, Bitmap.Config.ARGB_8888)
        val pixels = IntArray(source.width * source.height)
        source.getPixels(pixels, 0, source.width, 0, 0, source.width, source.height)
        for (index in pixels.indices) {
            val pixel = pixels[index]
            val red = (pixel shr 16) and 255
            val green = (pixel shr 8) and 255
            val blue = pixel and 255
            val alpha = if (red >= 245 && green >= 245 && blue >= 245) 0 else (pixel ushr 24)
            pixels[index] = (alpha shl 24) or 0x00FFFFFF
        }
        mask.setPixels(pixels, 0, source.width, 0, 0, source.width, source.height)
        source.recycle()
        return Icon.createWithBitmap(mask)
    }

    private fun loadNotificationLogo(value: String?): Bitmap? {
        if (value.isNullOrBlank()) return null
        return try {
            val url = URL(value)
            if (url.protocol != "https") return null
            val connection = url.openConnection() as HttpsURLConnection
            try {
                connection.connectTimeout = 3000
                connection.readTimeout = 3000
                val bytes = connection.inputStream.use { input ->
                    val output = java.io.ByteArrayOutputStream()
                    val buffer = ByteArray(8192)
                    var total = 0
                    while (true) {
                        val read = input.read(buffer)
                        if (read < 0) break
                        total += read
                        if (total > 2 * 1024 * 1024) return null
                        output.write(buffer, 0, read)
                    }
                    output.toByteArray()
                }
                if (bytes.size > 2 * 1024 * 1024) return null
                val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
                val options = BitmapFactory.Options().apply {
                    var sample = 1
                    while (bounds.outWidth / sample > 384 || bounds.outHeight / sample > 384) sample *= 2
                    inSampleSize = sample
                }
                val source = BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options) ?: return null
                val result = Bitmap.createBitmap(192, 192, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(result)
                val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
                canvas.drawCircle(96f, 96f, 96f, paint)
                paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
                val scale = 192f / minOf(source.width, source.height)
                val width = source.width * scale
                val height = source.height * scale
                canvas.drawBitmap(source, null, RectF((192 - width) / 2, (192 - height) / 2, (192 + width) / 2, (192 + height) / 2), paint)
                source.recycle()
                result
            } finally {
                connection.disconnect()
            }
        } catch (_: Exception) {
            null
        }
    }

    @Suppress("DEPRECATION")
    private fun showNotification(manager: NotificationManager, title: String, body: String, tag: String?, data: String?, logo: Bitmap?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) return

        val intent = Intent(this, MainActivity::class.java).apply {
            putExtra("wayflo_notification_data", data)
            addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        val openApp = PendingIntent.getActivity(this, (tag ?: data.orEmpty()).hashCode(), intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, updatesChannel)
        } else {
            Notification.Builder(this).setPriority(Notification.PRIORITY_HIGH)
        }
        val notification = builder
            .setSmallIcon(notificationSmallIcon())
            .setLargeIcon(logo)
            .setColor(0xFF007AFF.toInt())
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setContentIntent(openApp)
            .setAutoCancel(true)
            .build()
        manager.notify(tag, if (tag == null) System.nanoTime().toInt() else 0, notification)
    }
}
