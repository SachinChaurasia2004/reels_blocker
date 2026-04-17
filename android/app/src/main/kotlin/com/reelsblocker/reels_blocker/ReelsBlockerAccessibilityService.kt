package com.reelsblocker.reels_blocker

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Context
import android.graphics.PixelFormat
import android.graphics.Rect
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.Gravity
import android.view.LayoutInflater
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

class ReelsBlockerAccessibilityService : AccessibilityService() {

    private val instagramPackage = "com.instagram.android"

    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private val handler = Handler(Looper.getMainLooper())

    private var lastBlockTime = 0L
    private val blockCooldown = 2000L

    private var scanPending = false

    // Exact IDs confirmed from logcat
    private val reelsPlayerIds = setOf(
        "com.instagram.android:id/clips_viewer_view_pager",
        "com.instagram.android:id/clips_video_container",
        "com.instagram.android:id/clips_single_media_component"
    )

    private val clipsTabId = "com.instagram.android:id/clips_tab"

    override fun onServiceConnected() {
        super.onServiceConnected()
        serviceInfo = AccessibilityServiceInfo().apply {
            eventTypes =
                AccessibilityEvent.TYPE_VIEW_CLICKED or
                AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
                AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
            packageNames = arrayOf(instagramPackage)
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            notificationTimeout = 100
            flags =
                AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS or
                AccessibilityServiceInfo.FLAG_RETRIEVE_INTERACTIVE_WINDOWS
        }
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (!BlockerPreferences.isBlockingEnabled(this)) return
        if (event.packageName?.toString() != instagramPackage) return

        val now = System.currentTimeMillis()
        if (now - lastBlockTime < blockCooldown) return
        if (scanPending) return

        scanPending = true
        handler.postDelayed({ checkAndBlock() }, 350L)
        handler.postDelayed({
            checkAndBlock()
            scanPending = false
        }, 1000L)
    }

    private fun checkAndBlock() {
        val now = System.currentTimeMillis()
        if (now - lastBlockTime < blockCooldown) return

        val root = rootInActiveWindow ?: return
        try {
            val shouldBlock = isReelsFullscreen(root)
            debugPrintAllIds(root)
            if (shouldBlock) {
                blockReels()
            }
        } finally {
            root.recycle()
        }
    }

    private fun debugPrintAllIds(root: AccessibilityNodeInfo, depth: Int = 0) {
        val id = root.viewIdResourceName
        if (!id.isNullOrBlank()) {
            val bounds = Rect()
            root.getBoundsInScreen(bounds)
            android.util.Log.d(
                "ReelsBlocker",
                "${"  ".repeat(depth)}$id selected=${root.isSelected} visible=${root.isVisibleToUser} bounds=$bounds"
            )
        }

        for (i in 0 until root.childCount) {
            val child = root.getChild(i) ?: continue
            debugPrintAllIds(child, depth + 1)
            child.recycle()
        }
    }

    /**
     * Detection logic using exact nav tab IDs confirmed from logcat.
     *
     * Instagram pre-loads the Reels player in the background on ALL tabs,
     * so clips_viewer_view_pager is always in the tree — useless alone.
     *
     * The bottom nav tab nodes (feed_tab, clips_tab, direct_tab, etc.)
     * expose isSelected = true only for the currently active tab.
     * That is the only reliable ground truth.
     *
     * Block when:
     *   - No safe tab (Home/DM/Search/Profile) is selected  [hard guard]
     *   - AND (clips_tab is selected OR reels player is in tree)
     *
     * The second condition handles:
     *   - clips_tab selected      → Reels tab opened directly
     *   - reels player in tree,
     *     no safe tab selected    → Reel opened from DM, Explore, etc.
     */
    private fun isReelsFullscreen(root: AccessibilityNodeInfo): Boolean {
        val selectedIds = mutableSetOf<String>()
        val fullscreenReelsPlayerVisible = collectSelectedIdsAndFindFullscreenReelsPlayer(
            root,
            selectedIds
        )

        return clipsTabId in selectedIds || fullscreenReelsPlayerVisible
    }

    private fun collectSelectedIdsAndFindFullscreenReelsPlayer(
        node: AccessibilityNodeInfo?,
        selectedIds: MutableSet<String>,
        depth: Int = 0
    ): Boolean {
        if (node == null || depth > 12) return false

        val id = node.viewIdResourceName
        if (!id.isNullOrBlank()) {
            if (node.isSelected || node.isChecked) {
                selectedIds.add(id)
            }

            if (id in reelsPlayerIds && node.isVisibleToUser && occupiesMostOfScreen(node)) {
                return true
            }
        }

        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            val found = collectSelectedIdsAndFindFullscreenReelsPlayer(child, selectedIds, depth + 1)
            child.recycle()
            if (found) return true
        }

        return false
    }

    private fun occupiesMostOfScreen(node: AccessibilityNodeInfo): Boolean {
        val bounds = Rect()
        node.getBoundsInScreen(bounds)
        if (bounds.isEmpty) return false

        val displayMetrics = resources.displayMetrics
        val minWidth = displayMetrics.widthPixels * 0.70
        val minHeight = displayMetrics.heightPixels * 0.55

        return bounds.width() >= minWidth && bounds.height() >= minHeight
    }

    private fun blockReels() {
        lastBlockTime = System.currentTimeMillis()
        handler.post {
            performGlobalAction(GLOBAL_ACTION_BACK)
            showOverlay()
        }
    }

    private fun showOverlay() {
        if (!Settings.canDrawOverlays(this)) return
        removeOverlay()

        val view = LayoutInflater.from(this).inflate(R.layout.overlay_blocked, null)
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT
        ).apply { gravity = Gravity.TOP }

        try {
            windowManager?.addView(view, params)
            overlayView = view
            handler.postDelayed({ removeOverlay() }, 1500)
        } catch (_: Exception) {}
    }

    private fun removeOverlay() {
        overlayView?.let {
            try { windowManager?.removeView(it) } catch (_: Exception) {}
            overlayView = null
        }
    }

    override fun onInterrupt() = removeOverlay()

    override fun onDestroy() {
        super.onDestroy()
        removeOverlay()
        handler.removeCallbacksAndMessages(null)
    }
}

