package com.dotdesk.dot_desk

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.util.concurrent.Executors

/**
 * Native Android Home Screen Widget for DotDesk (도트책상).
 *
 * Reads the shared JSON payload written by Flutter's `home_widget` plugin and
 * renders razor-sharp 16x16 pixel art (up to 6 slots + emoji reactions) onto
 * the themed desk surface bitmap. When paired with cloud sync, also fetches
 * the latest shared room directly from Supabase in the background so partner
 * drops appear on the Home Screen even while the app is closed.
 */
class DotDeskWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = HomeWidgetPlugin.getData(context)
        val rawPayload = prefs.getString("dotdesk_widget_payload", null)

        renderAllWidgets(context, appWidgetManager, appWidgetIds, rawPayload)

        val isPaired = prefs.getBoolean("dotdesk_is_paired", false)
        val roomCode = prefs.getString("dotdesk_room_code", null)
        val supabaseUrl = prefs.getString("dotdesk_supabase_url", null)
        val supabaseKey = prefs.getString("dotdesk_supabase_key", null)
        val myName = prefs.getString("dotdesk_my_name", "나") ?: "나"
        val partnerName = prefs.getString("dotdesk_partner_name", "짝꿍") ?: "짝꿍"

        if (!isPaired || roomCode.isNullOrBlank() || supabaseUrl.isNullOrBlank() || supabaseKey.isNullOrBlank()) {
            return
        }

        val pendingResult = goAsync()
        val appContext = context.applicationContext
        val widgetIdsCopy = appWidgetIds.copyOf()

        bgExecutor.execute {
            try {
                val freshPayload = fetchFreshPayloadFromSupabase(
                    supabaseUrl = supabaseUrl,
                    supabaseKey = supabaseKey,
                    roomCode = roomCode,
                    myName = myName,
                    partnerName = partnerName
                )
                if (!freshPayload.isNullOrBlank() && freshPayload != rawPayload) {
                    prefs.edit().putString("dotdesk_widget_payload", freshPayload).apply()
                    renderAllWidgets(appContext, appWidgetManager, widgetIdsCopy, freshPayload)
                }
            } catch (_: Exception) {
                // Keep cached widget bitmap gracefully when offline or timed out
            } finally {
                pendingResult.finish()
            }
        }
    }

    private fun renderAllWidgets(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        rawPayload: String?
    ) {
        val bitmap = renderDeskBitmap(rawPayload)
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.dot_desk_widget)
            views.setImageViewBitmap(R.id.dotdesk_widget_canvas, bitmap)

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.dotdesk_widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun fetchFreshPayloadFromSupabase(
        supabaseUrl: String,
        supabaseKey: String,
        roomCode: String,
        myName: String,
        partnerName: String
    ): String? {
        val encodedRoom = URLEncoder.encode(roomCode, "UTF-8")
        val endpoint = "${supabaseUrl.trimEnd('/')}/rest/v1/desk_rooms?room_code=eq.$encodedRoom&select=state_json,updated_at&limit=1"
        val conn = (URL(endpoint).openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = 5000
            readTimeout = 5000
            setRequestProperty("apikey", supabaseKey)
            setRequestProperty("Authorization", "Bearer $supabaseKey")
            setRequestProperty("Accept", "application/json")
        }

        return try {
            if (conn.responseCode !in 200..299) return null
            val body = conn.inputStream.bufferedReader().use { it.readText() }
            val rows = JSONArray(body)
            if (rows.length() == 0) return null
            val row = rows.optJSONObject(0) ?: return null
            val stateJson = row.optJSONObject("state_json") ?: return null
            buildWidgetPayloadFromRoomState(
                stateJson = stateJson,
                roomCode = roomCode,
                myName = myName,
                partnerName = partnerName
            )
        } finally {
            conn.disconnect()
        }
    }

    private fun buildWidgetPayloadFromRoomState(
        stateJson: JSONObject,
        roomCode: String,
        myName: String,
        partnerName: String
    ): String {
        val themeId = stateJson.optString("themeId", "warmWood")
        val themeObj = buildThemeJson(themeId)
        val headlineNote = stateJson.optString("lastHeadlineNote", "도트 책상을 눌러 물건을 올려봐요!")
        val updatedAt = stateJson.optString("updatedAt", "")

        val slotsMap = stateJson.optJSONObject("slots")
        val slotsArray = JSONArray()
        if (slotsMap != null) {
            for (slotIdx in 0 until 6) {
                val item = slotsMap.optJSONObject(slotIdx.toString()) ?: continue
                val sprite = item.optJSONObject("sprite") ?: continue
                val rawPixels = sprite.optJSONArray("pixels") ?: JSONArray()
                val hexPixels = JSONArray()
                for (p in 0 until minOf(rawPixels.length(), 256)) {
                    val argb = rawPixels.optLong(p, 0L)
                    if (argb == 0L) {
                        hexPixels.put("")
                    } else {
                        val rgb = (argb and 0x00FFFFFFL)
                        hexPixels.put(String.format("#%06X", rgb))
                    }
                }
                while (hexPixels.length() < 256) {
                    hexPixels.put("")
                }

                val slotPayload = JSONObject().apply {
                    put("slotIndex", slotIdx)
                    put("name", sprite.optString("name", ""))
                    put("note", item.optString("note", ""))
                    put("placedByName", item.optString("placedByName", ""))
                    put("reaction", item.optString("reaction", ""))
                    put("pixels", hexPixels)
                }
                slotsArray.put(slotPayload)
            }
        }

        val payload = JSONObject().apply {
            put("version", 1)
            put("roomCode", roomCode)
            put("deskTitle", "$myName ♥ $partnerName")
            put("headlineNote", headlineNote)
            put("updatedAt", updatedAt)
            put("theme", themeObj)
            put("slots", slotsArray)
        }
        return payload.toString()
    }

    private fun buildThemeJson(themeId: String): JSONObject {
        val palette = when (themeId) {
            "creamMilk" -> arrayOf("몽글 크림", "#FFF0F5", "#FFE4EE", "#FFFBF4", "#EBD9C5", "#EC5B8A", "#4A2C3A", "#FFFFFF")
            "midnightNeon" -> arrayOf("새벽 네온", "#1A1B3A", "#282452", "#37325E", "#231F42", "#4BE8C8", "#F5F3FF", "#2B2754")
            "picnicGrass" -> arrayOf("초록 피크닉", "#DFF4FF", "#C7ECFF", "#91D18B", "#69AE64", "#F28B30", "#234022", "#F7FFF5")
            "cherryBlossom" -> arrayOf("벚꽃 봄날", "#FFE5EE", "#FFD1E1", "#F5DFC8", "#D9B89A", "#E84A7F", "#4A2535", "#FFF8FA")
            "retroGameboy" -> arrayOf("레트로 게임보이", "#CADC9F", "#BACF8A", "#8BAC0F", "#306230", "#0F380F", "#0F380F", "#D9E6B8")
            else -> arrayOf("따뜻한 원목", "#FFF4E0", "#FCE7C6", "#D99B66", "#B37442", "#E06D53", "#3E2723", "#FFFAF0")
        }
        return JSONObject().apply {
            put("id", themeId)
            put("name", palette[0])
            put("wallTop", palette[1])
            put("wallBottom", palette[2])
            put("deskTop", palette[3])
            put("deskEdge", palette[4])
            put("accent", palette[5])
            put("text", palette[6])
            put("badgeBg", palette[7])
        }
    }

    companion object {
        private val bgExecutor = Executors.newSingleThreadExecutor()
    }

    private fun renderDeskBitmap(rawPayload: String?): Bitmap {
        val width = 760
        val height = 380
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        var deskTitle = "도트책상"
        var headlineNote = "앱을 열어 16×16 도트를 올려봐요!"
        var wallTop = Color.parseColor("#FFF4E0")
        var deskTop = Color.parseColor("#D99B66")
        var deskEdge = Color.parseColor("#B37442")
        var accent = Color.parseColor("#E06D53")
        var textColor = Color.parseColor("#3E2723")
        var badgeBg = Color.parseColor("#FFFAF0")
        var slotsArray = JSONArray()

        if (!rawPayload.isNullOrBlank()) {
            try {
                val root = JSONObject(rawPayload)
                deskTitle = root.optString("deskTitle", deskTitle)
                headlineNote = root.optString("headlineNote", headlineNote)
                root.optJSONObject("theme")?.let { theme ->
                    wallTop = safeColor(theme.optString("wallTop"), wallTop)
                    deskTop = safeColor(theme.optString("deskTop"), deskTop)
                    deskEdge = safeColor(theme.optString("deskEdge"), deskEdge)
                    accent = safeColor(theme.optString("accent"), accent)
                    textColor = safeColor(theme.optString("text"), textColor)
                    badgeBg = safeColor(theme.optString("badgeBg"), badgeBg)
                }
                slotsArray = root.optJSONArray("slots") ?: JSONArray()
            } catch (_: Exception) {
                // Fall back to default cozy desk visuals
            }
        }

        val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        val wallHeight = 112f
        val deskEdgeHeight = 22f

        // Wall backdrop
        bgPaint.color = wallTop
        canvas.drawRect(0f, 0f, width.toFloat(), wallHeight, bgPaint)

        // Desk surface
        bgPaint.color = deskTop
        canvas.drawRect(
            0f,
            wallHeight,
            width.toFloat(),
            height - deskEdgeHeight,
            bgPaint
        )

        // 3D Desk front edge
        bgPaint.color = deskEdge
        canvas.drawRect(
            0f,
            height - deskEdgeHeight,
            width.toFloat(),
            height.toFloat(),
            bgPaint
        )

        // Header note pill
        val pillRect = RectF(22f, 18f, width - 22f, 92f)
        bgPaint.color = badgeBg
        canvas.drawRoundRect(pillRect, 22f, 22f, bgPaint)

        val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 3f
            color = accent
        }
        canvas.drawRoundRect(pillRect, 22f, 22f, borderPaint)

        val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = accent
            textSize = 21f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        canvas.drawText(deskTitle, 42f, 47f, titlePaint)

        val notePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = textColor
            textSize = 23f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        val clippedNote = if (headlineNote.length > 26) {
            headlineNote.substring(0, 25) + "…"
        } else {
            headlineNote
        }
        canvas.drawText(clippedNote, 42f, 78f, notePaint)

        // Draw up to 6 placed sprites (1 row if <= 4, 2x3 grid if 5..6)
        val count = minOf(slotsArray.length(), 6)
        if (count == 0) {
            val emptyPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = textColor
                textSize = 26f
                textAlign = Paint.Align.CENTER
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            }
            canvas.drawText(
                "책상이 비어있어요 · 눌러서 도트 올리기",
                width / 2f,
                wallHeight + 120f,
                emptyPaint
            )
            return bitmap
        }

        val pixelPaint = Paint().apply {
            isAntiAlias = false
            isFilterBitmap = false
        }
        val shadowPaint = Paint().apply {
            isAntiAlias = false
            color = Color.argb(52, 0, 0, 0)
        }
        val reactionPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = 24f
            textAlign = Paint.Align.CENTER
        }

        val twoRows = count > 4
        val cols = if (twoRows) 3 else count
        val spriteDrawSize = if (twoRows) 80f else 128f
        val labelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = textColor
            textSize = if (twoRows) 17f else 21f
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }

        val deskUsableHeight = (height - deskEdgeHeight) - wallHeight

        for (i in 0 until count) {
            val slot = slotsArray.optJSONObject(i) ?: continue
            val pixels = slot.optJSONArray("pixels") ?: continue
            val name = slot.optString("name", "")
            val reaction = slot.optString("reaction", "")

            val col = if (twoRows) i % 3 else i
            val row = if (twoRows) i / 3 else 0
            val colWidth = width.toFloat() / cols
            val centerX = colWidth * col + colWidth / 2f
            val left = centerX - spriteDrawSize / 2f
            val top = if (twoRows) {
                wallHeight + 12f + row * (deskUsableHeight / 2f)
            } else {
                wallHeight + 30f
            }
            val cell = spriteDrawSize / 16f

            // Subtle pixel drop shadow
            for (p in 0 until minOf(pixels.length(), 256)) {
                val hex = pixels.optString(p, "")
                if (hex.isEmpty()) continue
                val px = p % 16
                val py = p / 16
                canvas.drawRect(
                    left + px * cell,
                    top + py * cell + 4f,
                    left + (px + 1) * cell + 0.5f,
                    top + (py + 1) * cell + 4.5f,
                    shadowPaint
                )
            }

            // Crisp 16x16 pixels
            for (p in 0 until minOf(pixels.length(), 256)) {
                val hex = pixels.optString(p, "")
                if (hex.isEmpty()) continue
                val px = p % 16
                val py = p / 16
                pixelPaint.color = safeColor(hex, Color.TRANSPARENT)
                canvas.drawRect(
                    left + px * cell,
                    top + py * cell,
                    left + (px + 1) * cell + 0.5f,
                    top + (py + 1) * cell + 0.5f,
                    pixelPaint
                )
            }

            if (reaction.isNotEmpty()) {
                canvas.drawText(
                    reaction,
                    left + spriteDrawSize + 4f,
                    top + 22f,
                    reactionPaint
                )
            }

            if (name.isNotEmpty()) {
                canvas.drawText(
                    name,
                    centerX,
                    top + spriteDrawSize + (if (twoRows) 21f else 28f),
                    labelPaint
                )
            }
        }

        return bitmap
    }

    private fun safeColor(hex: String?, fallback: Int): Int {
        if (hex.isNullOrBlank()) return fallback
        return try {
            Color.parseColor(hex)
        } catch (_: IllegalArgumentException) {
            fallback
        }
    }
}
