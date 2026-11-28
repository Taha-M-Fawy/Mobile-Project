package com.example.simple_pong

import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import io.flutter.embedding.android.FlutterActivity

class MainActivity: FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        try {
            // Unlock Android WebView media playback without strict user gesture requirement
            val dummy = WebView(this)
            dummy.settings.mediaPlaybackRequiresUserGesture = false
        } catch (_: Exception) {}
    }

    override fun onResume() {
        super.onResume()
        unlockWebViews(window.decorView)
    }

    private fun unlockWebViews(view: View?) {
        if (view == null) return
        if (view is WebView) {
            try {
                view.settings.mediaPlaybackRequiresUserGesture = false
            } catch (_: Exception) {}
        } else if (view is ViewGroup) {
            for (i in 0 until view.childCount) {
                unlockWebViews(view.getChildAt(i))
            }
        }
    }
}
