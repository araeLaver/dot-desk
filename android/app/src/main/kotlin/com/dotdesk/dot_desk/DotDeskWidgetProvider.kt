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

/**
 * Native Android Home Screen Widget for DotDesk (도트책상).
 *
 * Reads the shared JSON payload written by Flutter's `home_widget` plugin and
 * renders razor-sharp 16x16 pixel art (up to 6 slots + emoji reactions) onto
 * the themed desk surface bitmap.
 */
class DotDeskWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = HomeWidgetPlugin.getData(context)
        val rawPayload = prefs.getString("dotdesk_widget_payload", null)

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.dot_desk_widget)
            val bitmap = renderDeskBitmap(rawPayload)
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
