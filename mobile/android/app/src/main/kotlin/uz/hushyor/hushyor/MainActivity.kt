package uz.hushyor.hushyor

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import uz.hushyor.hushyor.guard.GuardChannel

class MainActivity : FlutterActivity() {
    private var guard: GuardChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        guard = GuardChannel(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        guard?.dispose()
        guard = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
