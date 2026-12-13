package com.talkverse.persian_universe

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// 앱 안 APK 설치(자체 업데이트) 채널은 뺐다 — Play 정책(설치 권한), 외부 리뷰 12-13. 업데이트는 스토어·Zealot 으로.
// 남은 채널 하나: 마이크 권한을 거절한 뒤 「설정 열기」 단추가 이 앱의 설정 화면을 연다.
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "talkverse/settings")
            .setMethodCallHandler { call, result ->
                if (call.method == "openAppSettings") {
                    startActivity(
                        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    )
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }
}
