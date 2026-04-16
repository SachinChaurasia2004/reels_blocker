package com.reelsblocker.reels_blocker

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Context
import android.graphics.PixelFormat
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.LayoutInflater
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

class ReelsBlockerAccessibilityService : AccessibilityService() {

    private val INSTAGRAM_PACKAGE = "com.instagram.android"

    private val REELS_INDICATORS = listOf("reels", "reel", "clips")
    private var overlayView: View? = null
    private var windowManager: WindowManager? = null
    private val handler = Handler(Looper.getMainLooper())

    private var lastBlockTime = 0L
    private val BLOCK_COOLDOWN_MS = 2000L
    private var lastReelsClickTime = 0L
    private val REELS_CLICK_WINDOW_MS = 1500L

    override fun onServiceConnected() {
        super.onServiceConnected()
        serviceInfo = AccessibilityServiceInfo().apply {
            eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
                    AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED or
                    AccessibilityEvent.TYPE_VIEW_CLICKED
            packageNames = arrayOf(INSTAGRAM_PACKAGE)
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            notificationTimeout = 100
            flags = AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS or
                    AccessibilityServiceInfo.FLAG_RETRIEVE_INTERACTIVE_WINDOWS
        }
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        if (!BlockerPreferences.isBlockingEnabled(this)) return

        val pkg = event.packageName?.toString() ?: return
        if (pkg != INSTAGRAM_PACKAGE) return

        val now = System.currentTimeMillis()
        if (now - lastBlockTime < BLOCK_COOLDOWN_MS) return

        when (event.eventType) {
            AccessibilityEvent.TYPE_VIEW_CLICKED -> handleViewClicked(event)
            AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED,
            AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED -> checkForReels()
        }
    }

    private fun handleViewClicked(event: AccessibilityEvent) {
        val source = event.source
        val eventText = event.text.joinToString(" ").lowercase()
        val label = if (source == null) {
            eventText
        } else {
            val nodeLabel = getNodeLabel(source)
            source.recycle()
            "$nodeLabel $eventText"
        }

        if (!isReelsTabLabel(label)) return

        lastReelsClickTime = System.currentTimeMillis()
        handler.postDelayed({ checkForReels() }, 350)
    }

    private fun checkForReels() {
        val now = System.currentTimeMillis()
        if (now - lastReelsClickTime > REELS_CLICK_WINDOW_MS) return

        val rootNode = rootInActiveWindow ?: return
        try {
            if (isReelsTabSelected(rootNode)) triggerBlock()
        } finally {
            rootNode.recycle()
        }
    }

    private fun isReelsTabSelected(node: AccessibilityNodeInfo?, depth: Int = 0): Boolean {
        if (node == null || depth > 8) return false

        val nodeLabel = getNodeLabel(node)

        if (isReelsTabLabel(nodeLabel) && isNodeActive(node)) {
            return true
        }

        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            if (isReelsTabSelected(child, depth + 1)) {
                child.recycle(); return true
            }
            child.recycle()
        }
        return false
    }

    private fun getNodeLabel(node: AccessibilityNodeInfo): String {
        val contentDesc = node.contentDescription?.toString()?.lowercase() ?: ""
        val text = node.text?.toString()?.lowercase() ?: ""
        val viewId = node.viewIdResourceName?.lowercase() ?: ""
        return "$contentDesc $text $viewId"
    }

    private fun isReelsTabLabel(label: String): Boolean {
        val words = label
            .split(Regex("[^a-z]+"))
            .filter { it.isNotBlank() }

        return REELS_INDICATORS.any { indicator -> words.contains(indicator) }
    }

    private fun isNodeActive(node: AccessibilityNodeInfo): Boolean {
        if (node.isSelected || node.isChecked) return true

        val parent = node.parent ?: return false
        val isParentActive = parent.isSelected || parent.isChecked
        parent.recycle()
        return isParentActive
    }

    private fun triggerBlock() {
        lastBlockTime = System.currentTimeMillis()
        handler.post {
            // Press Back to exit Reels
            performGlobalAction(GLOBAL_ACTION_BACK)
            // Show visual overlay feedback
            showBlockingOverlay()
        }
    }

    private fun showBlockingOverlay() {
        if (!android.provider.Settings.canDrawOverlays(this)) return
        if (overlayView != null) return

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
        } catch (e: Exception) { e.printStackTrace() }

        handler.postDelayed({ removeOverlay() }, 2000)
    }

    private fun removeOverlay() {
        overlayView?.let {
            try { windowManager?.removeView(it) } catch (e: Exception) { e.printStackTrace() }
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
