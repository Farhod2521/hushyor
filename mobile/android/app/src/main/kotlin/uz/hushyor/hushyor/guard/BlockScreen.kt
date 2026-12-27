package uz.hushyor.hushyor.guard

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.os.Build
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowInsets
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import uz.hushyor.hushyor.R
import java.time.format.DateTimeFormatter

/**
 * Ilova to'silganda farzand ko'radigan sahifa: yuqorida halqa ichida belgi, pastda
 * sababi, kim va qachongacha to'sgani hamda tugmalar (rasmlar/asosiy-dizayn-3.png). Ohangi yumshoq: farzandni qo'rqitmaydi va ayblamaydi.
 */
class BlockScreen(
    private val context: Context,
    private val onClose: () -> Unit,
    private val onRequest: (TextView) -> Unit,
    private val onCall: () -> Unit,
) {
    /** Tugmalar tartibida birinchisi asosiy. */
    data class Content(
        val icon: Int,
        val title: String,
        val text: String,
        val opens: String,
        val actions: List<Action>,
    )

    enum class Action { REQUEST, CALL, CLOSE }

    fun build(content: Content): View {
        // Yotiq holatda halqaga joy qolmaydi: matn va tugmalar muhimroq.
        val tall = context.resources.configuration.screenHeightDp >= MIN_TALL_DP

        val body = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(24), dp(24), dp(24), dp(24))
            if (tall) addView(ring(content.icon))
            addView(text(content.title, 28f, BOLD, Color.WHITE, maxLines = 3))
            addView(
                text(content.text, 16f, REGULAR, SOFT).apply { setPadding(0, dp(10), 0, dp(28)) },
            )
            addView(info(content))
        }
        val scroll = ScrollView(context).apply {
            isFillViewport = true
            isVerticalScrollBarEnabled = false
            addView(body, FrameLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))
        }
        val buttons = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(24), dp(8), dp(24), dp(24))
            content.actions.forEachIndexed { i, action ->
                addView(button(action, primary = i == 0, first = i == 0))
            }
        }
        val column = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            addView(scroll, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f))
            addView(buttons, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))
        }
        return FrameLayout(context).apply {
            isClickable = true
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.parseColor("#14307E"), Color.parseColor("#0A1840")),
            )
            addView(column, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))
            // Fon butun ekranda, matn va tugmalar tizim panellaridan tashqarida.
            setOnApplyWindowInsetsListener { _, insets ->
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    val bars = insets.getInsets(
                        WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout(),
                    )
                    column.setPadding(bars.left, bars.top, bars.right, bars.bottom)
                } else {
                    @Suppress("DEPRECATION")
                    column.setPadding(
                        insets.systemWindowInsetLeft, insets.systemWindowInsetTop,
                        insets.systemWindowInsetRight, insets.systemWindowInsetBottom,
                    )
                }
                insets
            }
        }
    }

    /** Ingichka halqa va o'rtasida belgi. */
    private fun ring(icon: Int) = ImageView(context).apply {
        setImageResource(icon)
        scaleType = ImageView.ScaleType.CENTER
        importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
        background = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(Color.argb(20, 255, 255, 255))
            setStroke(dp(5), Color.parseColor("#3B74FF"))
        }
        layoutParams = LinearLayout.LayoutParams(dp(136), dp(136)).apply { bottomMargin = dp(28) }
    }

    /** Kim qo'ygani va qachon ochilishi. */
    private fun info(content: Content) = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        setPadding(dp(18), dp(6), dp(18), dp(6))
        background = GradientDrawable().apply {
            setColor(Color.argb(20, 255, 255, 255))
            setStroke(dp(1), Color.argb(40, 255, 255, 255))
            cornerRadius = dp(20).toFloat()
        }
        listOf("Kim qo‘ydi" to "Ota-onangiz", "Qachon ochiladi" to content.opens)
            .forEachIndexed { i, (label, value) ->
                if (i > 0) {
                    addView(
                        View(context).apply { setBackgroundColor(Color.argb(30, 255, 255, 255)) },
                        LinearLayout.LayoutParams(MATCH_PARENT, dp(1)),
                    )
                }
                addView(
                    LinearLayout(context).apply {
                        gravity = Gravity.CENTER_VERTICAL
                        setPadding(0, dp(12), 0, dp(12))
                        addView(
                            text(label, 15f, REGULAR, SOFT).apply { gravity = Gravity.START },
                            LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f),
                        )
                        addView(
                            text(value, 15f, SEMI_BOLD, Color.WHITE).apply { gravity = Gravity.END },
                            LinearLayout.LayoutParams(0, WRAP_CONTENT, 1.2f),
                        )
                    },
                )
            }
        layoutParams = LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT)
    }

    private fun text(
        value: String,
        size: Float,
        font: String,
        color: Int,
        maxLines: Int = Int.MAX_VALUE,
    ) = TextView(context).apply {
        text = value
        gravity = Gravity.CENTER
        typeface = font(font)
        setTextColor(color)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, size)
        setLineSpacing(0f, 1.1f)
        this.maxLines = maxLines
        ellipsize = TextUtils.TruncateAt.END
        layoutParams = LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT)
    }

    private fun button(action: Action, primary: Boolean, first: Boolean): View {
        val ink = Color.WHITE
        val label = TextView(context).apply {
            text = when (action) {
                Action.REQUEST -> "+$REQUEST_MINUTES daqiqa so‘rash"
                Action.CALL -> "Qo‘ng‘iroq qilish"
                Action.CLOSE -> "Tushunarli"
            }
            typeface = font(SEMI_BOLD)
            gravity = Gravity.CENTER
            setTextColor(ink)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
            if (action == Action.CALL) {
                setCompoundDrawablesRelativeWithIntrinsicBounds(R.drawable.ic_block_call, 0, 0, 0)
                compoundDrawablePadding = dp(10)
                compoundDrawableTintList = ColorStateList.valueOf(ink)
            }
        }
        val shape = GradientDrawable().apply {
            setColor(if (primary) Color.parseColor("#1E5BFF") else Color.argb(28, 255, 255, 255))
            cornerRadius = dp(20).toFloat()
        }
        return FrameLayout(context).apply {
            background = RippleDrawable(
                ColorStateList.valueOf(Color.argb(50, 255, 255, 255)), shape, null,
            )
            minimumHeight = dp(56)
            contentDescription = label.text
            // Ekran o'qigich uchun oddiy tugma.
            accessibilityDelegate = object : View.AccessibilityDelegate() {
                override fun onInitializeAccessibilityNodeInfo(
                    host: View,
                    info: android.view.accessibility.AccessibilityNodeInfo,
                ) {
                    super.onInitializeAccessibilityNodeInfo(host, info)
                    info.className = "android.widget.Button"
                    info.contentDescription = label.text
                }
            }
            addView(
                label,
                FrameLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT, Gravity.CENTER),
            )
            setOnClickListener {
                when (action) {
                    Action.REQUEST -> if (label.isEnabled) onRequest(label)
                    Action.CALL -> onCall()
                    Action.CLOSE -> onClose()
                }
            }
            layoutParams = LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT)
                .apply { if (!first) topMargin = dp(10) }
        }
    }

    /** Ilovaning o'z shrifti; topilmasa tizimniki. */
    private fun font(name: String): Typeface = runCatching {
        Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/$name.ttf")
    }.getOrDefault(if (name == REGULAR) Typeface.DEFAULT else Typeface.DEFAULT_BOLD)

    private fun dp(v: Int): Int = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), context.resources.displayMetrics,
    ).toInt()

    companion object {
        const val REQUEST_MINUTES = 30
        private const val MIN_TALL_DP = 520
        private const val SOFT = 0xFFB9C6EC.toInt()
        private const val BOLD = "InterDisplay-Bold"
        private const val SEMI_BOLD = "Inter-SemiBold"
        private const val REGULAR = "Inter-Regular"

        /** To'silish sababiga mos belgi, matn va tugmalar. */
        fun contentFor(label: String, decision: PolicyEngine.Decision.Block): Content {
            val until = decision.until?.format(DateTimeFormatter.ofPattern("HH:mm")).orEmpty()
            return when (decision.reason) {
                PolicyEngine.Reason.LOCKED -> Content(
                    icon = R.drawable.ic_block_phone,
                    title = "Telefon qulflangan",
                    text = "Qo‘ng‘iroq qilish mumkin, ilovalar vaqtincha yopiq.",
                    opens = until,
                    actions = listOf(Action.CALL, Action.CLOSE),
                )
                PolicyEngine.Reason.BLOCKED -> Content(
                    icon = R.drawable.ic_block_lock,
                    title = "$label bloklangan",
                    text = "Bu ilovadan hozircha foydalanib bo‘lmaydi.",
                    opens = "Ruxsat berilganda",
                    actions = listOf(Action.CLOSE),
                )
                PolicyEngine.Reason.LIMIT -> Content(
                    icon = R.drawable.ic_block_time,
                    title = "Bugungi vaqt tugadi",
                    text = "$label uchun kunlik limit tugadi.",
                    opens = "Ertaga",
                    actions = listOf(Action.REQUEST, Action.CLOSE),
                )
                PolicyEngine.Reason.SCHEDULE -> Content(
                    icon = when (decision.schedule?.kind) {
                        "sleep" -> R.drawable.ic_block_sleep
                        "school" -> R.drawable.ic_block_study
                        "family" -> R.drawable.ic_block_family
                        else -> R.drawable.ic_block_plan
                    },
                    title = decision.schedule?.title.orEmpty().ifBlank { "Kun tartibi" },
                    text = "Bu vaqtda $label yopiq turadi.",
                    opens = until,
                    actions = listOf(Action.REQUEST, Action.CALL, Action.CLOSE),
                )
            }
        }
    }
}
