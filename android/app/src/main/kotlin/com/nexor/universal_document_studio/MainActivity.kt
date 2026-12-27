package com.nexor.universal_document_studio

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        SecureStorageBridge(applicationContext).attach(flutterEngine.dartExecutor.binaryMessenger)
        DynamicColorBridge(applicationContext).attach(flutterEngine.dartExecutor.binaryMessenger)
    }
}
