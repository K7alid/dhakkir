package dev.dhakkir.dhakkir

import android.app.KeyguardManager
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.os.Build
import android.os.PowerManager
import android.os.SystemClock
import android.provider.Settings
import android.util.AttributeSet
import android.util.Log
import android.view.Gravity
import android.view.LayoutInflater
import android.view.MotionEvent
import android.view.VelocityTracker
import android.view.View
import android.view.ViewConfiguration
import android.view.WindowManager
import android.view.animation.PathInterpolator
import android.widget.FrameLayout
import android.widget.TextView
import kotlin.math.abs

/** The card that floats over whatever app is open. Look: docs/DESIGN.md. */
class ReminderCard private constructor(private val windows: WindowManager, private val root: SwipeFrame) {
    private var dismissed = false

    fun dismiss() {
        if (dismissed) return
        dismissed = true
        val card = root.card
        // A card that was swiped is already on its way out.
        if (!root.swiped) card.animate().translationY(-card.bottom.toFloat()).alpha(0f).setDuration(EXIT_MS).start()
        // On a timer rather than the animation's end, which never comes if the screen goes off.
        root.postDelayed({ windows.removeViewImmediate(root) }, EXIT_MS)
    }

    companion object {
        private const val WIDTH_DP = 380
        const val EXIT_MS = 200L
        private val EASE_OUT = PathInterpolator(0.2f, 0f, 0f, 1f)

        /** Returns null when a card cannot be seen right now: no permission, screen off or locked. */
        fun show(
            context: Context,
            reminder: Reminder,
            seconds: Int,
            onOpen: () -> Unit,
            onQuietHour: () -> Unit,
            onDismiss: () -> Unit,
        ): ReminderCard? {
            if (!Settings.canDrawOverlays(context) ||
                !context.getSystemService(PowerManager::class.java).isInteractive ||
                context.getSystemService(KeyguardManager::class.java).isKeyguardLocked
            ) return null

            val root = LayoutInflater.from(context).inflate(R.layout.reminder_card, null) as SwipeFrame
            root.onSwipe = onDismiss
            root.card.clipToOutline = true
            root.card.setOnClickListener { onOpen() }
            root.findViewById<View>(R.id.close).setOnClickListener { onDismiss() }
            root.findViewById<TextView>(R.id.quiet_hour).apply {
                typeface = interfaceFont(context, 500)
                setOnClickListener { onQuietHour() }
            }
            root.findViewById<TextView>(R.id.prompt).apply {
                typeface = interfaceFont(context, 400)
                text = reminder.prompt
            }
            root.findViewById<TextView>(R.id.dhikr).apply {
                typeface = Typeface.createFromAsset(context.assets, "$FONTS/Amiri-Regular.ttf")
                text = reminder.text
                // Room for stacked tashkeel: 1.9 times the text size from line to line.
                setLineSpacing(textSize * 1.9f - paint.getFontMetrics(null), 1f)
            }
            root.findViewById<DrainLine>(R.id.drain).start(seconds * 1000L)

            val windows = context.getSystemService(WindowManager::class.java)
            val metrics = context.resources.displayMetrics
            val params = WindowManager.LayoutParams(
                minOf((WIDTH_DP * metrics.density).toInt() + root.paddingLeft + root.paddingRight, metrics.widthPixels),
                WindowManager.LayoutParams.WRAP_CONTENT,
                @Suppress("DEPRECATION")
                if (Build.VERSION.SDK_INT >= 26) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                else WindowManager.LayoutParams.TYPE_PHONE,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED,
                PixelFormat.TRANSLUCENT,
            ).apply {
                gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
                title = "dhakkir reminder"
            }
            try {
                windows.addView(root, params)
            } catch (e: RuntimeException) { // Permission revoked, or withheld by the vendor.
                Log.w("dhakkir", "No card: $e")
                return null
            }
            root.card.apply {
                alpha = 0f
                translationY = -120 * metrics.density
                animate().translationY(0f).alpha(1f).setDuration(350).setInterpolator(EASE_OUT).start()
            }
            return ReminderCard(windows, root)
        }

        private const val FONTS = "flutter_assets/assets/fonts"

        private fun interfaceFont(context: Context, weight: Int): Typeface {
            val path = "$FONTS/ReadexPro.ttf"
            return if (Build.VERSION.SDK_INT < 26) Typeface.createFromAsset(context.assets, path)
            else Typeface.Builder(context.assets, path).setFontVariationSettings("'wght' $weight").build()
        }
    }
}

/** Lets its only child, the card, be flicked away sideways or upwards. */
class SwipeFrame(context: Context, attrs: AttributeSet?) : FrameLayout(context, attrs) {
    val card: View get() = getChildAt(0)
    var onSwipe: () -> Unit = {}
    var swiped = false
        private set

    private val slop = ViewConfiguration.get(context).scaledTouchSlop
    private val flingSpeed = ViewConfiguration.get(context).scaledMinimumFlingVelocity * 4
    private var startX = 0f
    private var startY = 0f
    private var sideways = false
    private var speed: VelocityTracker? = null

    override fun onInterceptTouchEvent(e: MotionEvent): Boolean {
        when (e.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                startX = e.rawX
                startY = e.rawY
                speed = VelocityTracker.obtain()
            }
            MotionEvent.ACTION_MOVE -> {
                val dx = abs(e.rawX - startX)
                val dy = startY - e.rawY
                if (!swiped && maxOf(dx, dy) > slop) {
                    sideways = dx > dy
                    return true
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> release()
        }
        return false
    }

    override fun onTouchEvent(e: MotionEvent): Boolean {
        if (e.actionMasked == MotionEvent.ACTION_DOWN) return false // Beside the card.
        // Track in screen coordinates: the card moves under the finger.
        val x = e.rawX - startX
        val y = minOf(0f, e.rawY - startY)
        MotionEvent.obtain(e).run {
            setLocation(e.rawX, e.rawY)
            speed?.addMovement(this)
            recycle()
        }
        when (e.actionMasked) {
            MotionEvent.ACTION_MOVE -> {
                if (sideways) card.translationX = x else card.translationY = y
                card.alpha = 1 - 0.6f * if (sideways) abs(x) / width else -y / height
            }
            MotionEvent.ACTION_UP -> {
                speed?.computeCurrentVelocity(1000)
                val along = if (sideways) speed?.xVelocity ?: 0f else -(speed?.yVelocity ?: 0f)
                val flung = if (sideways) abs(along) > flingSpeed && along * x > 0 else along > flingSpeed
                if (flung || (if (sideways) abs(x) > width / 3 else -y > height / 3)) flyOut(x) else settle()
                release()
            }
            MotionEvent.ACTION_CANCEL -> {
                settle()
                release()
            }
        }
        return true
    }

    private fun flyOut(x: Float) {
        swiped = true
        card.animate().alpha(0f).setDuration(ReminderCard.EXIT_MS).apply {
            if (sideways) translationX(if (x > 0) width.toFloat() else -width.toFloat())
            else translationY(-height.toFloat())
        }
        onSwipe()
    }

    private fun settle() {
        card.animate().translationX(0f).translationY(0f).alpha(1f).setDuration(ReminderCard.EXIT_MS).start()
    }

    private fun release() {
        speed?.recycle()
        speed = null
    }
}

/** A thin line that empties over the popup's lifetime, whatever the system's animation speed. */
class DrainLine(context: Context, attrs: AttributeSet?) : View(context, attrs) {
    private val paint = Paint().apply { color = context.getColor(R.color.accent) }
    private var end = 0L
    private var total = 1L

    fun start(milliseconds: Long) {
        total = milliseconds
        end = SystemClock.uptimeMillis() + milliseconds
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        val left = (end - SystemClock.uptimeMillis()).coerceAtLeast(0) / total.toFloat()
        // Right to left like the text: what remains hugs the right edge.
        canvas.drawRect(width * (1 - left), 0f, width.toFloat(), height.toFloat(), paint)
        if (left > 0) postInvalidateOnAnimation()
    }
}
