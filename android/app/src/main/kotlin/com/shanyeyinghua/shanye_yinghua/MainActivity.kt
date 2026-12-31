package com.shanyeyinghua.shanye_yinghua

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "shanye/keep_awake"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "set" -> {
                        val enabled = call.arguments as? Boolean ?: false
                        runOnUiThread {
                            // 常亮只走窗口 Flag：零权限、随 Activity 生命周期自动失效，不会泄漏
                            if (enabled) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            }
                        }
                        result.success(true)
                    }
                    "isSet" -> {
                        val flag = window.attributes.flags and
                            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                        result.success(flag != 0)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
